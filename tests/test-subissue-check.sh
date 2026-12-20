#!/usr/bin/env bash
# .claude/hooks/subissue-check.sh 시험(Issue #332). GitHub에 접속하지 않는다.
#   bash tests/test-subissue-check.sh
set -u
cd "$(dirname "${0}")/.." || exit 1
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
winpath() { if hash cygpath 2>/dev/null; then cygpath -m "$1"; else printf '%s' "$1"; fi; }
W="$(winpath "${T}")"
pass=0; fail=0

run() { # $1: 명령
  PYTHONIOENCODING=utf-8 "${PY}" -c 'import json,sys; print(json.dumps({"tool_input":{"command":sys.argv[1]},"cwd":sys.argv[2]}))' "$1" "${W}" |
    bash .claude/hooks/subissue-check.sh
}
check() { # $1: 이름, $2: 기대(deny|ask|pass), $3: 명령
  local out got=pass
  out="$(run "$3")"
  case "${out}" in
    *'"deny"'*) got=deny ;;
    *'"ask"'*) got=ask ;;
  esac
  if [[ "${got}" == "$2" ]]; then echo "  ok    $1"; pass=$((pass + 1))
  else echo "  FAIL  $1 (기대 $2, 실제 ${got}) ${out}"; fail=$((fail + 1)); fi
}
file() { printf '%b' "$2" > "${T}/$1"; }

file bare.md '## 남은 제안\n\n- 확인 창 표시 고치기\n'
file linked.md '## 남은 제안\n\n- 확인 창 표시 고치기 #329\n- 파이썬 전환\n  - https://github.com/o/r/issues/330\n'
file mixed.md '## 남은 작업\n\n- 첫째 #1\n- 둘째\n'
file none.md '## 후속\n\n없음\n\nRefs #1\n'
file unverified.md '## 남은 미검증\n\n- Windows 확인\n'
file plain.md '## 결과\n\n- 끝\n'
file table.md '## 남은 제안\n\n| 제안 | 상태 |\n| --- | --- |\n| 표시 수정 | #329 |\n| 파이썬 전환 | 검토 |\n'
file tableok.md '## 남은 제안\n\n| 제안 | 상태 |\n| --- | --- |\n| 표시 수정 | #329 |\n'
file fence.md '## 결과\n\n```text\n## 남은 작업\n- 예시\n```\n'
file prose.md '## 남은 일\n\n나중에 확인 필요\n'
file review.md '## 남은 제안 검토 (2026-12-19)\n\n- 보류를 추천함\n'
file done.md '## 2026-10-24 후속 작업 완료, 조사 마무리\n\n- 처리함\n'
file dated.md '## 후속 (2026-10-17)\n\n- push 뒤 확인함\n'
file paren.md '## 남은 제안 (2026-12-20)\n\n- 정리\n'
file joined.md '## 문서 정정과 남은 일\n\n- 정리\n'

check '번호 없는 항목' deny 'gh issue comment 1 --body-file bare.md'
check '항목마다 번호 있음(하위 줄 URL 포함)' pass 'gh issue comment 1 --body-file linked.md'
check '일부만 번호 있음' deny 'gh issue comment 1 -F mixed.md'
check '없음 한 줄' pass 'gh issue comment 1 --body-file=none.md'
check '남은 미검증 절은 대상 아님' pass 'gh issue comment 1 --body-file unverified.md'
check '대상 절 없음' pass 'gh issue comment 1 --body-file plain.md'
check '표에 번호 없는 줄' deny 'gh issue comment 1 --body-file table.md'
check '표의 모든 줄에 번호' pass 'gh issue comment 1 --body-file tableok.md'
check '코드 블록 안 제목' pass 'gh issue comment 1 --body-file fence.md'
check '목록이 아닌 글' deny 'gh issue comment 1 --body-file prose.md'
check '--body 직접' deny $'gh issue comment 1 --body \'## 남은 작업\n- 정리\''
check 'heredoc 본문' deny $'gh issue comment 1 --body-file - <<\'EOF\'\n## 남은 작업\n- 정리\nEOF'
check '-R 저장소 지정' deny 'gh -R o/r issue comment 1 --body-file bare.md'
check '없는 파일은 확인 창' ask 'gh issue comment 1 --body-file nofile.md'
check '$( ) 본문은 확인 창' ask 'gh issue comment 1 --body "$(cat bare.md)"'
check '따옴표 안 문구는 명령 아님' pass 'echo "gh issue comment 1 --body-file bare.md"'
check '다른 gh 명령' pass 'gh issue view 1 --comments'
check '검토 결과 절은 대상 아님' pass 'gh issue comment 1 --body-file review.md'
check '후속 작업 완료 보고는 대상 아님' pass 'gh issue comment 1 --body-file done.md'
check '날짜 붙은 후속 보고는 대상 아님' pass 'gh issue comment 1 --body-file dated.md'
check '제목 뒤 괄호는 대상' deny 'gh issue comment 1 --body-file paren.md'
check '남은 일로 끝나는 제목은 대상' deny 'gh issue comment 1 --body-file joined.md'

echo "결과: pass=${pass} fail=${fail}"
[[ "${fail}" -eq 0 ]]
