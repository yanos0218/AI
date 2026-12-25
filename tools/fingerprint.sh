#!/usr/bin/env bash
# 기기 지문(Issue #186) — 같은 지침인데 기기·세션마다 반응이 다를 때, 반응에 영향을 주는 값을 10여 줄로 찍는다.
# 기기마다 실행해 출력을 diff로 비교한다. 아무것도 고치지 않고, 세션 시작 때 자동으로 돌리지 않는다(토큰 소비 방지).
#   bash tools/fingerprint.sh > fp-이 기기.txt      다른 기기에서: bash tools/fingerprint.sh | diff fp-이 기기.txt -
# 각 줄 앞의 [공통]은 기기끼리 같아야 하는 값(차이가 있으면 어긋남), [기기별]은 달라도 정상인 값이다(Issue #197, docs/os-differences.md).
#   bash tools/fingerprint.sh --common             [공통] 줄만 출력, 두 기기의 이 출력을 diff해서 비어 있으면 일치
# 공개 저장소 Issue에 붙여도 되도록 사용자명·호스트명·경로·환경변수 값·토큰은 출력하지 않는다(키 이름과 개수만).
set -u
COMMON_ONLY=0
[[ "${1:-}" == "--common" ]] && COMMON_ONLY=1
SCRIPT_DIR="$(cd "$(dirname "${0}")" && pwd)"
# 현재 작업 폴더가 속한 저장소(없으면 그 폴더)의 CLAUDE.md·memory를 본다
ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
CLAUDE_HOME="${CLAUDE_CONFIG_DIR:-${HOME}/.claude}"
# python3·python 중 실제로 실행되는 것을 고른다(Windows 스토어 별칭 python3는 이름만 있고 실행하면 실패, Issue #255)
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
[[ -n "${PY}" ]] || { echo "python3 또는 python이 필요함"; exit 1; }

CLI="PATH에 없음"
if command -v claude >/dev/null 2>&1; then CLI="$(claude --version 2>/dev/null | head -n 1)"; fi

EXT="없음"
for d in "${HOME}"/.vscode/extensions/anthropic.claude-code-*; do
  [[ -d "${d}" ]] && EXT="$(basename "${d}" | sed 's/^anthropic\.claude-code-//')"
done

"${PY}" -I - "${CLAUDE_HOME}" "${ROOT}" "${CLI}" "${EXT}" "$(uname -sm)" "${SCRIPT_DIR}" "${COMMON_ONLY}" <<'PY'
import glob, hashlib, io, json, os, re, subprocess, sys

home, root, cli, ext, osname, script_dir, common_only = sys.argv[1:8]
sys.path.insert(0, script_dir)
import settings_merge as sm

# Windows는 출력이 파이프이면 cp1252·cp949 등으로 나가 한글에서 UnicodeEncodeError가 난다. -I가 PYTHONIOENCODING을 무시하므로 코드에서 고정한다(Issue #197, 파이썬 3.6 대응 Issue #202)
sm.utf8_stdio()


def sha(path):
    try:
        with io.open(path, 'rb') as f:
            data = f.read()
    except OSError:
        return '없음'
    return '%s(%d줄)' % (hashlib.sha256(data).hexdigest()[:12], data.count(b'\n'))


def lines(path):
    try:
        with io.open(path, encoding='utf-8') as f:
            return [x.rstrip('\n') for x in f]
    except OSError:
        return []


def count(pattern):
    return len(glob.glob(os.path.join(home, pattern)))


ver = lines(os.path.join(home, '.claude-config-version'))
settings = {}
try:
    with io.open(os.path.join(home, 'settings.json'), encoding='utf-8') as f:
        settings = json.load(f)
except (OSError, ValueError):
    pass
perm = settings.get('permissions') or {}
slug = re.sub(r'[^A-Za-z0-9]', '-', root)
memory = len(glob.glob(os.path.join(home, 'projects', slug, 'memory', '*.md')))

# 설치본이 저장소 현재 base/와 같은지(Issue #203). 두 기기의 설치 해시가 같아도 둘 다 낡을 수 있어 저장소와 직접 비교한다
# 저장소를 pull한 시점에 따라 달라지므로 [기기별]이다
installed_hash = ver[2] if len(ver) > 2 else ''
try:
    repo_hash = subprocess.check_output(['git', '-C', script_dir, 'rev-parse', 'HEAD:base'], stderr=subprocess.DEVNULL).decode().strip()
except (OSError, subprocess.CalledProcessError):
    repo_hash = ''
if not installed_hash:
    fresh = '비교 못 함(설치 버전 파일에 해시 없음)'
elif not repo_hash:
    fresh = '비교 못 함(저장소 base 해시를 못 읽음)'
elif installed_hash == repo_hash:
    fresh = '최신'
else:
    fresh = '낡음(저장소 %s)' % repo_hash[:8]

# 같아야 하는 값. 여기 없는 행은 [기기별](달라도 정상)
COMMON = {'설치 기본영역 해시', '전역 지침', '훅·스킬·에이전트 수', 'settings model', 'settings modelSettings',
          'settings effortLevel', 'settings env 키', '모델 환경변수', 'settings base 대비', 'permissions 추가 키', '저장소 CLAUDE.md'}

# base/settings.example.json과 병합했을 때 바뀔 키가 없는지, 사용자가 얹은 키·항목은 무엇인지
base_path = os.path.join(script_dir, '..', 'base', 'settings.example.json')
base = {}
try:
    base = sm.load(base_path)
    dirs = sm.access_dirs(os.path.join(home, 'settings.json'), base_path)
    changed = sm.merge(settings, base, dirs)[1]
    vs_base = 'same' if not changed else 'DIFF ' + ' '.join(changed)
    mine = '; '.join(sm.extras(settings, base, dirs)) or '없음'
except (OSError, ValueError) as e:
    vs_base, mine = '비교 못 함(%s)' % type(e).__name__, '비교 못 함'
# base가 정한 키와 설치가 기기별로 계산하는 additionalDirectories(경로가 기기마다 다름)는 사용자 추가가 아니다
base_perm = base.get('permissions') or {}
extra_perm = ' '.join('%s=%s' % (k, json.dumps(v)) for k, v in sorted(perm.items())
                      if k not in ('allow', 'deny', 'additionalDirectories') and k not in base_perm) or '없음'

# /model opus 별칭은 CLI 2.1.354 이상에서 Opus 5.6, 미만에서 Opus 5.5로 풀린다(Issue #357). 터미널 CLI와 VS Code 확장 중 낮은 쪽으로 판정한다
def _ver(s):
    m = re.search(r'(\d+)\.(\d+)\.(\d+)', s)
    return tuple(int(x) for x in m.groups()) if m else None
_found = [(n, _ver(v)) for n, v in (('터미널 CLI', cli), ('VS Code 확장', ext)) if _ver(v)]
if not _found:
    alias56 = '비교 못 함(CLI·확장 버전을 못 읽음)'
else:
    _low = min(_found, key=lambda x: x[1])
    if _low[1] >= (2, 1, 354):
        alias56 = '충족(2.1.354 이상, /model opus는 Opus 5.6)'
    else:
        alias56 = '미달(%s %s) — /model opus는 Opus 5.5로 풀림, 5.6은 2.1.354 이상' % (_low[0], '.'.join(str(x) for x in _low[1]))

rows = [
    ('기기 OS', osname),
    ('설치 버전', ver[1] if len(ver) > 1 else '없음'),
    ('설치 기본영역 해시', (ver[2][:12] if len(ver) > 2 else '없음')),
    ('설치본', fresh),
    ('전역 지침', sha(os.path.join(home, 'CLAUDE.md'))),
    ('rules 파일', ' '.join(sorted(os.path.basename(p) for p in glob.glob(os.path.join(home, 'rules', '*.md')))) or '없음'),
    ('훅·스킬·에이전트 수', '%d·%d·%d' % (count('hooks/*.sh'), count('skills/*/SKILL.md'), count('agents/*.md'))),
    ('settings model', settings.get('model', '(키 없음)')),
    ('settings modelSettings', json.dumps(settings.get('modelSettings', '(키 없음)'), ensure_ascii=False, sort_keys=True)),
    ('settings effortLevel', settings.get('effortLevel', '(키 없음)')),
    ('settings env 키', ' '.join(sorted((settings.get('env') or {}).keys())) or '없음'),
    # settings보다 우선하는 환경변수. 모델 이름·수준 값이라 그대로 출력한다
    ('모델 환경변수', ' '.join('%s=%s' % (k, os.environ[k]) for k in ('ANTHROPIC_MODEL', 'ANTHROPIC_DEFAULT_MODEL', 'CLAUDE_CODE_EFFORT_LEVEL', 'CLAUDE_CODE_SUBAGENT_MODEL') if os.environ.get(k)) or '미설정'),
    ('settings base 대비', vs_base),
    ('permissions 추가 키', extra_perm),
    ('사용자 추가 항목', mine),
    ('권한 허용·차단 수', '%d·%d' % (len(perm.get('allow') or []), len(perm.get('deny') or []))),
    ('CLI 버전', cli),
    ('VS Code 확장 버전', ext),
    ('5.6 별칭 요구 버전', alias56),
    ('저장소 CLAUDE.md', sha(os.path.join(root, 'CLAUDE.md'))),
    ('auto memory 파일 수', str(memory)),
]
for k, v in rows:
    tag = '[공통]' if k in COMMON else '[기기별]'
    if common_only == '1' and tag != '[공통]':
        continue
    print('%s %s = %s' % (tag, k, v))
PY
