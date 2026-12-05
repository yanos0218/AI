#!/usr/bin/env bash
# 웹용 합본(dist/claude-md-web.md) 시험(Issue #243). 웹에는 ~/.claude/claude-md-details/ 가 없어서
# 본문이 그 경로를 읽으라고 하면 분리 파일의 규칙이 빠진다. pack.sh가 부록으로 합치는지 확인한다.
#   bash tests/test-pack-web.sh
# 저장소 사본을 임시 폴더에 만들어 거기서 pack.sh를 돌린다(실제 dist/는 건드리지 않는다).
set -u
cd "$(dirname "${0}")/.." || exit 1
repo="$(pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp}"' EXIT
pass=0; fail=0
HOME_TILDE='~'   # 따옴표 안의 물결표를 그대로 찾기 위해 변수로 둠(shellcheck SC2088)
ok() { pass=$((pass + 1)); }
ng() { fail=$((fail + 1)); echo "실패: ${1}"; }

mkcopy() {   # $1 = 대상 폴더
  mkdir -p "${1}/tools"
  cp -R "${repo}/base" "${1}/base"
  cp "${repo}/tools/pack.sh" "${1}/tools/pack.sh"
}

# 1) 정상 사본: 합본이 만들어지고 내용이 맞는다
mkcopy "${tmp}/a"
out="$(bash "${tmp}/a/tools/pack.sh" 2>&1)"; rc=$?
web="${tmp}/a/dist/claude-md-web.md"
[[ "${rc}" == 0 && -f "${web}" ]] && ok || { ng "합본 생성 실패(종료 ${rc})"; echo "${out}"; }
if [[ -f "${web}" ]]; then
  main_n="$(wc -l < "${repo}/base/claude-md/CLAUDE.md" | tr -d ' ')"
  app_ln="$(grep -nF '## 부록 (웹용' "${web}" | head -1 | cut -d: -f1)"
  pre_ln="$(grep -nF '## 조사 요청이면 먼저' "${web}" | head -1 | cut -d: -f1)"
  sec1_ln="$(grep -nF '## 1. 언어' "${web}" | head -1 | cut -d: -f1)"
  [[ -n "${app_ln}" && -n "${pre_ln}" && -n "${sec1_ln}" ]] && ok || ng "부록·요약·1절 제목을 못 찾음"
  # 안내 치환은 부록보다 앞(본문)에서만 일어난다
  head -n "${app_ln:-1}" "${web}" | grep -qF '이 문서 끝의 부록 `subagents.md`를 읽고' && ok || ng "subagents 안내가 부록으로 안 바뀜"
  head -n "${app_ln:-1}" "${web}" | grep -qF '이 문서 끝의 부록 `research.md`를 읽고' && ok || ng "research 안내가 부록으로 안 바뀜"
  grep -qF "${HOME_TILDE}/.claude/claude-md-details" "${web}" && ng "웹에 없는 경로 안내가 남음" || ok
  grep -qF '소규모' "${web}" && ok || ng "research.md 규칙(소규모 표시)이 부록에 없음"
  grep -qF '겹치지 않는 파일 집합' "${web}" && ok || ng "subagents.md 규칙이 부록에 없음"
  # 조사 규칙 요약(Issue #310): 첫 제목 바로 뒤, 1절보다 앞에 있고 핵심 낱말이 research.md와 맞는다
  [[ "${pre_ln}" -lt "${sec1_ln}" && "${pre_ln}" -le 5 ]] && ok || ng "조사 규칙 요약이 맨 앞에 없음(${pre_ln}행)"
  summary="$(sed -n "${pre_ln},$((sec1_ln - 1))p" "${web}")"
  for w in 소규모 미확인 찾아본; do
    grep -qF "${w}" "${repo}/base/claude-md-details/research.md" || ng "research.md에 '${w}'가 없어 요약과 비교 불가"
    [[ "${summary}" == *"${w}"* ]] && ok || ng "조사 규칙 요약에 '${w}'가 없음"
  done
  # 줄 수: 본문 + 요약(1절 제목 앞까지 늘어난 줄) + 부록 머리(6줄) + 분리 파일마다 (빈 줄 + ### 줄 + 빈 줄 + 제목 뺀 본문)
  orig_sec1="$(grep -nF '## 1. 언어' "${repo}/base/claude-md/CLAUDE.md" | head -1 | cut -d: -f1)"
  want="${main_n}"; want=$((want + 6 + sec1_ln - orig_sec1))
  for f in "${repo}"/base/claude-md-details/*.md; do want=$((want + 3 + $(wc -l < "${f}" | tr -d ' ') - 1)); done
  got="$(wc -l < "${web}" | tr -d ' ')"
  [[ "${got}" == "${want}" ]] && ok || ng "합본 줄 수 ${got}, 기대 ${want}"
  # 원본은 그대로
  cmp -s "${repo}/base/claude-md/CLAUDE.md" "${tmp}/a/base/claude-md/CLAUDE.md" && ok || ng "원본 CLAUDE.md가 바뀜"
fi

# 2) 치환 대상이 사라진 사본: 조용히 넘어가지 않고 실패한다
mkcopy "${tmp}/b"
grep -v 'subagents.md' "${tmp}/b/base/claude-md/CLAUDE.md" > "${tmp}/b/x.md" && mv "${tmp}/b/x.md" "${tmp}/b/base/claude-md/CLAUDE.md"
out="$(bash "${tmp}/b/tools/pack.sh" 2>&1)"; rc=$?
[[ "${rc}" != 0 && "${out}" == *"치환 대상이 0곳"* ]] && ok || ng "치환 대상 0곳인데 실패하지 않음(종료 ${rc})"

# 3) 치환 대상이 둘인 사본: 실패한다
mkcopy "${tmp}/c"
printf -- '- 중복 `~/.claude/claude-md-details/research.md`를 읽고 따른다\n' >> "${tmp}/c/base/claude-md/CLAUDE.md"
out="$(bash "${tmp}/c/tools/pack.sh" 2>&1)"; rc=$?
[[ "${rc}" != 0 && "${out}" == *"치환 대상이 2곳"* ]] && ok || ng "치환 대상 2곳인데 실패하지 않음(종료 ${rc})"

# 4) 같은 줄에 안내가 두 번 든 사본: 줄 수가 아니라 출현 횟수로 세므로 실패한다(PR #309 리뷰)
mkcopy "${tmp}/d"
printf -- '- 한 줄 중복 `%s/.claude/claude-md-details/research.md`를 읽고 `%s/.claude/claude-md-details/research.md`를 읽고\n' "${HOME_TILDE}" "${HOME_TILDE}" >> "${tmp}/d/base/claude-md/CLAUDE.md"
out="$(bash "${tmp}/d/tools/pack.sh" 2>&1)"; rc=$?
[[ "${rc}" != 0 && "${out}" == *"치환 대상이 3곳"* ]] && ok || ng "같은 줄에 두 번 든 사본이 실패하지 않음(종료 ${rc})"

# 5) 첫 줄이 제목이 아닌 사본: 요약을 끼울 자리가 없으니 실패한다
mkcopy "${tmp}/e"
{ printf '머리말\n'; cat "${tmp}/e/base/claude-md/CLAUDE.md"; } > "${tmp}/e/x.md" && mv "${tmp}/e/x.md" "${tmp}/e/base/claude-md/CLAUDE.md"
out="$(bash "${tmp}/e/tools/pack.sh" 2>&1)"; rc=$?
[[ "${rc}" != 0 && "${out}" == *"끼울 자리"* ]] && ok || ng "첫 줄이 제목이 아닌데 실패하지 않음(종료 ${rc})"

echo "통과 ${pass}, 실패 ${fail}"
[[ "${fail}" == 0 ]]
