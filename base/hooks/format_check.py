#!/usr/bin/env python3
"""형식 검사 훅의 본체(Issue #141). format-guard.sh(PreToolUse)와 md-format-check.sh(PostToolUse)가 부른다.

  pre   gh issue·pr·release 작성·댓글·수정, git commit의 본문을 명령에서 꺼내 검사. 위반이면 exit 2
  post  Edit·Write로 .md에 새로 쓴 내용만 검사(목록 줄바꿈, 문장형 끝맺음). 위반이면 exit 2(파일은 이미 저장됨, Claude가 이어서 고침)
  scan  과거 글 일괄 점검(오탐 측정용): scan <gh|release|commit|md> <파일...>

원칙
- 내용을 고치지 않는다. 통과시키거나 막기만 한다.
- 통과하면 아무것도 출력하지 않는다(모델 토큰 0). 막을 때 사유는 10줄 이내.
- 본문을 확실히 꺼내지 못하면 막지 않고 통과시킨 뒤 ~/.claude/format-guard.log에 한 줄 남긴다.
- 목록 줄과 표만 본다. 규칙 원문이 "목록 항목"이 대상이고, 목록 아닌 "근거: …" 같은 필드 줄이나
  일반 문단까지 보면 오탐이 절반이었다(2026-09-27 커밋 29개 실측).
"""
import datetime
import importlib.util
import io
import json
import os
import re
import sys

import hooklib as h   # 명령 나누기(heredoc 구간·명령 자리)는 공통 모듈을 쓴다(Issue #164)
from doc_drift import CD, CD_ARG, cd_target, native_path, same_shell   # 명령 안 cd 해석은 같은 것을 쓴다(Issue #370)

HERE = os.path.dirname(os.path.abspath(__file__))
HOME = os.environ.get('CLAUDE_CONFIG_DIR') or os.path.expanduser('~/.claude')
LOG = os.path.join(HOME, 'format-guard.log')
MAX_LINES = 10


def load_cram(cwd):
    """목록 줄바꿈 판정은 같은 폴더의 check-cram.py를 그대로 쓴다(설치본 ~/.claude/hooks, 원본 base/hooks).
    그 저장소에 예외 목록(.claude/cram-exceptions.txt)이 있으면 따른다."""
    for p in (os.path.join(HERE, 'check-cram.py'),):
        if os.path.isfile(p):
            exc = os.path.join(cwd or '.', '.claude', 'cram-exceptions.txt')
            saved = sys.argv
            sys.argv = [p, exc]   # check-cram.py는 불러올 때 argv[1]에서 예외 목록 경로를 읽는다
            try:
                spec = importlib.util.spec_from_file_location('check_cram', p)
                mod = importlib.util.module_from_spec(spec)
                spec.loader.exec_module(mod)
            finally:
                sys.argv = saved
            return mod
    return None


# 이슈·PR·릴리즈 본문의 문장형 끝맺음(음슴체 규칙). 따옴표·백틱 안은 인용이라 지운 뒤 본다
ENDING = re.compile(r'(습니다|습니까|ㅂ니다|합니다|입니다|됩니다|십시오|한다|했다|된다|됐다|이다|였다|있다|없다|않는다|않았다)(?=[.!?]?\s*$|[.!?]\s)')
QUOTED = re.compile(r'`[^`]*`|"[^"]*"|“[^”]*”|\'[^\']*\'')
# .md 본문의 문장형 끝맺음(Issue #188). 음슴체 문서의 문장은 '다'로 끝나지 않으므로 문장 끝이 '다'인 줄을 본다
# (위 ENDING은 이슈·PR·릴리즈 본문용 좁은 목록. 기존 .md 299줄 중 ENDING은 173줄만 잡았고 넓은 쪽 표본 14줄에 오탐 0)
# Issue #261: "있다(근거)", "하나다 —", "~다," 꼴도 문장 끝으로 본다(정정 전 docs 55줄 중 기존 식은 0줄 적발). 조사 "마다"(예: "(잡마다)")는 제외
SENTENCE_DA = re.compile(r'(?<!마)다(?=[.!?]?\s*$|[.!?]\s|[(\)]| —|,\s)')
# Claude에게 주는 지침 문서는 명령형이 규칙의 예외라 검사하지 않는다(docs-format-local.md)
EUM_EXEMPT_DIRS = {'.claude', 'rules', 'skills', 'agents', 'commands', 'claude-md-details', 'test-fixtures'}
EUM_EXEMPT_NAMES = {'claude.md', 'skill.md', 'agents.md'}
LIST = re.compile(r'^\s*(?:[-*]|\d+\.)\s+')
# Issue #264: 이슈 번호 바로 뒤에 한글·영문이 붙으면("#242는") GitHub이 링크로 바꾸지 않는다(2026-11-05 렌더링 API로 확인).
# 링크 주소와 URL은 먼저 지워 앵커(PROGRESS.md#0-자산)를 보지 않고, 백틱·따옴표 안은 QUOTED로 지운다
REF_ADJACENT = re.compile(r'(?:^|[\s(])#[0-9]+[가-힣A-Za-z]')
LINK_TARGET = re.compile(r'(?<=\])\([^)]*\)|https?://\S+')   # ](주소)는 괄호만 지워 링크 글자 뒤 조사를 오인하지 않는다
TRAILER = re.compile(r'^(Refs|Closes|Fixes|Co-Authored-By|Signed-off-by|BREAKING CHANGE)\b', re.I)


def eumseum_applies(path, cwd):
    """.md 파일의 문장형 검사 여부. 배포 규칙(docs-format.md)의 대상인 릴리즈 노트만 본다.
    모든 .md를 보려면 저장소의 .claude/eumseum-all 또는 기기의 ~/.claude/eumseum-all 파일을 둔다.
    지침 문서 경로이거나 저장소가 .claude/no-eumseum-check로 끄면 검사하지 않는다(Issue #326)."""
    p = path.replace('\\', '/')
    base = (cwd or '').replace('\\', '/').rstrip('/')
    if base and p.startswith(base + '/'):
        p = p[len(base) + 1:]            # 저장소 밖 상위 폴더 이름(skills 등)에 걸리지 않게 저장소 안 경로만 본다
    parts = p.split('/')
    if parts[-1].lower() in EUM_EXEMPT_NAMES or EUM_EXEMPT_DIRS & set(parts[:-1]):
        return False
    repo = os.path.join(cwd or '.', '.claude')
    if os.path.isfile(os.path.join(repo, 'no-eumseum-check')):
        return False
    home = os.environ.get('CLAUDE_CONFIG_DIR') or os.path.join(os.path.expanduser('~'), '.claude')
    if any(os.path.isfile(os.path.join(d, 'eumseum-all')) for d in (repo, home)):
        return True
    name = parts[-1].lower()
    return 'release-notes' in parts[:-1] or name.startswith(('release-notes', 'release_notes'))


def starts_in_code(file_text, frag):
    """Edit 조각(new_string)이 저장된 파일에서 펜스 코드 블록 안에서 시작하는지(Issue #349).
    조각이 시작하는 줄 앞의 펜스 줄 수가 홀수면 안이다. 조각이 여러 곳에 있으면 한 곳이라도 안이면 안으로 보고(막지 않는 쪽),
    파일을 읽지 못했거나 조각을 못 찾으면 밖으로 본다(기존 동작)."""
    if not file_text or not frag:
        return False
    inside, pos = False, file_text.find(frag)
    while pos != -1:
        before = file_text[:pos].split('\n')[:-1]      # 조각이 시작하는 줄은 빼고 그 앞의 온전한 줄들만 센다
        if sum(1 for ln in before if ln.strip().startswith('```')) % 2 == 1:
            inside = True
        pos = file_text.find(frag, pos + 1)
    return inside


def check_text(text, kind, cram, eum=False, in_code=False):
    """위반 줄 목록 [(줄번호, 종류, 내용)]. kind: gh·release·commit(게시 본문), md(파일, eum이면 문장형도 검사).
    in_code: 텍스트가 이미 코드 블록 안에서 시작하는지(Edit 조각용)."""
    lines = text.split('\n')
    out, start = [], 0
    if kind == 'commit':
        start = 1                     # 제목 줄은 검사하지 않는다
    if kind == 'md' and not in_code and lines and lines[0].strip() == '---':
        for i in range(1, len(lines)):  # YAML 머리말
            if lines[i].strip() == '---':
                start = i + 1
                break
    for i in range(start, len(lines)):
        raw = lines[i].rstrip('\r')
        t = raw.strip()
        if t.startswith('```'):
            in_code = not in_code
            continue
        if in_code or not t or t.startswith(('>', '<!--')) or (kind == 'commit' and TRAILER.match(t)):
            continue
        is_table = t.startswith('|')
        if cram and (is_table or LIST.match(raw)):   # 규칙 대상은 목록 항목과 표(일반 문단은 보지 않음)
            k = cram.check_table_row(raw) if is_table else cram.check_line(raw)
            if k:
                out.append((i + 1, '목록 줄바꿈', t))
                continue
        if (kind != 'md' or eum) and REF_ADJACENT.search(QUOTED.sub('', LINK_TARGET.sub('', t))):
            out.append((i + 1, '번호 인접', t))
            continue
        if kind in ('gh', 'release') and not t.startswith('|---'):
            plain = QUOTED.sub('', t)
            for seg in plain.split('<br>'):
                if ENDING.search(seg.strip()):
                    out.append((i + 1, '음슴체', t))
                    break
        elif kind == 'md' and eum and not t.startswith(('|---', '#')):   # 제목 줄은 명사형이라 보지 않는다
            plain = QUOTED.sub('', t)
            cells = plain.strip().strip('|').split('|') if is_table else [plain]   # 표는 셀 끝(… 다 |)도 본다
            for seg in (s for c in cells for s in c.split('<br>')):
                if SENTENCE_DA.search(seg.strip()):
                    out.append((i + 1, '음슴체', t))
                    break
    return out


def report(hits, where):
    msg = [f'[형식 검사] {where}에서 규칙 위반 {len(hits)}줄. 내용은 그대로 두고 아래 줄만 고친 뒤 같은 명령을 다시 실행할 것.']
    for n, k, t in hits[:MAX_LINES - 3]:
        msg.append(f'  {n}행 [{k}] {t[:90]}')
    if len(hits) > MAX_LINES - 3:
        msg.append(f'  … 외 {len(hits) - (MAX_LINES - 3)}줄')
    kinds = {k for _, k, _ in hits}
    if '목록 줄바꿈' in kinds:
        msg.append('  목록 줄바꿈: "주어: 설명"을 주어 줄 + 들여쓴 하위 bullet로, 표 안은 <br>. 코드 값(model: x 등)은 백틱으로 감쌀 것')
    if '음슴체' in kinds:
        msg.append('  음슴체: "~합니다/~한다." 대신 "~함/~됨/~확인"')
    if '번호 인접' in kinds:
        msg.append('  번호 인접: "#242는"은 링크가 안 걸림. "(#242)는", "#242 는", "#242," 꼴로 번호 뒤를 띄우거나 괄호로 감쌀 것')
    msg.append('  오탐이라고 판단되면 고치지 말고 사용자에게 묻고, 승인받으면 명령 앞에 FORMAT_GUARD_SKIP=1을 붙인다')
    sys.stderr.write('\n'.join(msg[:MAX_LINES + 2]) + '\n')


def log(reason, cmd=''):
    try:
        with open(LOG, 'a', encoding='utf-8') as f:
            f.write(f"{datetime.datetime.now().isoformat(timespec='seconds')}\t{reason}\t{' '.join(cmd.split())[:100]}\n")
    except OSError:
        pass


# ---------- 명령에서 본문 꺼내기 ----------

GH = re.compile(r'\bgh\s+(issue|pr)\s+(create|comment|edit|close|review)\b|\bgh\s+release\s+(create|edit)\b')
# git과 commit 사이에 낀 전역 옵션(-C 경로·-c 값·--no-pager 등)을 건너뛴다(Issue #270, doc_drift.py의 GIT와 같은 옵션 집합)
GIT_COMMIT = re.compile(r'\bgit(?:\s+(?:-C\s+(?:"[^"]*"|\'[^\']*\'|\S+)|-c\s+\S+|--no-pager|--no-optional-locks))*\s+commit\b')
ASSIGN = re.compile(r'''(?:^|[;&\s])([A-Za-z_][A-Za-z0-9_]*)=("([^"]*)"|'([^']*)'|([^\s;&|]+))''')


def expand(s, env):
    return re.sub(r'\$\{([A-Za-z_][A-Za-z0-9_]*)\}|\$([A-Za-z_][A-Za-z0-9_]*)',
                  lambda m: env.get(m.group(1) or m.group(2), m.group(0)), s)


def expand_path(path, env):
    """본문 파일·폴더 경로의 변수를 같은 명령에서 대입한 값, 그다음 환경 변수 순으로 푼다(Issue #370).
    모르는 이름은 그대로 남겨 읽지 않는다. 본문 글에는 쓰지 않는다(글 속 $HOME을 바꾸지 않게)."""
    for _ in range(3):              # S=$LOCALAPPDATA/x; F=$S/y 처럼 이어진 대입
        path = expand(path, env)
    path = expand(path, os.environ)
    return path.replace('\\', '/') if os.name == 'nt' else path


def dir_before(cmd, pos, env, cwd):
    """pos 위치의 명령이 도는 폴더. 앞선 cd·pushd를 차례로 따라간다. 알 수 없으면 None(상대 경로를 읽지 않는다)."""
    masked = h.mask_command(cmd)
    where = cwd or '.'
    for m in CD.finditer(masked, 0, pos):
        if not h.at_command_start(masked, m.start()) or not same_shell(masked, m.start(), pos):
            continue
        arg = CD_ARG.match(cmd, m.end()).group(1)
        if arg and not arg.startswith("'"):
            arg = expand_path(arg, env)
        to = cd_target(arg)
        if to is None:
            where = None
        elif os.path.isabs(to):
            where = to
        elif where is not None:
            where = os.path.join(where, to)
    return where


def heredoc_after(cmd, pos):
    """pos 뒤 첫 heredoc의 본문. 본문은 그 표시가 있는 줄의 다음 줄부터 끝 표시 줄 전까지."""
    m = h.HEREDOC.search(cmd, pos)
    if not m:
        return None
    nl = cmd.find('\n', m.end())
    if nl < 0:
        return None
    body = []
    for line in cmd[nl + 1:].split('\n'):
        if line.strip() == m.group(2):
            return '\n'.join(body)
        body.append(line)
    return None


def created_here(cmd, before, path, env):
    """같은 명령 안에서 cat > 파일 <<'EOF'로 막 만드는 본문 파일(훅은 명령 실행 전에 돌아 파일이 아직 없다)."""
    for m in re.finditer(r'cat\s*>\s*("([^"]+)"|\'([^\']+)\'|(\S+))\s*<<', cmd[:before]):
        if expand_path(m.group(2) or m.group(3) or m.group(4), env) == path:
            return heredoc_after(cmd, m.start())
    return None


def quoted_value(cmd, pos):
    """pos에서 시작하는 인수 하나. "…"(이스케이프 처리), '…', 따옴표 없는 단어. 실패하면 None."""
    while pos < len(cmd) and cmd[pos] in ' =':
        pos += 1
    if pos >= len(cmd):
        return None, pos
    q = cmd[pos]
    if q in '"\'':
        out, i = [], pos + 1
        depth = 0
        while i < len(cmd):
            c = cmd[i]
            if q == '"' and c == '\\' and i + 1 < len(cmd):
                out.append(cmd[i + 1] if cmd[i + 1] in '"\\$`' else c + cmd[i + 1])
                i += 2
                continue
            if q == '"' and cmd.startswith('$(', i):
                depth += 1
            elif q == '"' and c == ')' and depth:
                depth -= 1
            elif c == q and not depth:
                return ''.join(out), i + 1
            out.append(c)
            i += 1
        return None, pos
    m = re.match(r'[^\s;&|]+', cmd[pos:])
    return (m.group(0), pos + m.end()) if m else (None, pos)


def resolve(value, cmd, pos, env, cwd):
    """인수 값을 실제 본문으로. $(cat 파일), $(cat <<'EOF' …), 파일 경로(file=True일 때)."""
    if value is None:
        return None
    v = value.strip()
    m = re.fullmatch(r'\$\(\s*cat\s+<<-?\s*[\'"]?([A-Za-z_]+)[\'"]?\s*\n(.*)\n\s*\1\s*\)', v, re.S)
    if m:
        return m.group(2)
    m = re.fullmatch(r'\$\(\s*cat\s+("([^"]+)"|\'([^\']+)\'|(\S+))\s*\)', v)
    if m:
        return read_file(expand_path(m.group(2) or m.group(3) or m.group(4), env), cwd)
    if '$(' in v or '`' in v:
        return None
    return expand(v, env)


def read_file(path, cwd):
    if re.search(r'\$\{?[A-Za-z_]', path):
        return None
    p = native_path(path)               # Git Bash 경로 /c/... → C:/...
    if not (os.path.isabs(p) or re.match(r'^[A-Za-z]:[\\/]', p)):
        if cwd is None:                  # cd한 폴더를 모르면 엉뚱한 파일을 읽지 않는다
            return None
        p = os.path.join(cwd, p)
    try:
        with io.open(p, encoding='utf-8') as f:
            return f.read()
    except OSError:
        return None


def option_bodies(cmd, seg_start, seg_end, opts_text, opts_file, env, cwd, cluster=False):
    """구간 안의 옵션들에서 본문 목록. 하나라도 못 읽으면 None(모름)."""
    bodies = []
    names = '|'.join(re.escape(o) for o in opts_text + opts_file)
    tail = r'(?=[\s=])'
    if cluster:   # git commit의 묶은 짧은 옵션(-am)과 붙여 쓴 값(-m"…")도 본다(Issue #324)
        names = r'-[aesnqvpioz]*[mF]|' + names
        tail = r'(?=[\s="\'])'
    pat = re.compile(r'(?<=\s)(' + names + r')' + tail)
    for m in pat.finditer(cmd, seg_start, seg_end):
        opt = m.group(1)
        if cluster and not opt.startswith('--'):
            opt = '-' + opt[-1]
        # "$(cat <<'EOF' … EOF)" — 본문 안의 괄호·따옴표 때문에 따옴표 추적이 틀어지므로 끝 표시 줄로 바로 자른다
        hd = re.match(r'[\s=]*"?\$\(\s*cat\s+<<-?\s*[\'"]?([A-Za-z_]+)[\'"]?[^\n]*\n', cmd[m.end():])
        if hd and opt in opts_text:
            body = heredoc_after(cmd, m.end())
            if body is None:
                return None
            bodies.append(body)
            continue
        raw, end = quoted_value(cmd, m.end())
        if opt in opts_file:
            path = resolve(raw, cmd, end, env, cwd) if raw and raw.startswith('$(') else (expand_path(raw, env) if raw else None)
            if path == '-':
                body = heredoc_after(cmd, end)
            else:
                body = read_file(path, cwd) if path else None
                if body is None and path:
                    body = created_here(cmd, m.start(), path, env)
        else:
            body = resolve(raw, cmd, end, env, cwd)
        if body is None:
            return None
        bodies.append(body)
    return bodies


def segment(cmd, start):
    """명령 한 덩어리의 끝(줄바꿈이나 && ; | 전, 따옴표·heredoc은 대략 건너뜀)."""
    i, q, depth = start, None, 0
    while i < len(cmd):
        c = cmd[i]
        if q:
            if c == '\\' and q == '"':
                i += 2
                continue
            if q == '"' and cmd.startswith('$(', i):
                depth += 1
            elif q == '"' and c == ')' and depth:
                depth -= 1
            elif c == q and not depth:
                q = None
        elif c in '"\'':
            q = c
        elif c == '\n' or cmd.startswith('&&', i) or cmd.startswith('||', i) or c in ';|':
            return i
        i += 1
    return len(cmd)


def targets(cmd, cwd):
    """(종류, 본문 목록 또는 None) 목록."""
    env = {}
    for m in ASSIGN.finditer(cmd):
        env[m.group(1)] = m.group(3) if m.group(3) is not None else (m.group(4) if m.group(4) is not None else m.group(5))
    spans = h.heredoc_spans(cmd)
    real = lambda p: h.at_command_start(cmd, p) and not any(a <= p < b for a, b in spans)  # noqa: E731
    out = []
    for m in GH.finditer(cmd):
        if not real(m.start()):
            continue
        end = segment(cmd, m.start())
        kind = 'release' if m.group(3) else 'gh'
        here = dir_before(cmd, m.start(), env, cwd)
        if kind == 'release':
            b = option_bodies(cmd, m.start(), end, ['--notes', '-n'], ['--notes-file', '-F'], env, here)
        else:
            b = option_bodies(cmd, m.start(), end, ['--body', '-b', '--comment', '-c'], ['--body-file', '-F'], env, here)
        out.append((kind, b))
    for m in GIT_COMMIT.finditer(cmd):
        if not real(m.start()):
            continue
        end = segment(cmd, m.start())
        b = option_bodies(cmd, m.start(), end, ['-m', '--message'], ['-F', '--file'], env, dir_before(cmd, m.start(), env, cwd), cluster=True)
        if b is not None and b:
            b = ['\n\n'.join(b)]      # -m 여러 개는 문단으로 이어 붙는다
        out.append(('commit', b))
    return out


# ---------- 모드 ----------

def mode_pre(inp):
    cmd = (inp.get('tool_input') or {}).get('command') or ''
    if not (GH.search(cmd) or GIT_COMMIT.search(cmd)):
        return 0
    # 명령 맨 앞에 붙인 경우만 인정한다. 본문 글 안에 이 문구가 있어도 통과시키면 안 된다(2026-09-28 실사용에서 발견)
    if re.search(r'(?:^|[;&|\n])\s*FORMAT_GUARD_SKIP=1\s+(?:gh|git)\b', cmd):
        log('사용자 승인 통과(SKIP)', cmd)
        return 0
    cwd = inp.get('cwd') or os.getcwd()
    cram = load_cram(cwd)
    hits_all = []
    for kind, bodies in targets(cmd, cwd):
        if bodies is None:
            log(f'본문을 꺼내지 못해 통과({kind})', cmd)
            continue
        for body in bodies:
            hits_all += check_text(body, kind, cram)
    if hits_all:
        report(hits_all, '게시할 본문')
        return 2
    return 0


def mode_post(inp):
    ti = inp.get('tool_input') or {}
    path = ti.get('file_path') or ''
    if not path.lower().endswith('.md'):
        return 0
    cwd = inp.get('cwd') or os.path.dirname(path)
    if 'edits' in ti:
        frags = [e.get('new_string', '') for e in ti['edits']]
    elif 'content' in ti:
        frags = None                                  # Write는 파일 전체라 처음부터 검사
    else:
        frags = [ti.get('new_string', '')]
    if not (any(frags) if frags is not None else ti.get('content')):
        return 0
    cram = load_cram(cwd)
    eum = eumseum_applies(path, cwd)
    if frags is None:
        hits = check_text(ti['content'], 'md', cram, eum)
    else:
        # Edit 조각은 파일 안 위치를 찾아 코드 블록 안에서 시작하는지 넘긴다(Issue #349). 조각마다 따로 보고 줄 번호는 이어 붙인다
        file_text, hits, off = read_file(path, cwd), [], 0
        for frag in frags:
            for ln, k, t in check_text(frag, 'md', cram, eum, starts_in_code(file_text, frag)):
                hits.append((ln + off, k, t))
            off += frag.count('\n') + 1
    if hits:
        report(hits, f'{os.path.basename(path)}에 새로 쓴 내용')
        return 2
    return 0


def mode_scan(kind, files):
    cram = load_cram(os.getcwd())
    n = 0
    for f in files:
        with io.open(f, encoding='utf-8') as fh:
            for ln, k, t in check_text(fh.read(), kind, cram, kind == 'md' and eumseum_applies(f, os.getcwd())):
                print(f'{f}:{ln}: [{k}] {t[:110]}')
                n += 1
    return 1 if n else 0


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else ''
    if mode == 'scan':
        return mode_scan(sys.argv[2], sys.argv[3:])
    try:
        inp = json.loads(sys.stdin.read() or '{}')
        return mode_pre(inp) if mode == 'pre' else mode_post(inp) if mode == 'post' else 0
    except Exception as e:  # 검사기 오류가 작업을 막지 않게, 통과시키고 기록만
        log(f'검사기 오류 {type(e).__name__}: {e}')
        return 0


if __name__ == '__main__':
    sys.exit(main())
