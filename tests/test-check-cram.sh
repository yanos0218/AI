#!/usr/bin/env bash
# tools/check-cram.sh 파일 모드 시험(Issue #350). 저장소 밖 폴더에서 상대 경로로 넘겨도 실제로 검사하고,
# 못 읽는 파일은 통과로 세지 않는지 확인한다.
#   bash tests/test-check-cram.sh
set -u
cd "$(dirname "${0}")/.." || exit 1
root="$(pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp}"' EXIT
pass=0; fail=0
ok() { pass=$((pass + 1)); }
ng() { fail=$((fail + 1)); echo "실패: ${1}"; }

# 실행되는 파이썬이 없으면 판정기가 돌 수 없다
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
if [[ -z "${PY}" ]]; then echo "미검증: 실행되는 python이 없음"; exit 0; fi

# 크램 위반 1줄짜리와 깨끗한 파일. 폴더 이름에 한글·공백을 넣어 경로 처리도 함께 본다
work="${tmp}/작업 폴더"; mkdir -p "${work}"
# shellcheck disable=SC2016
printf '# 시험\n\n- `foo.sh` — 짧은 설명을 이어서 쓴 크램 문장이다\n' > "${work}/bad.md"
# shellcheck disable=SC2016
printf '# 시험\n\n- `foo.sh`\n  - 짧은 설명\n' > "${work}/good.md"

# run <폴더> <인자...>: 그 폴더에서 check-cram.sh를 돌려 종료 코드를 rc에, 출력을 out에 담는다
run() { local d="$1"; shift; out="$(cd "${d}" && bash "${root}/tools/check-cram.sh" "$@" 2>&1)"; rc=$?; }
expect() { # <이름> <기대 rc>
  if [[ "${rc}" -eq "$2" ]]; then ok; else ng "$1: 종료 코드 ${rc}(기대 $2) ${out}"; fi
}

run "${work}" bad.md;                      expect "상대 경로 위반 검출" 1
run "${work}" good.md;                     expect "상대 경로 깨끗한 파일 통과" 0
run "${tmp}" "작업 폴더/bad.md";           expect "하위 폴더 상대 경로 위반 검출" 1
run "${tmp}" "${work}/bad.md";             expect "절대 경로 위반 검출" 1
run "${work}" nothing.md;                  expect "없는 파일은 통과로 세지 않음" 2
run "${work}" good.md nothing.md;          expect "여러 파일 중 하나가 없어도 실패" 2
if [[ "${out}" == *"nothing.md"* ]]; then ok; else ng "읽지 못한 파일 이름이 출력에 없음: ${out}"; fi

# 보고하는 경로는 넘긴 그대로 유지한다
run "${work}" bad.md
if [[ "${out}" == *"bad.md"* && "${out}" != *"${root}"* ]]; then ok; else ng "보고 경로가 넘긴 경로와 다름: ${out}"; fi

echo "통과 ${pass} / 실패 ${fail}"
[[ "${fail}" -eq 0 ]]
