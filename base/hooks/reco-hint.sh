#!/usr/bin/env bash
# UserPromptSubmit 훅(Issue #356, self-audit 후보). 사용자가 다음 작업 추천을 요청한 말이면
# 전역 §5·§2의 "추천 전에 대상 이슈의 최신 댓글을 읽는다" 지침을 additionalContext로 붙인다. 막지 않고 알림만 하며, 오류는 조용히 지나간다.
set -u
IFS= read -r -d '' input || true
case "${input}" in
  *추천*) ;;
  *) exit 0 ;;
esac
# 실행되는 파이썬을 고른다(Windows 스토어 별칭은 이름만 있음). 없으면 알림만 건너뛴다
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
[[ -n "${PY}" ]] || exit 0
[[ "${0}" == */* ]] && here="${0%/*}" || here=.
printf '%s' "${input}" | PYTHONIOENCODING=utf-8 "${PY}" "${here}/reco_hint.py"
exit 0
