#!/usr/bin/env bash
# PreToolUse(Bash|PowerShell) 훅 — secret-read-check 셸 입구(Issue #347, 2026-12-26 기본 반영). 비밀 파일 이름이 든 명령일 때만 파이썬 본체를 부른다.
# 확인이 목적인 훅이라 판정에 실패하면 확인 창을 띄운다(fail-closed).
set -u
IFS= read -r -d '' input || true
case "${input}" in
  *.[Ee][Nn][Vv]*|*secrets/*|*.ssh/*|*.aws/*|*.e*|*.\**|*.\?*|*.\[*|*grep*|*rg\ *) ;;
  # PowerShell은 백슬래시 경로, 와일드카드 *(점 파일에도 맞음), -Recurse도 본체가 본다.
  *'"PowerShell"'*)
    case "${input}" in
      *secrets*|*.ssh*|*.aws*|*\**|*\?*|*-[Rr]*) ;;
      *) exit 0 ;;
    esac ;;
  *) exit 0 ;;
esac
ask() {
  printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"secret-read-check가 명령을 확인하지 못해 확인을 요청함(파이썬 없음 등). 비밀 파일을 읽는 명령인지 확인하세요."}}'
  exit 0
}
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
[[ -n "${PY}" ]] || ask
[[ "${0}" == */* ]] && here="${0%/*}" || here=.
if [[ -n "${LC_ALL:-}" && "${OSTYPE:-}" == linux* ]]; then export LC_ALL=C.UTF-8; fi
out="$(printf '%s' "${input}" | PYTHONIOENCODING=utf-8 "${PY}" "${here}/secret_read_check.py")" || ask
printf '%s' "${out}"
exit 0
