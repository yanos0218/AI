#!/usr/bin/env bash
# PostToolUse(Edit|Write|MultiEdit) 훅 — 전역(Issue #141, 2026-09-29 기본 반영). settings.example.json에서 .md 편집일 때만 뜨게 등록. .md에 새로 쓴 내용만 목록 줄바꿈·문장형 끝맺음(음슴체, Issue #188) 규칙으로 검사해
# 위반이면 exit 2로 사유를 Claude에게 돌려준다(파일은 이미 저장됨, Claude가 이어서 고침).
# 기존 문서의 옛 위반까지 보면 편집마다 같은 사유가 되풀이돼 토큰이 새므로 이번에 쓴 부분만 본다.
set -u
IFS= read -r -d '' input || true
case "${input}" in
  *'.md"'*|*'.MD"'*) ;;
  *) exit 0 ;;
esac
# 이름만 보고 고르지 않는다. Windows 스토어 별칭(WindowsApps)은 있어도 실행하면 실패해 그 경로만 돌려 본다(Issue #303)
PY=""
for c in python python3; do
  hash "${c}" 2>/dev/null || continue
  [[ "$(command -v "${c}")" == */WindowsApps/* ]] && ! "${c}" -c '' >/dev/null 2>&1 && continue
  PY="${c}"; break
done
# 실행되는 파이썬이 없으면 건너뛴 사실을 Claude와 사용자에게 알린다. 조용히 실패하면 검사가 빠진 줄 모른다(Issue #305)
if [[ -z "${PY}" ]]; then
  msg='[형식 검사] 실행되는 Python이 없어 검사를 건너뜀. Python 설치를 확인하고, 방금 설치했다면 터미널을 새로 열 것.'
  printf '{"systemMessage":"%s","hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s 사용자에게 알릴 것."}}\n' "${msg}" "${msg}"
  exit 0
fi
[[ "${0}" == */* ]] && here="${0%/*}" || here=.
# Linux에서 LC_ALL이 C·POSIX·없는 로캘이면 파이썬 3.6이 경로를 ASCII로만 다뤄 한글 경로에서 검사가 빠진다(Issue #306)
if [[ -n "${LC_ALL:-}" && "${OSTYPE:-}" == linux* ]]; then export LC_ALL=C.UTF-8; fi
printf '%s' "${input}" | PYTHONIOENCODING=utf-8 "${PY}" "${here}/format_check.py" post
