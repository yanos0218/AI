#!/usr/bin/env bash
# drafts/hooks/python-check.sh 시험(Issue #339). 파이썬이 없는 PC는 PATH를 가짜 폴더 하나로 바꿔 흉내 낸다.
# shellcheck disable=SC2034  # out은 chk가 eval하는 문장에서 씀
set -u
cd "$(dirname "$0")/.." || exit 1
HOOK="${PWD}/drafts/hooks/python-check.sh"
T="$(mktemp -d)"
trap 'rm -rf "${T}"' EXIT
fail=0 n=0
chk() {
  n=$((n + 1))
  if eval "$2"; then echo "  ok    $1"; else echo "  FAIL  $1"; fail=1; fi
}
MKDIR="$(command -v mkdir)"
# $1 = 파일, $2 = 본문. PATH에 둘 가짜 명령을 만든다
stub() {
  mkdir -p "${1%/*}"
  printf '#!%s\n%s\n' "${BASH}" "$2" >"$1"
  chmod +x "$1"
}
stub "${T}/none/mkdir" "exec \"${MKDIR}\" \"\$@\""
# $1 = PATH, $2 = OSTYPE, $3 = 모드, $4 = 입력 JSON
run() { printf '%s' "$4" | PATH="$1" OSTYPE="$2" CLAUDE_CONFIG_DIR="${T}/cfg" PYCHECK_STUB="${T}/mac/python3" "${BASH}" "${HOOK}" "$3"; }
J='{"session_id":"s1","tool_name":"Bash","tool_input":{"command":"ls"}}'
NONE="${T}/none"

echo "== 1. 파이썬이 있으면 아무것도 하지 않음"
stub "${T}/has/python3" 'exit 0'
for m in start pre post; do
  out="$(run "${T}/has" linux-gnu "${m}" "${J}")"
  chk "${m}: 출력 없음" '[[ -z "${out}" ]]'
done
chk "표시 파일을 만들지 않음" '[[ ! -e "${T}/cfg/.python-check" ]]'

echo "== 2. 없으면 안내와 확인 창, 승인 뒤에는 다시 묻지 않음"
out="$(run "${NONE}" linux-gnu start "${J}")"
chk "start: 설치 권유" '[[ "${out}" = *"[python-check]"*"설치를 권하세요"* ]]'
out="$(run "${NONE}" linux-gnu pre "${J}")"
chk "pre: 확인 창" '[[ "${out}" = *"\"permissionDecision\":\"ask\""* ]]'
chk "pre: 올바른 JSON" 'printf "%s" "${out}" | python3 -c "import json,sys; json.load(sys.stdin)" 2>/dev/null || printf "%s" "${out}" | python -c "import json,sys; json.load(sys.stdin)"'
run "${NONE}" linux-gnu post '{"session_id":"s1","tool_input":{"command":"sudo apt-get install -y python3"}}'
out="$(run "${NONE}" linux-gnu pre "${J}")"
chk "설치 명령을 승인한 뒤에는 계속 물음" '[[ "${out}" = *ask* ]]'
run "${NONE}" linux-gnu post "${J}"
out="$(run "${NONE}" linux-gnu pre "${J}")"
chk "다른 명령을 승인한 뒤에는 안 물음" '[[ -z "${out}" ]]'
out="$(run "${NONE}" linux-gnu pre '{"session_id":"s2","tool_input":{}}')"
chk "다른 세션은 다시 물음" '[[ "${out}" = *ask* ]]'
out="$(run "${NONE}" linux-gnu pre '{"tool_input":{"command":"echo \"session_id\":\"s1\""}}')"
chk "session_id가 없으면 물음(명령 속 글자는 안 읽음)" '[[ "${out}" = *ask* ]]'

echo "== 3. 운영체제별 설치 안내"
stub "${T}/winget/winget" 'exit 0'
out="$(run "${T}/winget" msys start "${J}")"
chk "Windows(winget 있음): winget install" '[[ "${out}" = *"winget install -e --id Python.Python.3.12"* ]]'
out="$(run "${NONE}" msys start "${J}")"
chk "Windows(winget 없음): 내려받기 안내" '[[ "${out}" = *"python.org/downloads/windows"*"Add python.exe to PATH"* ]]'
chk "Windows(winget 없음): winget 명령은 안 알려 줌" '[[ "${out}" != *"winget install"* ]]'
out="$(run "${NONE}" linux-gnu start "${J}")"
chk "start: 답을 받을 때까지 도구 호출 금지 안내" '[[ "${out}" = *"답을 받을 때까지"*"도구 호출을 하지 말고"* ]]'
out="$(run "${NONE}" darwin23 start "${J}")"
chk "macOS(brew 없음): xcode-select" '[[ "${out}" = *"xcode-select --install"* ]]'
stub "${T}/brew/brew" 'exit 0'
out="$(run "${T}/brew" darwin23 start "${J}")"
chk "macOS(brew 있음): brew" '[[ "${out}" = *"brew install python"* ]]'
stub "${T}/dnf/dnf" 'exit 0'
out="$(run "${T}/dnf" linux-gnu start "${J}")"
chk "Linux(dnf)" '[[ "${out}" = *"sudo dnf install"* ]]'

echo "== 4. 이름만 있고 실행되지 않는 파이썬"
stub "${T}/x/WindowsApps/python" 'exit 9'
out="$(run "${T}/x/WindowsApps:${NONE}" msys pre '{"session_id":"w1"}')"
chk "Windows 스토어 별칭은 없는 것으로 봄" '[[ "${out}" = *ask* ]]'
stub "${T}/y/WindowsApps/python3" "\"${MKDIR}\" -p \"${T}/alias-ran\""
out="$(run "${T}/y/WindowsApps:${NONE}" msys pre '{"session_id":"w2"}')"
chk "동작하는 스토어 별칭만 있으면 통과" '[[ -z "${out}" && -d "${T}/alias-ran" ]]'
rm -rf "${T}/alias-ran"
stub "${T}/real/python" 'exit 0'
out="$(run "${T}/y/WindowsApps:${T}/real:${NONE}" msys pre '{"session_id":"w3"}')"
chk "다른 파이썬이 있으면 스토어 별칭을 실행하지 않음" '[[ -z "${out}" && ! -e "${T}/alias-ran" ]]'
stub "${T}/mac/python3" 'exit 0'
stub "${T}/mac/xcode-select" 'exit 2'
out="$(run "${T}/mac" darwin23 pre '{"session_id":"m1"}')"
chk "macOS 껍데기(개발 도구 없음)는 없는 것으로 봄" '[[ "${out}" = *ask* ]]'
stub "${T}/mac/xcode-select" 'exit 0'
out="$(run "${T}/mac" darwin23 pre '{"session_id":"m1"}')"
chk "macOS 개발 도구가 있으면 통과" '[[ -z "${out}" ]]'

echo
echo "시험 ${n}건"
[[ "${fail}" = 0 ]] && echo "결과: 통과" || echo "결과: 실패 항목 있음"
exit "${fail}"
