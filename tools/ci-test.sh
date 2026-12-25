#!/usr/bin/env bash
# CI에서 시험 하나를 감싸 걸린 시간을 출력하고, 오래 걸리면 실행 중인 프로세스 목록을 남긴다(Issue #365).
#   bash tools/ci-test.sh <시험 스크립트> [인자...]
# 시험의 종료 코드를 그대로 돌려준다. 목록을 남기는 간격은 CI_TEST_BEAT(초, 기본 60).
# 멈춘 시험은 lint.yml의 단계 timeout-minutes가 끝내며, 그때까지 남은 목록으로 멈춘 명령을 찾는다(Issue #364).
set -u
[[ $# -ge 1 ]] || { echo "사용법: bash tools/ci-test.sh <시험 스크립트> [인자...]" >&2; exit 2; }
name="$1"
beat="${CI_TEST_BEAT:-60}"
start=${SECONDS}
# sleep을 1초씩 끊는다. 감시를 끝낼 때 긴 sleep이 남으면 출력 통로를 붙잡아 단계가 늦게 끝난다
(
  n=0
  while sleep 1; do
    n=$((n + 1))
    if (( n % beat == 0 )); then
      echo "[ci-test] ${name} 실행 중 ${n}초, 프로세스 목록"
      ps -ef
    fi
  done
) &
watcher=$!
bash "$@"
rc=$?
kill "${watcher}" 2>/dev/null
wait "${watcher}" 2>/dev/null
echo "[ci-test] ${name} 걸린 시간 $((SECONDS - start))초, 종료 코드 ${rc}"
exit "${rc}"
