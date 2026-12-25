#!/usr/bin/env bash
# comment-heading 셸 입구(초안). 이슈 댓글을 올리는 명령일 때만 파이썬 본체(comment_heading.py)를 부른다.
# 형식 검사라 판정에 실패하면 막지 않는다(fail-open).
#
# 사용법(설정 등록 예, 아직 등록하지 않음):
#   PreToolUse(Bash|PowerShell)  bash drafts/hooks/comment-heading.sh
set -u
IFS= read -r -d '' input || true
case "${input}" in
  *gh*comment*) ;;
  *) exit 0 ;;
esac
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
[[ -n "${PY}" ]] || exit 0
[[ "${0}" == */* ]] && here="${0%/*}" || here=.
if [[ -n "${LC_ALL:-}" && "${OSTYPE:-}" == linux* ]]; then export LC_ALL=C.UTF-8; fi
out="$(printf '%s' "${input}" | PYTHONIOENCODING=utf-8 "${PY}" "${here}/comment_heading.py")" || exit 0
printf '%s' "${out}"
exit 0
