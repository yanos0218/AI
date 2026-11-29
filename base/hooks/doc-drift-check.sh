#!/usr/bin/env bash
# PreToolUse(Bash) 훅(Issue #219). `git commit`을 실행하려 할 때 이번 커밋 때문에 문서가 낡았는지만 알린다(경고만, 막지 않음).
# 삭제·이름변경된 경로가 다른 .md에 남았는지, 스테이징한 .md의 상대 링크 대상이 있는지, CHANGELOG 릴리즈 섹션에 "다음 컷"이 남았는지 본다.
# 모든 Bash 호출마다 돌므로 commit 글자가 없으면 하위 프로세스 없이 바로 끝낸다(Issue #143).
set -u
IFS= read -r -d '' input || true
case "${input}" in
  *commit*) ;;
  *) exit 0 ;;
esac
# if 조건이 겹쳐 같은 호출에 훅이 두 번 뜨면 먼저 뜬 하나만 검사한다(Issue #148)
if [[ "${input}" =~ \"tool_use_id\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]]; then
  once="${TMPDIR:-/tmp}/doc-drift-check.${BASH_REMATCH[1]}"
  mkdir "${once}" 2>/dev/null || exit 0
  trap 'rmdir "${once}" 2>/dev/null' EXIT
fi
# 이름만 보고 고르지 않는다. Windows 스토어 별칭(WindowsApps)은 있어도 실행하면 실패해 그 경로만 돌려 본다(Issue #303)
PY=""
for c in python python3; do
  hash "${c}" 2>/dev/null || continue
  [[ "$(command -v "${c}")" == */WindowsApps/* ]] && ! "${c}" -c '' >/dev/null 2>&1 && continue
  PY="${c}"; break
done
[[ -n "${PY}" ]] || PY=python3
[[ "${0}" == */* ]] && here="${0%/*}" || here=.
# Linux에서 LC_ALL이 C·POSIX·없는 로캘이면 파이썬 3.6이 경로를 ASCII로만 다뤄 한글 경로에서 경고가 빠진다(Issue #306)
if [[ -n "${LC_ALL:-}" && "${OSTYPE:-}" == linux* ]]; then export LC_ALL=C.UTF-8; fi
printf '%s' "${input}" | PYTHONIOENCODING=utf-8 "${PY}" "${here}/doc_drift.py"
exit 0
