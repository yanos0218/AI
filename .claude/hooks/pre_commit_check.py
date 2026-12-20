"""pre-commit-check 본체(이 저장소 전용). git commit 앞에서 문서 상한·markdownlint·shellcheck·크램을 돌린다.
실패하면 deny, base/·규칙 문서 커밋에 이슈 번호가 없으면 ask, 코드 커밋에 CHANGELOG가 없으면 경고만 한다.
셸 본체를 옮긴 것(Issue #334): 검사 출력의 역슬래시·탭 때문에 차단 응답이 깨진 JSON이 되던 문제.
외부 검사는 셸 입구가 넘긴 bash(PRE_COMMIT_BASH)로 돌린다. Windows에서 파이썬이 'bash'를 그냥 부르면
System32의 WSL bash가 잡히고, npx는 npx.cmd라 직접 실행이 안 된다."""
import io
import json
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'base', 'hooks'))
import hooklib as h  # noqa: E402

GIT = r'git(?:[ \t]+-C[ \t]+\S+)*[ \t]+'


def sh(script, *args):
    """(종료 코드, 표준 출력+오류)."""
    bash = os.environ.get('PRE_COMMIT_BASH') or 'bash'
    p = subprocess.run([bash, '-c', script, '_'] + list(args), cwd=ROOT,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return p.returncode, p.stdout.decode('utf-8', 'replace').rstrip('\n')


def git_names(*args):
    p = subprocess.run(['git', '-c', 'core.quotepath=off'] + list(args), cwd=ROOT,
                       stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    return p.stdout.decode('utf-8', 'replace').splitlines()


def script_of(cmd):
    """bash x.sh, ./x.sh 로 감싼 명령이면 그 스크립트 내용(Issue #73)."""
    for line in cmd.split('\n'):
        m = re.match(r'\s*(?:bash|sh|source)\s+([^\s&|;]+)', line) or re.match(r'\s*(\./[^\s&|;]+\.sh)', line)
        if m and m.group(1).endswith('.sh'):
            try:
                with io.open(os.path.join(ROOT, m.group(1)), encoding='utf-8', errors='replace') as f:
                    return f.read()
            except (OSError, IOError):
                return ''
    return ''


def main():
    cmd = h.command_of(h.read_input())
    text = cmd + '\n' + script_of(cmd)
    if not re.search(GIT + 'commit', text):
        return

    # 훅은 명령 실행 전에 돈다. add나 commit -a가 같이 있으면 아직 안 올라간 파일도 본다(Issue #192)
    widen = 0
    if re.search(r'commit[^|;&\n]*[ \t](?:-[a-zA-Z]*a[a-zA-Z]*|--all)(?=\s|$)', text):
        widen = 1
    if re.search(GIT + 'add', text):
        widen = 2

    def changed(kinds):
        names = git_names('diff', '--cached', '--name-only', '--diff-filter=' + kinds)
        if widen:
            names += git_names('diff', '--name-only', '--diff-filter=' + kinds)
        if widen == 2:
            names += git_names('ls-files', '--others', '--exclude-standard')
        return sorted(set(n for n in names if n))

    failures = []

    def run(title, lines, script, *args, **kw):
        code, out = sh(script, *args)
        if code != 0:
            got = out.split('\n')
            got = got[:lines] if kw.get('head') else got[-lines:]
            failures.append('{} 실패: {}'.format(title, ' '.join(got)))

    run('check-docs.sh', 5, 'bash tools/check-docs.sh')
    md = [f for f in changed('ACM') if f.endswith('.md')]
    if md:
        run('markdownlint', 8, 'npx --yes markdownlint-cli2 "$@"', *md)
    shell = [f for f in changed('ACM') if f.endswith('.sh')]
    if shell:
        run('shellcheck', 8, 'npx --yes shellcheck -S warning "$@"', *shell)
    if any(f.endswith('.md') for f in git_names('diff', '--cached', '--name-only', '--diff-filter=ACM')):
        run('목록 줄바꿈 규칙(크램, 오탐이면 tools/check-cram.sh --add-exception <file> <line>)', 10,
            'bash tools/check-cram.sh --staged', head=True)
    if failures:
        h.decision('deny', 'pre-commit-check 실패, 커밋 차단: ' + ' / '.join(failures))
        return

    if 'chore(release):' not in text:
        touched = changed('ACM')
        if any(re.match(r'base/|docs/.*\.md$|CLAUDE\.md$', f) for f in touched) and not re.search(r'#\d', text):
            h.decision('ask', 'base/ 또는 docs 규칙 문서를 바꾸는 커밋인데 메시지에 이슈 번호(#숫자)가 없습니다. 이슈 없이 진행할까요?')
            return

    # 승인 흐름은 그대로 두고 Claude(additionalContext)와 사용자(systemMessage)에게 알린다(Issue #192)
    if 'chore(release):' not in text and 'Docs: 해당 없음' not in text:
        touched = changed('ACMD')
        if any(re.match(r'base/|tools/[^/]+\.(?:sh|py)$', f) for f in touched) and 'CHANGELOG.md' not in touched:
            warn = '[doc-sync 경고] base/ 또는 tools/ 스크립트를 바꾸는 커밋인데 CHANGELOG.md가 스테이징돼 있지 않습니다.'
            print(json.dumps({'systemMessage': warn, 'hookSpecificOutput': {
                'hookEventName': 'PreToolUse',
                'additionalContext': warn + ' [Unreleased]를 같은 커밋에서 갱신하세요. 갱신할 문서가 없으면 '
                                     '커밋 본문에 「Docs: 해당 없음(이유)」를 적으세요.'}}, ensure_ascii=False))


if __name__ == '__main__':
    main()
