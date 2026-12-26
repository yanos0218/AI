"""parent-hint.sh 본체(Issue #355). 3.6 호환, 표준 라이브러리만 쓴다."""
import json
import os
import re
import subprocess
import sys

sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'base', 'hooks'))
import hooklib  # noqa: E402

CREATE = r'\bgh\s+issue\s+create\b'
# 명령 밖에 나온 --parent 플래그(따옴표·heredoc 안의 글은 가려진 뒤에 본다)
PARENT = re.compile(r'(?:^|\s)--parent(?:\s|=)')
LABEL = re.compile(r'(?:^|\s)(?:--label|-l)(?:\s+|=)')
LABEL_VALUE = re.compile(r'''"[^"]*"|'[^']*'|\S+''')
BODY_FILE = re.compile(r'''(?:--body-file|-F)[\s=]+("[^"]+"|'[^']+'|\S+)''')
REF = re.compile(r'(?<![\w/])#(\d+)')
CREATED = re.compile(r'/issues/(\d+)')
# 같은 명령 앞에서 정한 변수(S=… ; … && B=…). 가려진 글에서 자리를 찾고 값은 원문에서 읽는다
ASSIGN = re.compile(r'(?:^|[;&|\n(])[ \t]*(?:export[ \t]+)?([A-Za-z_]\w*)=')
ASSIGN_VALUE = re.compile(r'''"[^"]*"|'[^']*'|[^\s;&|()]*''')
VAR = re.compile(r'\$(?:\{([A-Za-z_]\w*)\}|([A-Za-z_]\w*))')


def is_research(cmd, masked):
    """따옴표·heredoc 밖의 --label/-l 값에 research가 있는가. 조사 이슈는 자기가 낳은 이슈나 다른 저장소 번호를 인용해 오탐이 많다(Issue #355 정밀도 판정)."""
    for m in LABEL.finditer(masked):
        v = LABEL_VALUE.match(cmd, m.end())
        if v and 'research' in [x.strip() for x in v.group(0).strip('"\'').split(',')]:
            return True
    return False


def response_text(inp):
    resp = inp.get('tool_response')
    if isinstance(resp, dict):
        return ' '.join(str(resp.get(k) or '') for k in ('stdout', 'output', 'content'))
    return str(resp or '')


def posix_to_native(path):
    """Windows Git Bash의 /tmp/... 같은 경로는 윈도 파이썬이 못 읽으므로 cygpath로 바꾼다. 없으면 그대로."""
    if os.name != 'nt' or not path.startswith('/'):
        return path
    try:
        out = subprocess.run(['cygpath', '-w', path], stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                             encoding='utf-8', errors='replace', timeout=5)  # capture_output·text는 3.7+라 쓰지 않음, 한글 경로가 cp949로 읽혀 깨지지 않게 utf-8 지정(encoding은 3.6)
        return out.stdout.strip() or path
    except (OSError, subprocess.SubprocessError):
        return path


def expand(value, names):
    """$NAME·${NAME}를 명령에서 정한 값이나 환경 변수로 바꾼다. 모르는 이름은 그대로 둔다."""
    def repl(m):
        name = m.group(1) or m.group(2)
        return names.get(name, os.environ.get(name, m.group(0)))
    return VAR.sub(repl, value)


def assignments(cmd, masked, before):
    """before 앞에서 정한 변수 값. $( … )로 만든 값은 풀 수 없어 그대로 남는다."""
    names = {}
    for m in ASSIGN.finditer(masked, 0, before):
        v = ASSIGN_VALUE.match(cmd, m.end()).group(0)
        if v[:1] == "'":
            names[m.group(1)] = v.strip("'")
        else:
            names[m.group(1)] = expand(v.strip('"'), names)
    return names


def body_text(cmd, names):
    """명령 글(인라인 본문 포함)에 --body-file이 가리키는 파일 내용을 더한다. 못 읽으면 명령 글만."""
    text = cmd
    m = BODY_FILE.search(cmd)
    if m:
        raw = m.group(1)
        path = raw.strip('"\'')
        if raw[:1] != "'":
            path = expand(path, names)
        path = os.path.expanduser(path)
        if path != '-' and not os.path.isfile(path):
            path = posix_to_native(path)
        if path != '-' and os.path.isfile(path):
            try:
                with open(path, encoding='utf-8', errors='replace') as f:
                    text += '\n' + f.read()
            except OSError:
                pass
    return text


def segment_end(masked, start):
    """start에서 시작한 명령이 끝나는 위치. 가려진 글에서 괄호 밖 ; | & 줄바꿈이 처음 나오는 곳.
    $( … ) 안의 heredoc 본문은 괄호 깊이로 지나가고, 따옴표 안 글은 이미 가려져 있다."""
    depth = 0
    for i in range(start, len(masked)):
        c = masked[i]
        if c == '(':
            depth += 1
        elif c == ')':
            depth -= 1
            if depth < 0:
                return i
        elif depth == 0 and c in ';|&\n':
            return i
    return len(masked)


def create_segment(cmd, masked, start):
    """gh issue create 명령 하나의 원문 글(인자·인라인 본문 포함). 같은 줄의 다른 명령 글은 뺀다."""
    end = segment_end(masked, start)
    return cmd[start:end], masked[start:end]


def main():
    try:
        inp = hooklib.read_input()
        cmd = hooklib.command_of(inp)
        found = hooklib.command_words(cmd, CREATE)
        if not found:
            return
        full_masked = hooklib.mask_command(cmd)
        text = None
        for m in found:  # 첫 create가 --parent나 research면 다음 create를 본다
            seg, seg_masked = create_segment(cmd, full_masked, m.start())
            if not (PARENT.search(seg_masked) or is_research(seg, seg_masked)):
                text = seg
                names = assignments(cmd, full_masked, m.start())
                break
        if text is None:
            return
        made = CREATED.findall(response_text(inp))
        number = made[-1] if made else None
        refs = []
        for r in REF.findall(body_text(text, names)):
            if r != number and r not in refs:
                refs.append(r)
        if not refs:
            return
        target = '#' + number if number else '방금 만든 이슈'
        cand = ', '.join('#' + r for r in refs[:5])
        hint = ('[parent-hint] %s을(를) --parent 없이 만들었고 본문에 %s 참조가 있음. 원본 이슈에서 파생된 작업이면 평행한 새 이슈로 두지 말고 '
                'sub-issue로 연결할 것: gh issue edit <원본번호> --add-sub-issue %s. 단순 참조이면 그대로 둠.'
                % (target, cand, number or '<새 이슈 번호>'))
        print(json.dumps({'hookSpecificOutput': {'hookEventName': 'PostToolUse',
                                                 'additionalContext': hint}}, ensure_ascii=False))
    except Exception as e:  # 훅 오류로 도구 흐름을 막지 않는다
        hooklib.log_error('parent-hint', e)


main()
