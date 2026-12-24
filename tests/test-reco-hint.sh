#!/usr/bin/env bash
# reco-hint 훅 초안 시험(Issue #356). 사용법: bash tests/test-reco-hint.sh
set -u
here="$(cd "$(dirname "${0}")/.." && pwd)"
hook="${here}/drafts/hooks/reco-hint.sh"
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
export CLAUDE_CONFIG_DIR="${T}/cfg"; mkdir -p "${CLAUDE_CONFIG_DIR}" # 깨진 JSON 사례가 실제 hook-errors.log를 오염시키지 않게 격리(Issue #225)
pass=0; fail=0
check() { # 이름 입력 기대(hit|none)
  local out; out="$(printf '%s' "${2}" | bash "${hook}")"
  local got=none; case "${out}" in *additionalContext*) got=hit;; esac
  if [ "${got}" = "${3}" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "실패: ${1} (기대 ${3}, 결과 ${got})"; fi
}
check 다음진행추천 '{"prompt":"다음 진행 내용 추천해줘"}' hit
check 추천해주세요 '{"prompt":"다음 작업 추천해주세요"}' hit
check 띄어쓰기 '{"prompt":"뭐부터 할지 추천 해 줘"}' hit
check 추천해봐 '{"prompt":"이슈 중에 하나 추천해봐"}' hit
check 추천대로 '{"prompt":"추천대로 진행해줘"}' none
check 추천안 '{"prompt":"추천안으로 진행해줘"}' none
check 추천내용 '{"prompt":"추천 내용으로 진행해줘"}' none
check 무관 '{"prompt":"커밋해줘"}' none
check 깨진JSON '{"prompt":"추천해줘' none
check 빈입력 '' none
echo "통과 ${pass}건, 실패 ${fail}건"
[ "${fail}" -eq 0 ]
