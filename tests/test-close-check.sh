#!/usr/bin/env bash
# .claude/hooks/close-check.sh 시험. 가짜 gh(파이썬)를 써서 GitHub에 접속하지 않는다.
#   bash tests/test-close-check.sh
set -u
cd "$(dirname "${0}")/.." || exit 1
root="$(pwd)"
# python3·python 중 실제로 실행되는 것을 고른다(Windows 스토어 별칭 python3는 이름만 있고 실행하면 실패, Issue #255)
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
export CLAUDE_CONFIG_DIR="${T}/home"; mkdir -p "${CLAUDE_CONFIG_DIR}"
# Windows(Git Bash)에서 파이썬이 읽을 수 있는 경로로 바꾼다
winpath() { if hash cygpath 2>/dev/null; then cygpath -m "$1"; else printf '%s' "$1"; fi; }

# 이슈 번호별 상태와 마지막 댓글. 99번은 조회 실패
cat > "${T}/fake_gh.py" <<'PY'
import io, json, sys
n = sys.argv[3]
H = '## 결과\n\n- 끝\n\n## 남은 미검증\n\n'
bodies = {
    '1': H + '없음\n\nRefs #1\n',
    '2': '## 결과\n\n- 미검증 항목 있음\n',
    '3': H + '- Windows 확인\n  - 후속 #10\n- 화면 표시\n  - 한계. 화면을 볼 수 없음\n',
    '4': H + '- Windows 확인\n  - 후속 #11\n',
    '5': H + '- Windows 확인\n',
    '6': H + '- 표본 한계 확인 안 함\n',
    '7': H + '- 자기 참조\n  - 후속 #7\n',
    '8': H,
    '9': H + '- 한계: 통제 밖임\n\n## 다음\n\n- 기타\n',
    '15': H + '- Windows 확인\n  - 한계. 이 기기에서 못 함\n',
    '16': H + '- Windows 확인\n  - 한계. 휴\n',
    '17': H + '- Windows 확인\n  - 후속 #10\n',
}
if n == '99':
    sys.exit(1)
state = 'CLOSED' if n in ('11', '12') else 'OPEN'
c = []
if n in bodies:
    c.append({'author': {'login': 'user'}, 'body': bodies[n]})
    c.append({'author': {'login': 'github-actions'}, 'body': '<!-- comment-format-check -->\n통과'})
if n == '13':
    c = [{'author': {'login': 'user'}, 'body': H + '없음\n'}, {'author': {'login': 'user'}, 'body': '추가 발견'}]
sys.stdout.buffer.write(json.dumps({'state': state, 'comments': c}).encode('utf-8'))
PY
export CLOSE_CHECK_GH="${T}/fake_gh.py"

pass=0; fail=0
expect() { # 기대(allow|deny|ask) 명령 설명 [도구]
  local out got
  # 명령은 표준 입력으로 넘김. 인자로 넘기면 Windows Git Bash가 /로 시작하는 글자를 Windows 경로로 바꿈
  out="$(printf '%s' "$2" | "${PY}" -c 'import json,sys;sys.stdout.write(json.dumps({"tool_name":sys.argv[1],"cwd":sys.argv[2],"tool_input":{"command":sys.stdin.buffer.read().decode("utf-8")}}))' "${4:-Bash}" "${root}" \
    | CLAUDE_PROJECT_DIR="${root}" bash "${root}/.claude/hooks/close-check.sh" 2>/dev/null)"
  case "${out}" in *'"deny"'*) got=deny ;; *'"ask"'*) got=ask ;; '') got=allow ;; *) got="?" ;; esac
  if [[ "${got}" == "$1" ]]; then pass=$((pass+1)); else fail=$((fail+1)); printf '  FAIL %s (기대 %s, 결과 %s)\n' "$3" "$1" "${got}"; fi
}

echo "== 통과"
expect allow 'ls -la'                                        '관계없는 명령'
expect allow 'gh issue view 2 --comments | grep close'       '조회 명령'
expect allow 'gh issue close 1'                              '없음'
expect allow 'gh issue close 17'                             '후속(열림)만'
expect allow 'gh issue close 12'                             '이미 닫힌 이슈'
expect allow 'gh issue close 2 --reason "not planned"'       '기각 종료'
expect allow 'gh issue close 2 -r "not planned" -c "기각"'    '기각 종료는 댓글 옵션 허용'
expect allow 'echo "gh issue close 2"'                       '따옴표 안 글자'
expect allow "$(printf 'cat > x.md <<EOF\ngh issue close 2\nEOF')" 'heredoc 본문'
expect allow 'gh issue close https://github.com/o/r/issues/1' 'URL 지정'
expect allow "cd ${root} && gh issue close 1"                '프로젝트 폴더로 이동'
expect allow 'cd /tmp && gh issue close 1 -R o/r'            '이동해도 -R 지정'
expect allow 'gh api repos/o/r/issues/2 --jq .state'         'api 조회'

echo "== 차단"
expect deny 'gh issue close 2'                               '절 없음'
expect deny 'gh issue close 14'                              '댓글 없음'
expect deny 'gh issue close 13'                              '절이 마지막 댓글이 아님'
expect deny 'gh issue close 4'                               '후속 이슈가 닫힘'
expect deny 'gh issue close 5'                               '후속·한계 없음'
expect deny 'gh issue close 6'                               '항목 제목 속 한계라는 낱말'
expect deny 'gh issue close 16'                              '이유가 한 글자뿐'
expect deny 'gh issue close 7'                               '자기 참조'
expect deny 'gh issue close 8'                               '빈 절'
expect deny 'gh issue close 1 && gh issue close 2'           '두 건 중 하나 위반'
expect deny 'gh issue close 1 --comment "끝"'                '닫기에 댓글 옵션'
expect deny 'gh issue comment 1 --body-file x.md; gh issue close 1' '댓글과 닫기 동시'
expect deny 'for n in 1 2; do gh issue close $n; done'       '반복문 변수'
expect deny 'gh issue close "$N"'                            '변수 번호'
expect deny 'echo 2 | xargs -I{} gh issue close {}'          'xargs'
expect deny 'S=/tmp; gh issue close 2'                       '대입 뒤 명령'
expect deny '/opt/homebrew/bin/gh issue close 2'             '전체 경로'
expect deny 'gh -R o/r issue close 2'                        '앞쪽 -R'
expect deny 'echo "$(gh issue close 2)"'                     '명령 치환'
expect deny "$(printf 'gh issue close \\\n  2')"             '줄 이어쓰기'
expect deny 'cd /tmp && gh issue close 1'                    '다른 폴더, -R 없음'
expect deny 'gh api -X PATCH repos/o/r/issues/2 -f state=closed' 'api PATCH'
expect deny 'gh api graphql -f query="mutation{closeIssue(input:{issueId:1}){clientMutationId}}"' 'graphql'
expect deny 'gh issue close 2' 'PowerShell 도구' PowerShell

echo "== 확인 요청"
expect ask 'gh issue close 3'                                '후속(열림)과 한계'
expect ask 'gh issue close 9 --reason completed'             '한 줄 한계, 뒤 절은 무시'
expect ask 'gh issue close 15'                               '한 글자로 시작하는 한계 이유'
expect ask 'gh issue close 1 && gh issue close 15'           '두 건 중 하나에 한계'
expect allow 'gh issue close 3 --reason "not planned"'       '한계가 있어도 기각 종료는 통과'
out="$(printf '{"tool_name":"Bash","cwd":".","tool_input":{"command":"gh issue close 3"}}' | CLAUDE_PROJECT_DIR="${root}" bash "${root}/.claude/hooks/close-check.sh" 2>/dev/null)"
if [[ "${out}" == *'#3 화면 표시 → 한계. 화면을 볼 수 없음'* && "${out}" != *'#10'* ]]; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL 확인 사유에 한계 항목만 표시 ${out}"; fi
expect ask 'gh issue close 99'                               '조회 실패'
out="$(printf '{"tool_name":"Bash","tool_input":{"command":"gh issue close' | bash "${root}/.claude/hooks/close-check.sh" 2>/dev/null)"
if [[ "${out}" == *'"ask"'* ]]; then pass=$((pass+1)); else fail=$((fail+1)); echo '  FAIL 깨진 입력이면 확인'; fi

echo "== LC_ALL이 C여도 한글 폴더에서 판정(Issue #306)"
mkdir -p "${T}/한글"
for lc in C POSIX xx_XX.UTF-8; do
  out="$(printf '{"tool_name":"Bash","cwd":"%s","tool_input":{"command":"gh issue close 1"}}' "$(winpath "${T}/한글")" \
    | env LC_ALL="${lc}" CLAUDE_PROJECT_DIR="$(winpath "${T}/한글")" bash "${root}/.claude/hooks/close-check.sh" 2>/dev/null)"
  if [[ -z "${out}" ]]; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL LC_ALL=${lc} 한글 폴더 통과 ${out}"; fi
done

echo "통과 ${pass} / 실패 ${fail}"
[[ "${fail}" -eq 0 ]]
