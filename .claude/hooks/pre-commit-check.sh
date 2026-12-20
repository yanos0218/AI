#!/usr/bin/env bash
# PreToolUse(Bash/PowerShell) 훅 — 이 저장소 전용.
# `git commit`을 실행하려 할 때 문서 상한·markdownlint·shellcheck를 먼저 돌리고,
# 실패하면 커밋 자체를 막는다(permissionDecision: deny). 지금까지는 "커밋 전에
# 검사를 돌린다"가 제 습관이었을 뿐 강제 장치가 없었다 — "강제할 건 CLAUDE.md
# 문장이 아니라 훅으로"라는 이 저장소 원칙을 검증에도 적용한 것(2026-09-13).
#
# base/·docs 규칙 문서를 건드리는 커밋에 이슈 번호가 없으면 확인을 띄운다
# (permissionDecision: ask). "착수 시점에 먼저 Issue부터 연다"는 CLAUDE.md
# 문장만으로는 두 번(Issue #64, #66) 안 지켜져서 훅으로 옮김(2026-09-13).
# 릴리즈 컷(`chore(release): vX.Y.Z`)은 예외 — 매번 이슈를 만들 가치가 없다고
# 판단해 제외함(2026-09-13, Issue #77 삭제로 정리).
#
# 명령을 스크립트 파일로 감싸면(bash x.sh) 문자열 매칭이 뚫리는 우회가 실제
# 사고로 확인돼, 그런 형태면 스크립트 내용까지 같이 검사한다(Issue #73).
#
# 목록 줄바꿈 규칙(라벨: 흐르는 문장 / 라벨 — 흐르는 문장 크램)도 수동 재검색만으로는
# 매번 뭔가 놓쳐서(2026-09-15, 4라운드 동안 계속 새 미비 발견) tools/check-cram.sh로
# 커밋 단계에서 기계적으로 잡는다. 정규식 휴리스틱이라 오탐 시 --add-exception으로
# 예외 등록(Issue #99).
# 판정 본체는 pre_commit_check.py(Issue #334). 셸은 대상이 아닌 명령을 걸러 내고 중복 실행만 막는다.
# 커밋을 막는 훅이라 본체를 못 돌리면 확인 창을 띄운다.
set -u
# 모든 Bash 호출마다 돌므로 commit 글자가 없으면 하위 프로세스 없이 바로 끝낸다(대상 아닌 명령에 6.5초, Issue #143)
IFS= read -r -d '' input || true
case "${input}" in
  *commit*|*.sh*) ;;   # 스크립트로 감싼 커밋(bash x.sh)은 뒤에서 스크립트 내용까지 본다
  *) exit 0 ;;
esac
# if 조건 두 개(git·bash)가 같은 명령에 함께 걸리면(heredoc 등 조건을 판정 못 하는 명령) 이 훅이 동시에 두 번 뜬다.
# 같은 도구 호출(tool_use_id)은 먼저 뜬 하나만 검사하고 나머지는 바로 끝낸다(Issue #148)
if [[ "${input}" =~ \"tool_use_id\"[[:space:]]*:[[:space:]]*\"([^\"]+)\" ]]; then
  once="${TMPDIR:-/tmp}/pre-commit-check.${BASH_REMATCH[1]}"
  mkdir "${once}" 2>/dev/null || exit 0
  trap 'rmdir "${once}" 2>/dev/null' EXIT
fi
ask() {
  printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"pre-commit-check가 커밋 전 검사를 돌리지 못했습니다(파이썬 없음 등). 검사 없이 진행할까요?"}}'
  exit 0
}
# python3·python 중 실제로 실행되는 것을 고른다(Windows 스토어 별칭 python3는 이름만 있고 실행하면 실패, Issue #255)
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
[[ -n "${PY}" ]] || ask
[[ "${0}" == */* ]] && here="${0%/*}" || here=.
if [[ -n "${LC_ALL:-}" && "${OSTYPE:-}" == linux* ]]; then export LC_ALL=C.UTF-8; fi
# 파이썬이 부를 bash를 알려 준다(Windows는 System32의 WSL bash가 먼저 잡힘)
if hash cygpath 2>/dev/null; then PRE_COMMIT_BASH="$(cygpath -w "${BASH}")"; else PRE_COMMIT_BASH="${BASH}"; fi
export PRE_COMMIT_BASH
out="$(printf '%s' "${input}" | PYTHONIOENCODING=utf-8 PYTHONDONTWRITEBYTECODE=1 "${PY}" "${here}/pre_commit_check.py")" || ask
printf '%s' "${out}"
exit 0
