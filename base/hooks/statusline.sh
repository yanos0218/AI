#!/usr/bin/env bash
# Claude Code 상태줄: [모델] 디렉터리 (브랜치) | ▓▓▓░░ 37% | $0.12 | 5h 23% · 7d 41%
# 한도 사용률은 입력에 있을 때만 붙인다(구독 계정). 70% 노랑, 85% 빨강, 85% 이상이면 /usage 확인 표시(Issue #336).
# 탭으로 나눠 읽으면 빈 칸이 합쳐지므로 없는 값은 -1로 채운다.
# stdin으로 세션 JSON을 받는다. jq → python → node 순으로 있는 것을 쓴다(Windows Git Bash엔 jq가 없는 경우가 많음).
# 필드는 탭으로 구분한다 — 모델명("Fable 5.1")과 경로에 공백이 들어갈 수 있어서.
input="$(cat)"

# 이름만 보고 고르지 않는다. Windows 스토어 별칭(WindowsApps)은 있어도 실행하면 실패해 그 경로만 돌려 본다(Issue #303)
py=""
for c in python python3; do
  hash "${c}" 2>/dev/null || continue
  [[ "$(command -v "${c}")" == */WindowsApps/* ]] && ! "${c}" -c '' >/dev/null 2>&1 && continue
  py="${c}"; break
done

if command -v jq >/dev/null 2>&1; then
  fields="$(printf '%s' "${input}" | jq -r '[.model.display_name // "?", .workspace.current_dir // "", (.context_window.used_percentage // 0 | floor), (.cost.total_cost_usd // 0), (.rate_limits.five_hour.used_percentage // -1 | floor), (.rate_limits.seven_day.used_percentage // -1 | floor)] | @tsv')"
elif [[ -n "${py}" ]]; then
  fields="$(printf '%s' "${input}" | "${py}" -c '
import json,sys
d=json.load(sys.stdin)
cw=d.get("context_window") or {}
rl=d.get("rate_limits") or {}
def lim(k):
    v=(rl.get(k) or {}).get("used_percentage")
    return -1 if v is None else int(v)
print(d.get("model",{}).get("display_name") or "?", d.get("workspace",{}).get("current_dir") or "", int(cw.get("used_percentage") or 0), (d.get("cost") or {}).get("total_cost_usd") or 0, lim("five_hour"), lim("seven_day"), sep="\t")')"
elif command -v node >/dev/null 2>&1; then
  fields="$(printf '%s' "${input}" | node -e '
let s="";process.stdin.on("data",c=>s+=c).on("end",()=>{const d=JSON.parse(s);
console.log([d.model?.display_name??"?", d.workspace?.current_dir??"", Math.floor(d.context_window?.used_percentage??0), d.cost?.total_cost_usd??0, Math.floor(d.rate_limits?.five_hour?.used_percentage??-1), Math.floor(d.rate_limits?.seven_day?.used_percentage??-1)].join("\t"))})')"
else
  echo "[Claude]"; exit 0
fi

fields="${fields%$'\r'}"    # Windows의 jq·python은 줄 끝이 CRLF라 마지막 칸에 CR이 남는다
IFS=$'\t' read -r model dir pct cost h5 d7 <<<"${fields}"
pct=${pct%%.*}; pct=${pct:-0}

branch="$(git -C "${dir}" branch --show-current 2>/dev/null)"
filled=$(( pct / 10 )); bar=""
for ((i=0;i<10;i++)); do if (( i < filled )); then bar+="▓"; else bar+="░"; fi; done

# 70% 넘으면 노란색, 85% 넘으면 빨간색 — 컴팩션 전에 /clear 또는 /compact 판단용
if (( pct >= 85 )); then color=$'\e[31m'; elif (( pct >= 70 )); then color=$'\e[33m'; else color=$'\e[32m'; fi
reset=$'\e[0m'

# 한도 한 칸. 값이 없으면(-1) 아무것도 더하지 않는다
limits=""; high=0
limit() {
  local v="${2%%.*}" c
  [[ "${v}" =~ ^[0-9]+$ ]] || return 0
  if (( v >= 85 )); then c=$'\e[31m'; high=1; elif (( v >= 70 )); then c=$'\e[33m'; else c=$'\e[32m'; fi
  limits+="${limits:+ · }$1 ${c}${v}%${reset}"
}
limit 5h "${h5:-}"
limit 7d "${d7:-}"
(( high )) && limits+=" (/usage 확인)"

printf '[%s] %s%s | %s%s %s%%%s | $%.2f%s\n' "${model}" "$(basename "${dir}")" "${branch:+ (${branch})}" "${color}" "${bar}" "${pct}" "${reset}" "${cost}" "${limits:+ | ${limits}}"
