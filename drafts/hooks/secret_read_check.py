"""secret-read-check 본체(초안, Issue #347). 거부 규칙이 못 보는 인라인 코드 실행의 비밀 파일 접근을 확인한다.
python3 -c, node -e, heredoc을 넘긴 python 처럼 코드를 직접 넘기는 명령에 .env·secrets/·SSH 개인키·AWS 자격 증명
경로가 있으면 ask. 이름을 그대로 적은 cat 같은 읽기는 permissions.deny가 맡지만, 이름을 글롭으로 흐려 적은 것(cat .en*)은
deny가 못 보므로 이 훅이 따로 ask한다(2026-12-25, Issue #347 시험에서 통과 확인).
훅이 못 보는 것: 스크립트 파일 안에서 읽는 것, 파일 이름을 조립하는 것.
.claude/ 나 base/로 옮길 때 아래 경로 줄을 고친다."""
import fnmatch
import os
import re
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'base', 'hooks'))
import hooklib as h  # noqa: E402

SECRET = re.compile(r'(?<![\w.-])\.env(?:\.(?!example\b|sample\b|template\b)[\w-]+)?(?![\w.-])'
                    r'|(?<![\w.-])secrets/'
                    r'|\.ssh/id_[\w-]+(?![\w.-])'
                    r'|\.aws/credentials')
RUNNER = re.compile(r'(?<![\w.-])(?:[\w./~-]*/)?(?:python[\d.]*|node|deno|bun|ruby|perl|php|bash|sh|zsh)(?![\w.-])')
INLINE = re.compile(r'\s(?:-[A-Za-z]*[cer]|--eval|--print|-p|-)(?=\s|$|["\'])')


def inline_code(cmd):
    """인라인 코드를 넘기는 실행마다 (실행기 이름, 그 코드가 든 구간)."""
    masked = h.mask_command(cmd)
    spans = h.heredoc_spans(cmd)
    for m in RUNNER.finditer(masked):
        if not h.at_command_start(masked, m.start()):
            continue
        end = re.compile(r'\n|;|&&|\|\||\|').search(masked, m.end())
        end = end.start() if end else len(cmd)
        head = masked[m.end():end]
        body = [cmd[a:b] for a, b in spans if m.end() < a <= end + 1]
        if body and '<<' in head:
            yield m.group(0), cmd[m.end():end] + '\n' + body[0]
        elif INLINE.search(head):
            yield m.group(0), cmd[m.end():end]


READER = re.compile(r'(?<![\w.-])(?:[\w./~-]*/)?(?:cat|head|tail|less|more|nl|tac|od|xxd|hexdump|strings|base64|bat'
                    r'|grep|egrep|fgrep|rg|awk|sed|cut|sort|uniq|diff|cp|source)(?![\w.-])')
# 셸이 .env 계열로 확장할 수 있는 이름. 예시 파일은 대상 아님.
SECRET_NAMES = ('.env', '.env.local', '.env.development', '.env.production', '.env.test', '.env.staging')


def glob_to_secret(cmd):
    """읽기 명령의 인용 안 된 글롭 인수가 .env 계열 이름으로 확장될 수 있으면 (명령, 인수).
    셸 글롭은 앞의 점을 글자 그대로 적어야 점 파일에 맞으므로 이름이 '.'으로 시작하는 인수만 본다.
    훅이 못 보는 것: 중괄호 확장(.{e,x}nv), 따옴표를 끼운 이름, 변수로 조립한 이름, grep -r 처럼 이름 없는 재귀 읽기."""
    masked = h.mask_command(cmd)
    for m in READER.finditer(masked):
        if not h.at_command_start(masked, m.start()):
            continue
        end = re.compile(r'\n|;|&&|\|\||\|').search(masked, m.end())
        for tok in masked[m.end():end.start() if end else len(masked)].split():
            tok = tok.lstrip('<>')
            name = tok.rsplit('/', 1)[-1]
            if tok.startswith('-') or not name.startswith('.') or not re.search(r'[*?\[]', name):
                continue
            if any(fnmatch.fnmatchcase(n, name) for n in SECRET_NAMES):
                yield m.group(0), tok


def main():
    cmd = h.command_of(h.read_input())
    for runner, tok in glob_to_secret(cmd):
        h.decision('ask', 'secret-read-check: {} 의 인수 {} 가 .env 로 확장될 수 있음. 이름을 흐려 적으면 거부 규칙을 '
                   '거치지 않고 읽히니 내용이 대화에 들어와도 되는지 확인하세요.'.format(os.path.basename(runner), tok))
        return
    for runner, code in inline_code(cmd):
        found = SECRET.search(code)
        if found:
            h.decision('ask', 'secret-read-check: {} 에 넘기는 코드에 비밀 파일 경로({})가 있음. '
                       '거부 규칙을 거치지 않고 읽힐 수 있으니 내용이 대화에 들어와도 되는지 확인하세요.'
                       .format(os.path.basename(runner), found.group(0)))
            return


if __name__ == '__main__':
    main()
