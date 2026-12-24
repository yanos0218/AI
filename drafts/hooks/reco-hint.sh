#!/usr/bin/env bash
# UserPromptSubmit 훅 초안(Issue #356, self-audit 후보). 사용자가 다음 작업 추천을 요청한 말이면
# 전역 §5·§2의 "추천 전에 대상 이슈의 최신 댓글을 읽는다" 지침을 additionalContext로 붙인다. 막지 않고 알림만 하며, 오류는 조용히 지나간다.
set -u
IFS= read -r -d '' input || true
case "${input}" in
  *추천*) ;;
  *) exit 0 ;;
esac
if hash python 2>/dev/null; then PY=python; else PY=python3; fi
[[ "${0}" == */* ]] && here="${0%/*}" || here=.
printf '%s' "${input}" | PYTHONIOENCODING=utf-8 "${PY}" "${here}/reco_hint.py"
exit 0
