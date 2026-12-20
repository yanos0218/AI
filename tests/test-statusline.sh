#!/usr/bin/env bash
# 상태줄 초안의 한도 사용률 표시 시험(Issue #336). jq·python·node 세 갈래를 PATH를 좁혀 각각 확인한다.
#   bash tests/test-statusline.sh
set -u
cd "$(dirname "${0}")/.." || exit 1
root="$(pwd)"
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
pass=0; fail=0
base='"model":{"display_name":"M"},"workspace":{"current_dir":"."},"context_window":{"used_percentage":5},"cost":{"total_cost_usd":0.01}'
# 쓰려는 해석기 하나만 보이는 PATH(다른 명령은 실제 경로를 부르는 얇은 스크립트)
only() {
  local d="${T}/$1" c p
  mkdir -p "${d}"
  for c in cat git basename "$@"; do
    p="$(command -v "${c}" 2>/dev/null)" || return 1
    printf '#!%s\nexec "%s" "$@"\n' "${BASH}" "${p}" > "${d}/${c}"; chmod +x "${d}/${c}"
  done
  printf '%s' "${d}"
}
run() { printf '{%s}' "${base}$1" | PATH="${dir}" "${BASH}" "${root}/drafts/hooks/statusline.sh" 2>&1 | sed $'s/\e\\[[0-9;]*m//g'; }
check() { # 이름, 입력 뒤붙임, 기대 끝부분
  local out; out="$(run "$2")"
  if [[ "${out}" == *"$3" ]]; then pass=$((pass + 1)); else echo "  FAIL [${kind}] $1: ${out}"; fail=$((fail + 1)); fi
}
for kind in jq python3 node; do
  dir="$(only "${kind}")" || { echo "  건너뜀  ${kind} 없음"; continue; }
  echo "== ${kind}"
  check '한도 없음은 지금과 같음'   ''  '$0.01'
  check '둘 다 있음'                ',"rate_limits":{"five_hour":{"used_percentage":23.5},"seven_day":{"used_percentage":41}}'  '$0.01 | 5h 23% · 7d 41%'
  check '5시간만'                   ',"rate_limits":{"five_hour":{"used_percentage":0}}'  '$0.01 | 5h 0%'
  check '7일만(빈 칸이 밀리지 않음)' ',"rate_limits":{"seven_day":{"used_percentage":70}}'  '$0.01 | 7d 70%'
  check '85 이상이면 확인 표시'      ',"rate_limits":{"five_hour":{"used_percentage":85},"seven_day":{"used_percentage":10}}'  '5h 85% · 7d 10% (/usage 확인)'
done
# Windows처럼 줄 끝에 CR이 붙는 해석기 흉내
kind=crlf; dir="$(only cat)"; rm -f "${dir}/jq"
printf '#!%s\ncat >/dev/null\nprintf "M\\t.\\t5\\t0.01\\t23\\t41\\r\\n"\n' "${BASH}" > "${dir}/jq"; chmod +x "${dir}/jq"
check 'CRLF여도 7일 값이 남음' '' '5h 23% · 7d 41%'
echo "결과: 통과 ${pass} / 실패 ${fail}"
[[ "${fail}" -eq 0 && "${pass}" -gt 0 ]]
