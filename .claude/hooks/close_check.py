"""close-check 본체(이 저장소 전용). 이슈를 닫기 전 마지막 댓글에 '## 남은 미검증' 절이 있는지 본다.
단어를 찾아 짐작하지 않고 양식만 검사한다. 양식을 어기면 deny(이유에 고치는 방법), 조회에 실패하면 ask.
절의 형식
- '없음' 한 줄, 또는
- 항목마다 하위 줄에 '후속 #번호'(열린 다른 이슈) 또는 '한계. 이유'
예외: --reason "not planned"(기각 종료)와 이미 닫힌 이슈.
'한계' 항목이 있으면 형식이 맞아도 ask로 사유를 보여 준다. 사유가 참인지는 훅이 모르므로 사용자가 거른다.
못 보는 것: 웹 화면에서 닫기, 커밋 메시지의 Closes, 파일로 넘긴 gh api 본문, bash -c 안의 명령, 거짓으로 적은 '없음'."""
import json
import os
import re
import shlex
import subprocess
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'base', 'hooks'))
import hooklib as h  # noqa: E402

GH = r'(?<![\w.-])(?:[^\s;&|()"\']*[/\\])?gh(?:\.exe)?'
REPO = r'(?:\s+(?:-R|--repo)(?:\s+|=)(?:"[^"]*"|\'[^\']*\'|\S+))?'
CLOSE = re.compile(GH + REPO + r'\s+issue' + REPO + r'\s+close\b')
COMMENT = re.compile(GH + REPO + r'\s+issue' + REPO + r'\s+comment\b')
API = re.compile(GH + r'\s+api\b')
API_CLOSE = re.compile(r'closeIssue|issues/[^\s"\']+[\s\S]*\bstate["\']?\s*[=:]\s*["\']?closed|'
                       r'\bstate["\']?\s*[=:]\s*["\']?closed[\s\S]*issues/')
KEYWORD = re.compile(r'(?:^|[;&|\n(])\s*(?:(?:do|then|else|\{|!)\s+|xargs(?:\s+-\S+)*\s+)$')
HEADING = '## 남은 미검증'
FORM = ('마지막 댓글에 다음 절을 넣고 댓글을 먼저 게시한 뒤, 닫기를 따로 실행함. '
        '"## 남은 미검증" 아래에 "없음" 한 줄, 또는 항목마다 하위 줄에 "후속 #번호"(열린 이슈)나 "한계. 이유". '
        '기각 종료는 --reason "not planned". 규칙은 docs/issue-format.md')


class Deny(Exception):
    pass


def starts(masked, regex):
    """명령 자리에 나온 위치(do·then·xargs 뒤 포함)."""
    return [m for m in regex.finditer(masked)
            if h.at_command_start(masked, m.start()) or KEYWORD.search(masked[:m.start()])]


def segment(cmd, start):
    """start부터 따옴표·괄호 밖의 명령 구분자 전까지."""
    q, depth, i = None, 0, start
    while i < len(cmd):
        c = cmd[i]
        if c == '\\' and q != "'":
            i += 2
            continue
        if q:
            if c == q:
                q = None
        elif c in '"\'':
            q = c
        elif c == '(':
            depth += 1
        elif c == ')':
            if depth == 0:
                break
            depth -= 1
        elif depth == 0 and (c in '\n;|' or (c == '&' and cmd[i - 1:i] != '>' and cmd[i + 1:i + 2] != '>')):
            break
        i += 1
    return cmd[start:i]


def parse(seg):
    """닫기 명령 조각 → (번호 또는 None, 저장소 또는 None, 사유, 댓글 옵션 여부)."""
    try:
        words = shlex.split(seg.replace('\\\n', ' '), comments=True)
    except ValueError:
        raise Deny('닫기 명령을 읽지 못함. "gh issue close 번호" 꼴로 단순하게 실행함')
    number = repo = None
    reason, comment, after = '', False, False
    i = 0
    while i < len(words):
        w = words[i]
        name, eq, val = w.partition('=') if w.startswith('--') else (w, '', '')
        if name in ('-R', '--repo', '-r', '--reason', '-c', '--comment', '--duplicate-of'):
            if not eq:
                val = words[i + 1] if i + 1 < len(words) else ''
                i += 1
            if name in ('-R', '--repo'):
                repo = val
            elif name in ('-r', '--reason'):
                reason = val
            elif name in ('-c', '--comment'):
                comment = True
        elif w == 'close':
            after = True
        elif after and number is None and not w.startswith('-'):
            m = re.fullmatch(r'#?(\d+)|https://github\.com/[^/]+/[^/]+/issues/(\d+)', w)
            if not m:
                break
            number = m.group(1) or m.group(2)
            if m.group(2):
                repo = '/'.join(w.split('/')[3:5])
        i += 1
    return number, repo, reason, comment


def native(path):
    """Windows에서 Git Bash 경로 /c/... → c:/..."""
    if os.name == 'nt' and re.match(r'/[a-zA-Z](/|$)', path):
        return path[1] + ':' + (path[2:] or '/')
    return path


def view(number, repo, cwd):
    override = os.environ.get('CLOSE_CHECK_GH')       # 시험용 가짜 gh(파이썬 스크립트)
    args = [sys.executable, override] if override else ['gh']
    args += ['issue', 'view', number, '--json', 'state,comments']
    if repo:
        args += ['-R', repo]
    p = subprocess.run(args, cwd=cwd or None, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=20)
    if p.returncode != 0:
        raise RuntimeError('gh issue view {} 실패: {}'.format(number, p.stderr.decode('utf-8', 'replace')[:200]))
    return json.loads(p.stdout.decode('utf-8'))


def check_section(body, number, repo, cwd):
    lines = body.replace('\r', '').split('\n')
    heads = [i for i, line in enumerate(lines) if line.rstrip() == HEADING]
    if not heads:
        raise Deny('#{} 의 마지막 댓글에 "{}" 절이 없음. {}'.format(number, HEADING, FORM))
    section = []
    for line in lines[heads[-1] + 1:]:
        if re.match(r'##? ', line):
            break
        if line.strip() and not re.match(r'(Refs|Co-Authored-By)\b', line):
            section.append(line)
    if len(section) == 1 and re.fullmatch(r'(?:- )?없음\.?', section[0].strip()):
        return []
    blocks, limits = [], []
    for line in section:
        if line.startswith('- '):
            blocks.append([line])
        elif blocks and line[:1].isspace():
            blocks[-1].append(line)
        else:
            raise Deny('#{} 의 "{}" 절이 목록 형식이 아님. {}'.format(number, HEADING, FORM))
    if not blocks:
        raise Deny('#{} 의 "{}" 절이 비어 있음. {}'.format(number, HEADING, FORM))
    for block in blocks:
        follow = [n for line in block for n in re.findall(r'^\s*(?:- )?후속\s*(?:이슈\s*)?\[?#(\d+)', line)]
        limit = [line for line in block if re.match(r'\s*(?:- )?한계\s*[.:,(]?\s*[^\s.:,(]\s*\S', line)]
        if not follow and not limit:
            raise Deny('#{} 의 미검증 항목에 "후속 #번호"나 "한계. 이유"가 없음: {} / {}'.format(
                number, h.one_line(block[0], 60), FORM))
        for n in follow:
            if n == number:
                raise Deny('#{} 의 후속 이슈로 자기 자신을 적음. 다른 열린 이슈를 만듦'.format(number))
            if view(n, repo, cwd).get('state') != 'OPEN':
                raise Deny('#{} 의 후속 이슈 #{} 가 열려 있지 않음. 열린 이슈를 적음'.format(number, n))
        for line in limit:
            title = '' if line is block[0] else h.one_line(block[0].lstrip('- '), 60) + ' → '
            limits.append('#{} {}{}'.format(number, title, h.one_line(line.strip().lstrip('- '), 120)))
    return limits


def check(cmd, cwd, project):
    masked = h.mask_command(cmd)
    for m in starts(masked, API):
        if API_CLOSE.search(segment(cmd, m.start())):
            raise Deny('gh api로 이슈를 닫지 않음. "gh issue close 번호"를 사용함')
    closes = starts(masked, CLOSE)
    targets = []
    for m in closes:
        number, repo, reason, comment = parse(segment(cmd, m.start()))
        if reason.replace('_', ' ').lower() == 'not planned':
            continue
        if comment or starts(masked, COMMENT):
            raise Deny('댓글 게시와 이슈 닫기를 한 명령에 넣지 않음(훅은 실행 전이라 댓글을 못 봄). ' + FORM)
        if number is None:
            raise Deny('닫을 이슈 번호를 숫자로 직접 적음(변수·반복문 불가)')
        targets.append((number, repo))
    if not targets:
        return
    if project and any(r is None for _, r in targets):
        for m in starts(masked, re.compile(r'(?<![\w.-])(?:cd|pushd)(?=\s)')):
            words = segment(cmd, m.start()).split(None, 1)
            to = words[1].strip().strip('"\'') if len(words) > 1 else ''
            if os.path.normcase(os.path.realpath(os.path.join(cwd or project, native(to)))) != \
                    os.path.normcase(os.path.realpath(project)):
                raise Deny('다른 폴더로 이동한 뒤 닫을 때는 -R 소유자/저장소를 적음')
    limits = []
    for number, repo in targets:
        data = view(number, repo, cwd)
        if data.get('state') != 'OPEN':
            continue
        comments = [c.get('body') or '' for c in data.get('comments') or []
                    if (c.get('author') or {}).get('login') != 'github-actions'
                    and 'format-check -->' not in (c.get('body') or '')]
        limits += check_section(comments[-1] if comments else '', number, repo, cwd)
    if limits:
        h.decision('ask', 'close-check: 확인하지 않고 "한계"로 남긴 항목이 있음. 이 기기에서 확인할 수 있거나 '
                          '다른 기기에서 확인할 항목이면 거절함. ' + ' / '.join(limits))


def main():
    inp = h.read_input()
    if (inp.get('tool_name') or '') not in ('Bash', 'PowerShell'):
        return
    try:
        check(h.command_of(inp), inp.get('cwd'), os.environ.get('CLAUDE_PROJECT_DIR'))
    except Deny as e:
        h.decision('deny', 'close-check: ' + str(e))


if __name__ == '__main__':
    try:
        main()
    except Exception as e:
        h.log_error('close-check', e)
        sys.exit(3)
