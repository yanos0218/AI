"""secret-read-check 본체(초안, Issue #347). 거부 규칙이 못 보는 인라인 코드 실행의 비밀 파일 접근을 확인한다.
python3 -c, node -e, heredoc을 넘긴 python 처럼 코드를 직접 넘기는 명령에 .env·secrets/·SSH 개인키·AWS 자격 증명
경로가 있으면 ask. 이름을 그대로 적은 cat 같은 읽기는 permissions.deny가 맡지만, 이름을 글롭으로 흐려 적은 것(cat .en*)은
deny가 못 보므로 이 훅이 따로 ask한다(2026-12-25, Issue #347 시험에서 통과 확인).
재귀 읽기(grep -r, rg --hidden)는 이름이 없어 폴더를 실제로 걸어 비밀 파일이 있을 때만 ask한다(Issue #347).
PowerShell 도구는 거부 규칙이 적용되는지 문서에 없어, 이름을 그대로 적은 읽기(Get-Content .env)도 ask한다(Issue #347).
훅이 못 보는 것: 스크립트 파일 안에서 읽는 것, 파일 이름을 조립하는 것(PowerShell 변수·Join-Path 포함).
.claude/ 나 base/로 옮길 때 아래 경로 줄을 고친다."""
import fnmatch
import os
import re
import shlex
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


GREPPER = re.compile(r'(?<![\w.-])(?:[\w./~-]*/)?(?:grep|egrep|fgrep|rg)(?![\w.-])')
SKIP_DIRS = {'.git', 'node_modules', '.venv', 'venv', '__pycache__'}
WALK_MAX_DEPTH, WALK_MAX_ENTRIES = 6, 20000


def is_secret_file(name):
    return name == '.env' or (name.startswith('.env.') and not re.search(r'\.(example|sample|template)$', name))


def find_secret(top, includes, skip_env, skip_secrets):
    """top 아래에서 .env 계열 파일이나 secrets 폴더를 찾아 첫 경로를 돌려준다. 깊이·개수에 상한을 둔다."""
    seen = 0
    for root, dirs, files in os.walk(top):
        depth = root[len(top):].count(os.sep)
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS] if depth < WALK_MAX_DEPTH else []
        seen += len(dirs) + len(files)
        if seen > WALK_MAX_ENTRIES:
            return None
        if not skip_secrets and 'secrets' in dirs and not includes:
            return os.path.join(root, 'secrets')
        if not skip_env:
            for f in files:
                if is_secret_file(f) and (not includes or any(fnmatch.fnmatchcase(f, i) for i in includes)):
                    return os.path.join(root, f)
    return None


def recursive_secret(cmd, cwd):
    """이름을 적지 않는 재귀 읽기(grep -r, rg --hidden)가 지나는 폴더에 실제로 비밀 파일이 있으면 (명령, 경로).
    폴더를 직접 걸어 보므로 비밀 파일이 없는 곳에서는 묻지 않는다. 훅이 못 보는 것: 인용 안의 폴더 이름, 심볼릭 링크, 깊이 6 아래."""
    masked = h.mask_command(cmd)
    for m in GREPPER.finditer(masked):
        if not h.at_command_start(masked, m.start()):
            continue
        end = re.compile(r'\n|;|&&|\|\||\|').search(masked, m.end())
        seg = cmd[m.end():end.start() if end else len(cmd)]
        try:
            toks = shlex.split(seg)
        except ValueError:
            toks = seg.split()
        name = os.path.basename(m.group(0))
        flags = [t for t in toks if t.startswith('-')]
        if name == 'rg':
            rec = any(t in ('--hidden', '-.', '--no-ignore') or re.fullmatch(r'-u{2,}\w*', t) for t in flags)
        else:
            rec = any(re.fullmatch(r'-[A-Za-z]*[rR][A-Za-z]*', t) or t == '--recursive' for t in flags)
        if not rec:
            continue
        excl = [t for t in flags if t.startswith(('--exclude=', '--glob=', '-g'))]
        skip_env = any('env' in t for t in excl)
        skip_secrets = any(t.startswith('--exclude-dir') and 'secrets' in t for t in flags)
        includes = [t.split('=', 1)[1] for t in flags if t.startswith('--include=')]
        paths = [os.path.expanduser(t) for t in toks if not t.startswith('-')]
        paths = [p if os.path.isabs(p) else os.path.join(cwd, p) for p in paths]
        dirs = [p for p in paths if os.path.isdir(p)]
        if not dirs:
            if any(os.path.exists(p) for p in paths):
                continue  # 파일만 지정한 읽기
            dirs = [cwd]
        for d in dirs:
            found = find_secret(d, includes, skip_env, skip_secrets)
            if found:
                yield m.group(0), found


# ---------- PowerShell ----------
# 명령 자리: 줄 시작, ; | ( { & 뒤, 변수 대입(=) 뒤.
PS_HEAD = r'(?:^|[\n;|({&=])\s*'
PS_READER = re.compile(PS_HEAD + r'(get-content|gc|cat|type|select-string|sls|import-csv|copy-item|copy|cp|cpi)(?=\s|$)', re.I)
PS_LISTER = re.compile(PS_HEAD + r'(get-childitem|gci|ls|dir)(?=\s|$|[|)])', re.I)
PS_RECURSE = re.compile(r'-r(?:e(?:c(?:u(?:r(?:s(?:e)?)?)?)?)?)?$', re.I)
PS_HERE = re.compile(r"@(['\"])[ \t]*\r?\n(.*?)\r?\n\1@", re.S)
PS_DOTNET = re.compile(r'\[(?:system\.)?io\.file\]::(?:read|open)\w*', re.I)
PS_SELECT = ('select-string', 'sls')
PS_COPY = ('copy-item', 'copy', 'cp', 'cpi')


def ps_statements(text):
    """따옴표 밖의 ; 와 줄바꿈으로 나눈 문장들."""
    masked, start = h.quote_mask(text), 0
    for m in re.finditer(r'[;\n]', masked):
        yield text[start:m.start()], masked[start:m.start()]
        start = m.end()
    yield text[start:], masked[start:]


def ps_tokens(segment):
    try:
        toks = shlex.split(segment, comments=True)
    except ValueError:
        toks = segment.split()
    return [t.strip('(){},') for tok in toks for t in tok.split(',') if t.strip('(){},')]


def ps_paths(name, args):
    """읽기 명령의 인수 중 읽을 대상이 될 수 있는 것. 찾는 말(-Pattern)과 복사 목적지는 뺀다."""
    named, positional, flag = [], [], None
    for a in args:
        if a.startswith('-'):
            flag = a.lower()
            continue
        if flag in ('-pattern', '-destination', '-filter', '-include', '-exclude', '-encoding'):
            pass
        elif flag in ('-path', '-literalpath', '-lp'):
            named.append(a)
        else:
            positional.append(a)
        flag = None
    if name in PS_SELECT and not any(a.lower().startswith('-pat') for a in args):
        positional = positional[1:]
    if name in PS_COPY:
        positional = [] if named else positional[:1]
    return named + positional


def wildcard_secret(tok, cwd):
    """와일드카드 인수가 비밀 파일에 맞으면 그 이름. PowerShell의 * 는 점 파일에도 맞으므로 실제 폴더를 본다."""
    head, _, name = tok.rpartition('/')
    if not re.search(r'[*?\[]', name):
        return None
    name = name.lower()
    if name.startswith('.') and any(fnmatch.fnmatchcase(n, name) for n in SECRET_NAMES):
        return tok
    folder = os.path.join(cwd, os.path.expanduser(head or ('/' if tok.startswith('/') else '.')))
    try:
        files = os.listdir(folder)
    except OSError:
        return None
    for f in files:
        if is_secret_file(f.lower()) and fnmatch.fnmatchcase(f.lower(), name):
            return os.path.join(folder, f)
    return None


def ps_recursive(segment, cwd):
    """Get-ChildItem -Recurse 결과를 읽는 문장이 지나는 폴더의 비밀 파일 경로."""
    masked = h.quote_mask(segment)
    for m in PS_LISTER.finditer(masked):
        args = ps_tokens(segment[m.end():].split('|')[0])
        if not any(PS_RECURSE.match(a) for a in args):
            continue
        values = {'-filter': [], '-include': [], '-exclude': [], '-path': []}
        flag = None
        for a in args:
            if a.startswith('-'):
                flag = a.lower()
                if flag not in values and flag != '-literalpath':
                    flag = None
                continue
            values['-path' if flag in (None, '-literalpath') else flag].append(a)
            flag = None
        excl = ' '.join(values['-exclude']).lower()
        includes = values['-filter'] + values['-include']
        dirs = [os.path.join(cwd, os.path.expanduser(p)) for p in values['-path']]
        for d in [d for d in dirs if os.path.isdir(d)] or [cwd]:
            found = find_secret(d, includes, 'env' in excl, 'secrets' in excl)
            if found:
                return found
    return None


def powershell(cmd, cwd):
    """PowerShell 명령에서 확인이 필요한 이유 한 줄. 없으면 None."""
    text = cmd.replace('\\', '/')
    for m in PS_HERE.finditer(text):
        if re.match(r'\s*\|\s*(?:python[\d.]*|node)\b', text[m.end():]) and SECRET.search(m.group(2)):
            return 'here-string으로 넘기는 코드에 비밀 파일 경로({})가 있음'.format(SECRET.search(m.group(2)).group(0))
    text = PS_HERE.sub("''", text)
    for seg, masked in ps_statements(text):
        dotnet = PS_DOTNET.search(masked)
        if dotnet and SECRET.search(seg):
            return '{} 가 비밀 파일({})을 읽음'.format(dotnet.group(0), SECRET.search(seg).group(0))
        readers = list(PS_READER.finditer(masked))
        if not readers:
            continue
        found = ps_recursive(seg, cwd)
        if found:
            return '하위 폴더까지 읽는 명령이 비밀 파일({})이 있는 폴더를 지남. 빼려면 -Exclude .env,secrets 를 붙이세요'.format(found)
        calls = [(m.group(1).lower(), m.end()) for m in readers]
        calls += [('get-childitem', m.end()) for m in PS_LISTER.finditer(masked)]
        for name, end in calls:
            pipe = masked.find('|', end)
            args = ps_tokens(seg[end:pipe if pipe >= 0 else len(seg)])
            if name == 'get-childitem' and any(PS_RECURSE.match(a) for a in args):
                continue
            for tok in ps_paths(name, args):
                hit = SECRET.search(tok.lower())
                if hit:
                    return '{} 가 비밀 파일({})을 읽음'.format(name, hit.group(0))
                if wildcard_secret(tok, cwd):
                    return '{} 의 인수 {} 가 비밀 파일에 맞음'.format(name, tok)
    return None


def main():
    inp = h.read_input()
    cmd = h.command_of(inp)
    if inp.get('tool_name') == 'PowerShell':
        reason = powershell(cmd, inp.get('cwd') or os.getcwd())
        if reason:
            h.decision('ask', 'secret-read-check: {}. 내용이 대화에 들어와도 되는지 확인하세요.'.format(reason))
            return
        cmd = cmd.replace('\\', '/')  # 아래 grep·rg·python -c 판정은 Bash와 같이 본다
    for runner, found in recursive_secret(cmd, inp.get('cwd') or os.getcwd()):
        h.decision('ask', 'secret-read-check: {} 의 재귀 읽기가 비밀 파일({})이 있는 폴더를 지남. 이름을 적지 않아도 내용이 '
                   '대화에 들어올 수 있으니 확인하세요. 빼려면 --exclude=.env --exclude-dir=secrets 를 붙이세요.'
                   .format(os.path.basename(runner), found))
        return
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
