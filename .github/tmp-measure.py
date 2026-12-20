"""임시 측정(Issue #330, 두 훅의 Windows 속도). 측정이 끝나면 lint.yml의 measure job과 함께 지운다."""
import json
import os
import shutil
import statistics
import subprocess
import sys
import tempfile
import time

ROOT = os.getcwd()
BASH = os.environ.get('MEASURE_BASH') or 'bash'
TMP = tempfile.mkdtemp().replace('\\', '/')


def run(script, payload, env, n, limit=120):
    data = json.dumps(payload).encode('utf-8')
    times, out = [], b''
    for _ in range(n):
        a = time.perf_counter()
        try:
            p = subprocess.run([BASH] + script, input=data, env=env, stdout=subprocess.PIPE,
                               stderr=subprocess.PIPE, timeout=limit)
        except subprocess.TimeoutExpired:
            return '>{}초'.format(limit), ''
        times.append((time.perf_counter() - a) * 1000)
        out = p.stdout
    return '{:.0f}ms (최소 {:.0f}, 최대 {:.0f}, {}회)'.format(statistics.median(times), min(times), max(times), n), \
        out.decode('utf-8', 'replace')


def show(name, result):
    took, out = result
    verdict = '확인 창' if '"ask"' in out else '거절' if '"deny"' in out else '출력 {}자'.format(len(out))
    print('{:<34} {}  [{}]'.format(name, took, verdict), flush=True)


# 세션 시작 훅: 설치 버전 파일, GitHub 원격이 있는 저장소, 세션 15개, 대량 조회 10건
home = TMP + '/home'
os.makedirs(home + '/.claude')
proj = TMP + '/proj'
os.makedirs(proj)
repo = ROOT.replace('\\', '/')
tree = subprocess.check_output(['git', 'rev-parse', 'HEAD:base'], cwd=ROOT).decode().strip()
with open(home + '/.claude/.claude-config-version', 'w', newline='\n') as f:
    f.write('{}\nv0.18.6\n{}\n'.format(repo, tree))
open(os.path.join(ROOT, '.git', 'FETCH_HEAD'), 'a').close()
os.utime(os.path.join(ROOT, '.git', 'FETCH_HEAD'))
for i in range(15):
    open('{}/{}.jsonl'.format(proj, i), 'w').close()
with open(home + '/.claude/bulk-read-log.md', 'w', encoding='utf-8') as f:
    f.write('| 2026 | x |\n' * 10)

# 압축 스냅샷 훅: 약 5MB 대화 기록
transcript = TMP + '/t.jsonl'
with open(transcript, 'w', encoding='utf-8') as f:
    for i in range(2500):
        f.write(json.dumps({'message': {'content': [{'type': 'tool_use', 'name': 'Bash', 'id': str(i),
                                                     'input': {'command': 'pytest -q ' + 'x' * 200}}]}}) + '\n')
        f.write(json.dumps({'message': {'content': [{'type': 'tool_result', 'tool_use_id': str(i),
                                                     'content': '3 passed ' + 'y' * 1500}]}}) + '\n')

env = dict(os.environ, HOME=home, CLAUDE_CONFIG_DIR=home + '/.claude')
print('python', sys.version.split()[0], 'jq', bool(shutil.which('jq')), flush=True)
a = []
for _ in range(9):
    t = time.perf_counter()
    subprocess.run([sys.executable, '-c', 'import json,re'])
    a.append((time.perf_counter() - t) * 1000)
print('python 시작', round(statistics.median(a)), 'ms')
show('bash 빈 실행', run(['-c', ':'], {}, env, 9))
show('session-start-check', run(['base/hooks/session-start-check.sh'],
                                {'source': 'startup', 'cwd': repo, 'transcript_path': proj + '/0.jsonl'}, env, 9))
show('compact-snapshot (5MB 기록)', run(['base/hooks/compact-snapshot.sh'],
                                     {'cwd': repo, 'transcript_path': transcript}, env, 5))
guard = ['base/hooks/git-guardrails.sh']
filler = 'echo hello world; ls -la /tmp/abc\n'
for name, size, tail, n in (('ls', 2, '', 9), ('12279자', 12279, '', 5), ('12279자 + 위험 문구', 12279, 'git push origin main', 5),
                            ('40000자', 40000, '', 3), ('100000자', 100000, '', 1)):
    cmd = 'ls' if name == 'ls' else (filler * (size // len(filler) + 1))[:size] + '\n' + tail
    show('git-guardrails ' + name, run(guard, {'tool_name': 'Bash', 'tool_input': {'command': cmd}}, env, n))
# 줄 잇기·따옴표가 많은 입력(가장 불리한 모양)
hard = 'git status \\\n  --short "a b" && echo \'x y\' | grep -n z\n'
for size, tail, n in ((12279, '', 5), (100000, '', 1), (100000, 'git push origin main', 1)):
    cmd = (hard * (size // len(hard) + 1))[:size] + '\n' + tail
    show('git-guardrails 따옴표 {}자{}'.format(size, ' + 위험' if tail else ''),
         run(guard, {'tool_name': 'Bash', 'tool_input': {'command': cmd}}, env, n))
