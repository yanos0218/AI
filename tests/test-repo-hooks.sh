#!/usr/bin/env bash
# 자동 시험이 없던 훅 3개를 시험한다(Issue #319): .claude/hooks/pre-commit-check.sh·session-end-check.sh, base/hooks/gh-throttle.sh.
#   bash tests/test-repo-hooks.sh
# shellcheck disable=SC2034  # out·rc·ts는 chk의 eval 문자열 안에서 씀
# 임시 git 저장소에 훅을 복사해 돌리고, HOME도 임시 폴더로 바꿔 실제 설정과 저장소는 건드리지 않는다.
set -u
cd "$(dirname "${0}")/.." || exit 1
root="$(pwd)"
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
export TMPDIR="${T}"
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
pass=0; fail=0
chk() { if eval "$2"; then pass=$((pass+1)); else fail=$((fail+1)); printf '  FAIL %s\n' "$1"; fi; }

R="${T}/repo"
mkdir -p "${R}/.claude/hooks" "${R}/tools" "${R}/base" "${R}/docs"
cp .claude/hooks/pre-commit-check.sh .claude/hooks/pre_commit_check.py .claude/hooks/session-end-check.sh "${R}/.claude/hooks/"
mkdir -p "${R}/base/hooks"; cp base/hooks/hooklib.py "${R}/base/hooks/"
echo old > "${R}/docs/PROGRESS.md"
printf '#!/usr/bin/env bash\nexit "${DOCS_RC:-0}"\n' > "${R}/tools/check-docs.sh"
git -C "${R}" init -q
git -C "${R}" add -A
git -C "${R}" -c user.name=t -c user.email=t@example.com commit -qm init

echo "== pre-commit-check"
precommit() { printf '{"tool_input":{"command":"%s"}}' "$1" | bash "${R}/.claude/hooks/pre-commit-check.sh" 2>/dev/null; }
out="$(precommit 'ls -la')"
chk '커밋이 아니면 출력 없음'                 '[[ -z "${out}" ]]'
out="$(DOCS_RC=1 precommit 'git commit -m x')"
chk '문서 검사가 실패하면 커밋 차단'          '[[ "${out}" == *\"deny\"* ]]'
# 검사 출력에 역슬래시·탭·따옴표가 있어도 응답이 올바른 JSON이어야 차단된다(Issue #334)
cp "${R}/tools/check-docs.sh" "${T}/check-docs.orig"
printf '%s\n' "printf '%s\\t%s\\n' 'FAIL \\d+' '\"x\"'; exit 1" > "${R}/tools/check-docs.sh"
out="$(precommit 'git commit -m x')"
chk '특수문자 출력에도 차단 응답이 JSON'     'printf "%s" "${out}" | "${PY}" -c "import json,sys; sys.exit(0 if json.loads(sys.stdin.buffer.read().decode(\"utf-8\"))[\"hookSpecificOutput\"][\"permissionDecision\"]==\"deny\" else 1)"'
cp "${T}/check-docs.orig" "${R}/tools/check-docs.sh"
echo 'x=1' > "${R}/base/a.conf"; git -C "${R}" add base/a.conf
out="$(precommit 'git commit -m \"feat: x\"')"
chk 'base 변경에 이슈 번호가 없으면 확인'     '[[ "${out}" == *\"ask\"* ]]'
out="$(precommit 'git commit -m \"feat: x Refs #1\"')"
chk '이슈 번호가 있으면 CHANGELOG 경고만'     '[[ "${out}" == *doc-sync* && "${out}" != *permissionDecision* ]]'
git -C "${R}" reset -q; rm -f "${R}/base/a.conf"

echo "== session-end-check"
sessionend() { bash "${R}/.claude/hooks/session-end-check.sh" </dev/null; }
out="$(sessionend)"
chk '바뀐 것이 없으면 출력 없음'              '[[ -z "${out}" ]]'
echo 'x=1' > "${R}/base/a.conf"
out="$(sessionend)"
chk 'base만 바뀌면 PROGRESS 갱신 안내'        '[[ "${out}" == *PROGRESS.md* && "${out}" == *systemMessage* ]]'
echo p > "${R}/docs/PROGRESS.md"
out="$(sessionend)"
chk 'PROGRESS도 바뀌면 이슈 댓글 안내'        '[[ "${out}" == *"미커밋 변경"* ]]'

echo "== gh-throttle"
export HOME="${T}/home"; mkdir -p "${HOME}"
ts="${HOME}/.claude/state/gh-mutation-last-ts"
throttle() { printf '{"tool_input":{"command":"%s"}}' "$1" | bash "${root}/base/hooks/gh-throttle.sh"; }
out="$(throttle 'gh issue view 1')"; rc=$?
chk '조회 명령은 지연 기록 없이 통과'         '[[ -z "${out}" && "${rc}" = 0 && ! -e "${ts}" ]]'
out="$(throttle 'gh issue comment 1 -b x')"; rc=$?
chk '쓰기 명령은 시각을 기록하고 통과'        '[[ -z "${out}" && "${rc}" = 0 && -s "${ts}" ]]'
t0=$SECONDS; throttle 'gh issue close 1'; dt=$((SECONDS - t0))
chk "연달아 쓰면 간격을 둠(${dt}초)"          '[[ "${dt}" -ge 1 ]]'
chk '잠금 폴더가 남지 않음'                   '[[ ! -d "${HOME}/.claude/state/gh-mutation.lock" ]]'

echo "통과 ${pass} / 실패 ${fail}"
[[ "${fail}" -eq 0 ]]
