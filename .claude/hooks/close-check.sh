#!/usr/bin/env bash
# close-check 셸 입구(이 저장소 전용). 이슈를 닫는 명령일 때만 파이썬 본체(close_check.py)를 부른다.
# 확인이 목적인 훅이라 판정에 실패하면 확인 창을 띄운다(fail-closed).
set -u
IFS= read -r -d '' input || true
case "${input}" in
  *gh*close*) ;;
  *) exit 0 ;;
esac
ask() {
  printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"close-check가 이슈 상태를 확인하지 못해 확인을 요청함(파이썬 없음, gh 조회 실패 등, ~/.claude/hook-errors.log 참고). 닫기 전 마지막 댓글의 남은 미검증 절을 확인하세요."}}'
  exit 0
}
# python3·python 중 실제로 실행되는 것을 고른다(Windows 스토어 별칭 python3는 이름만 있고 실행하면 실패, Issue #255)
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
[[ -n "${PY}" ]] || ask
[[ "${0}" == */* ]] && here="${0%/*}" || here=.
# Linux에서 LC_ALL이 C·POSIX·없는 로캘이면 파이썬 3.6이 한글 경로에서 예외를 낸다(Issue #306)
if [[ -n "${LC_ALL:-}" && "${OSTYPE:-}" == linux* ]]; then export LC_ALL=C.UTF-8; fi
out="$(printf '%s' "${input}" | PYTHONIOENCODING=utf-8 "${PY}" "${here}/close_check.py")" || ask
printf '%s' "${out}"
exit 0
