#!/usr/bin/env bash
# subissue-check 셸 입구(초안, Issue #332). 이슈 댓글을 올리는 명령일 때만 파이썬 본체(subissue_check.py)를 부른다.
# 확인이 목적인 훅이라 판정에 실패하면 확인 창을 띄운다(fail-closed).
set -u
IFS= read -r -d '' input || true
case "${input}" in
  *gh*comment*) ;;
  *) exit 0 ;;
esac
ask() {
  printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"subissue-check가 댓글 본문을 확인하지 못해 확인을 요청함(파이썬 없음 등). 남은 작업에 이슈 번호가 있는지 확인하세요."}}'
  exit 0
}
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
[[ -n "${PY}" ]] || ask
[[ "${0}" == */* ]] && here="${0%/*}" || here=.
if [[ -n "${LC_ALL:-}" && "${OSTYPE:-}" == linux* ]]; then export LC_ALL=C.UTF-8; fi
out="$(printf '%s' "${input}" | PYTHONIOENCODING=utf-8 "${PY}" "${here}/subissue_check.py")" || ask
printf '%s' "${out}"
exit 0
