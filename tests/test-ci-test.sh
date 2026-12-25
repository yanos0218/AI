#!/usr/bin/env bash
# tools/ci-test.sh 시험(Issue #365).
#   bash tests/test-ci-test.sh
set -u
cd "$(dirname "${0}")/.." || exit 1
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp}"' EXIT
pass=0; fail=0
ok() { echo "  ok    $1"; pass=$((pass + 1)); }
ng() { echo "  FAIL  $1: ${out}"; fail=$((fail + 1)); }

printf 'echo "인자=$1"\n' > "${tmp}/good.sh"
printf 'exit 3\n' > "${tmp}/bad.sh"
printf 'sleep 3\n' > "${tmp}/slow.sh"

out="$(bash tools/ci-test.sh "${tmp}/good.sh" abc 2>&1)"; rc=$?
if [[ ${rc} -eq 0 && "${out}" == *'인자=abc'* && "${out}" == *'걸린 시간'*'종료 코드 0'* ]]; then ok '통과한 시험: 출력·인자·시간'; else ng '통과한 시험'; fi
if [[ "${out}" != *'프로세스 목록'* ]]; then ok '빠른 시험에는 목록 없음'; else ng '빠른 시험에 목록'; fi

out="$(bash tools/ci-test.sh "${tmp}/bad.sh" 2>&1)"; rc=$?
if [[ ${rc} -eq 3 && "${out}" == *'종료 코드 3'* ]]; then ok '실패 종료 코드 전달'; else ng "종료 코드 ${rc}"; fi

out="$(CI_TEST_BEAT=1 bash tools/ci-test.sh "${tmp}/slow.sh" 2>&1)"; rc=$?
if [[ ${rc} -eq 0 && "${out}" == *'실행 중 1초, 프로세스 목록'* && "${out}" == *PID* ]]; then ok '오래 걸리면 프로세스 목록'; else ng '프로세스 목록'; fi

out="$(bash tools/ci-test.sh 2>&1)"; rc=$?
if [[ ${rc} -eq 2 ]]; then ok '인자 없으면 2'; else ng "인자 없음 ${rc}"; fi

echo "결과: pass=${pass} fail=${fail}"
[[ "${fail}" -eq 0 ]]
