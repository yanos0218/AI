#!/usr/bin/env bash
# python-check(초안, Issue #339). 실행되는 파이썬이 없으면 설치를 권하고, 설치 없이 진행할지 확인한다.
# 파이썬과 jq가 없는 PC에서 돌아야 하므로 bash 내장 기능과 mkdir만 쓴다.
# 답할 사람이 없는 실행(claude -p)에서도 확인 요청을 그대로 낸다. 거절로 처리돼 작업이 멈추며,
# 검사가 빠진 채 조용히 진행되는 것보다 낫다고 정했다(2026-12-26 사용자 결정, Issue #339).
#
# 사용법(설정 등록 예, 아직 등록하지 않음):
#   SessionStart(startup)                      bash python-check.sh start  -- Claude에게 설치를 먼저 권하게 함
#   PreToolUse(Bash|PowerShell|Edit|Write|MultiEdit|NotebookEdit)
#                                              bash python-check.sh pre    -- 승인한 적이 없으면 확인 창
#   PostToolUse·PostToolUseFailure(같은 matcher) bash python-check.sh post -- 도구가 실행됨 = 승인함, 그 세션은 안 물음
set -u
mode="${1:-}"
IFS= read -r -d '' input || true

# 실행되는 파이썬이 있으면 0. 있는 PC에서 도구 호출마다 파이썬을 띄우지 않으려고 이름만 찾고,
# 이름만 있고 실행되지 않는 두 경우만 더 본다.
has_python() {
  local c p alias="" stub="${PYCHECK_STUB:-/usr/bin/python3}"
  for c in python3 python; do
    hash "${c}" 2>/dev/null || continue
    p="$(command -v "${c}")"
    # Windows 스토어 별칭은 실행해 봐야 알 수 있는데 한 번에 0.1초 넘게 걸려, 다른 파이썬이 없을 때만 실행한다
    if [[ "${p}" == */WindowsApps/* ]]; then
      alias="${alias} ${c}"
      continue
    fi
    # macOS의 /usr/bin/python3은 개발 도구가 없으면 설치 창만 띄우는 껍데기라 실행해 보지 않는다
    if [[ "${OSTYPE:-}" == darwin* && "${p}" == "${stub}" ]]; then
      xcode-select -p >/dev/null 2>&1 || continue
    fi
    return 0
  done
  for c in ${alias}; do
    "${c}" -c '' >/dev/null 2>&1 && return 0
  done
  return 1
}
has_python && exit 0

install_hint() {
  case "${OSTYPE:-}" in
    msys*|cygwin*|win32*)
      # winget이 없는 PC(구버전 Windows·기업 PC)는 명령을 알려 줘도 못 쓴다(2026-12-20 Sandbox 확인)
      if hash winget 2>/dev/null; then echo "winget install -e --id Python.Python.3.12 (설치 뒤 Claude Code와 터미널 창을 새로 열어야 함)"
      else echo "https://www.python.org/downloads/windows/ 에서 설치 프로그램을 받아 실행(첫 화면의 'Add python.exe to PATH'를 체크, 이 PC에는 winget이 없음, 설치 뒤 Claude Code와 터미널 창을 새로 열어야 함)"
      fi ;;
    darwin*)
      if hash brew 2>/dev/null; then echo "brew install python"
      else echo "xcode-select --install (뜨는 설치 창을 사용자가 직접 눌러야 함, 화면 없는 접속에서는 쓸 수 없음)"
      fi ;;
    *)
      if hash apt-get 2>/dev/null; then echo "sudo apt-get install -y python3 (암호는 사용자가 터미널에 직접 입력)"
      elif hash dnf 2>/dev/null; then echo "sudo dnf install -y python3 (암호는 사용자가 터미널에 직접 입력)"
      else echo "이 배포판의 패키지 관리자로 python3 설치"
      fi ;;
  esac
}

marker=""
if [[ "${input}" =~ \"session_id\"[[:space:]]*:[[:space:]]*\"([A-Za-z0-9_-]+)\" ]]; then
  marker="${CLAUDE_CONFIG_DIR:-${HOME}/.claude}/.python-check/${BASH_REMATCH[1]}"
fi

case "${mode}" in
  start)
    printf '%s\n' "[python-check] 이 PC에는 실행되는 Python이 없습니다. 형식 검사가 빠지고 일부 안전장치가 느슨해집니다. 다른 작업보다 먼저 사용자에게 알리고 설치를 권하세요. 설치 방법: $(install_hint). 사용자가 동의하기 전에는 설치하지 마세요. 설치를 권한 뒤에는 사용자의 답을 받을 때까지 파일 수정·명령 실행 같은 도구 호출을 하지 말고 답을 기다리세요(답 전에 시도하면 확인 창이 먼저 막습니다). 설치하지 않겠다면 그대로 진행하되, 첫 명령·파일 수정 앞에서 확인 창이 뜬다고 알려 주세요."
    ;;
  pre)
    [[ -n "${marker}" && -e "${marker}" ]] && exit 0
    printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"실행되는 Python이 없어 형식 검사가 빠지고 일부 안전장치가 느슨해짐(python-check). 설치를 먼저 하려면 거절하고 설치를 요청하세요. 설치 없이 진행하려면 승인하세요(이 세션에서는 다시 묻지 않음)."}}'
    ;;
  post)
    [[ -n "${marker}" ]] || exit 0
    # 파이썬 설치 명령을 승인한 것은 "없이 진행"이 아니다
    install_re='((winget|apt|apt-get|dnf|yum|brew)[^"]*install[^"]*[Pp]ython|xcode-select[[:space:]]+--install)'
    [[ "${input}" =~ ${install_re} ]] && exit 0
    mkdir -p "${marker%/*}" 2>/dev/null && : >"${marker}"
    ;;
esac
exit 0
