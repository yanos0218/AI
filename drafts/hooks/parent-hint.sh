#!/usr/bin/env bash
# PostToolUse(Bash) 훅 초안(Issue #355, self-audit 후보). `gh issue create`로 이슈를 만들었는데 --parent가 없고
# 본문에 다른 이슈 번호(#N) 참조가 있으면, 원본에서 파생된 작업이면 sub-issue로 연결하라는 안내를 additionalContext로 붙인다.
# 막지 않고 알림만 하며, 오류는 조용히 지나간다.
set -u
IFS= read -r -d '' input || true
case "${input}" in
  *issue*create*) ;;
  *) exit 0 ;;
esac
if hash python 2>/dev/null; then PY=python; else PY=python3; fi
[[ "${0}" == */* ]] && here="${0%/*}" || here=.
printf '%s' "${input}" | PYTHONIOENCODING=utf-8 "${PY}" "${here}/parent_hint.py"
exit 0
