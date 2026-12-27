#!/usr/bin/env bash
# .claude/hooks/comment-heading.sh 시험. 댓글 본문의 소제목을 목록 항목으로 쓰면 거절한다.
# shellcheck disable=SC2016,SC2034  # 작은따옴표 문장은 chk가 eval함
set -u
cd "$(dirname "$0")/.." || exit 1
HOOK="${PWD}/.claude/hooks/comment-heading.sh"
T="$(mktemp -d)"
trap 'rm -rf "${T}"' EXIT
fail=0 n=0
chk() {
  n=$((n + 1))
  if eval "$2"; then echo "  ok    $1"; else echo "  FAIL  $1"; fail=1; fi
}
# $1 = 본문 파일 이름. T에서 gh issue comment를 실행하는 입력을 만든다
run() {
  printf '{"cwd":".","tool_name":"Bash","tool_input":{"command":"gh issue comment 1 --body-file %s"}}' "$1" |
    (cd "${T}" && bash "${HOOK}")
}

printf '## 제목\n\n- 환경\n  - Windows\n- 결과\n  - 통과\n' >"${T}/bad.md"
printf '## 제목\n\n### 환경\n\n- Windows\n\n### 결과\n\n- 통과\n' >"${T}/good.md"
printf '## 제목\n\n- 한계\n  - 하나뿐인 소제목\n- push 함\n' >"${T}/one.md"
printf '## 제목\n\n- #136 토큰 대시보드\n  - 설명\n- install.sh\n  - 설명\n' >"${T}/subject.md"
printf '## 제목\n\n```\n- 환경\n  - a\n- 결과\n  - b\n```\n' >"${T}/fence.md"
printf '## 제목\n\n- 환경\n- 결과\n' >"${T}/flat.md"

out="$(run bad.md)"
chk "소제목 항목 둘이면 거절" '[[ "${out}" = *"\"deny\""*"comment-heading"* ]]'
for f in good one subject fence flat; do
  out="$(run "${f}.md")"
  chk "${f}: 통과" '[[ -z "${out}" ]]'
done
out="$(run missing.md)"
chk "본문 파일이 없으면 통과" '[[ -z "${out}" ]]'
out="$(printf '{"tool_input":{"command":"git commit -m \\"gh issue comment\\""}}' | bash "${HOOK}")"
chk "댓글 명령이 아니면 통과" '[[ -z "${out}" ]]'

echo
echo "시험 ${n}건"
[[ "${fail}" = 0 ]] && echo "결과: 통과" || echo "결과: 실패 항목 있음"
exit "${fail}"
