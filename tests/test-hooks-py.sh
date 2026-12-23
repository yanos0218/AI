#!/usr/bin/env bash
# 셸 입구 + 파이썬 본체 훅 시험(Issue #144): 판정 사례, 실패 시 동작(fail-closed/open), 출력 JSON 유효성.
#   bash tests/test-hooks-py.sh
set -u
root="$(cd "$(dirname "${0}")/.." && pwd)"
hook() { [[ "${1}" == baseline-guard.sh ]] && echo "${root}/.claude/hooks/${1}" || echo "${root}/base/hooks/${1}"; }
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT
export CLAUDE_CONFIG_DIR="${tmp}"
# 훅과 같은 순서로 파이썬을 고른다. Mac은 python 없이 python3만 있는 경우가 많다
if hash python 2>/dev/null; then PY=python; else PY=python3; fi
pass=0; fail=0
ok() { pass=$((pass + 1)); }
ng() { fail=$((fail + 1)); echo "실패: ${1}"; }

mk() { # $1=도구 $2=명령 또는 경로 → 입력 JSON
  TOOL="${1}" VAL="${2}" "${PY}" -c "
import json, os
t, v = os.environ['TOOL'], os.environ['VAL']
ti = {'command': v, 'description': 'git push 전에 rm -rf 설명 글'} if t in ('Bash', 'PowerShell') else {'file_path': v}
print(json.dumps({'tool_name': t, 'tool_input': ti, 'cwd': 'C:/Git/AI'}), end='')"
}
decide() { # $1=훅 $2=도구 $3=값 → 출력의 결정(allow/ask/deny)
  local out
  out="$(mk "${2}" "${3}" | bash "$(hook "${1}")" 2>/dev/null)"
  if [[ -z "${out}" ]]; then echo allow; return; fi
  printf '%s' "${out}" | "${PY}" -c "import json,sys; print(json.load(sys.stdin)['hookSpecificOutput']['permissionDecision'])" 2>/dev/null || echo bad-json
}
expect() { local got; got="$(decide "${2}" "${3}" "${4}")"; if [[ "${got}" == "${1}" ]]; then ok; else ng "${5} (기대 ${1}, 실제 ${got})"; fi; }

# verifier-guard: 설명 글의 위험 단어는 무시, 여러 줄 명령 안의 git add는 차단, 따옴표 안 > 는 쓰기 아님
expect allow verifier-guard.sh Bash 'bash check.sh' '검사 명령 통과'
expect deny  verifier-guard.sh Bash "$(printf 'cd x\ngit add a.txt')" '여러 줄 안의 git add 차단'
expect allow verifier-guard.sh Bash 'python -c "print(1 > 0)"' '따옴표 안 > 는 쓰기 아님'
# Issue #323: 경로·앞 명령·따옴표 속 명령·find -delete
for c in '/bin/rm a' 'ls | xargs rm' 'ls | xargs -0 -n 1 rm -f' 'find . -name x -delete' 'find . -exec rm {} \;' \
  'bash -c "rm -rf build"' "sh -c 'cd x && rm a'" 'eval "rm a"' 'env A=1 rm a' 'if true; then rm a; fi' 'git -c a=b push' 'git --no-pager commit -m x'; do
  # Git Bash는 /로 시작하는 값을 Windows 경로로 바꿔 넘기므로 변환을 끈다
  MSYS2_ENV_CONV_EXCL=VAL expect deny verifier-guard.sh Bash "${c}" "차단: ${c}"
done
for c in 'grep -rn rm src' 'ls | xargs grep rm' 'find . -name "*.sh" | xargs shellcheck' '/usr/bin/env bash check.sh' 'bash -c "npm test"' 'git -c a=b status'; do
  expect allow verifier-guard.sh Bash "${c}" "통과: ${c}"
done
expect deny  verifier-guard.sh Bash 'echo hi > out.txt' '리다이렉션 차단'
expect allow verifier-guard.sh Bash 'npm test 2>&1 | tail -5' '출력 합치기는 쓰기 아님'
expect deny  verifier-guard.sh Bash 'x=$(rm -rf build)' '명령 치환 안의 rm 차단'
# heredoc 본문과 따옴표 안 << 글자(Issue #263): 본문 속 > 는 쓰기 아님, 따옴표 안 <<EOF 뒤의 실제 리다이렉션은 차단
expect allow verifier-guard.sh Bash "$(printf "bash check.sh <<'EOF'\na > b\nEOF")" "heredoc 본문 속 > 는 쓰기 아님"
expect allow verifier-guard.sh Bash "$(printf "cat <<'EOF'\ndon't\nEOF")" '본문 속 짝 없는 따옴표'
expect deny  verifier-guard.sh Bash "$(printf "cat <<'EOF'\ndon't\nEOF\necho hi > out.txt")" '본문 속 짝 없는 따옴표 뒤의 리다이렉션 차단'
expect deny  verifier-guard.sh Bash 'echo "a <<EOF b" > out.txt' '따옴표 안 <<EOF 글자 뒤의 리다이렉션 차단'
expect deny  verifier-guard.sh Bash "$(printf "cat <<'EOF' > out.txt\nx\nEOF")" 'heredoc 연산자 줄의 리다이렉션 차단'
# hooklib.mask_command: heredoc 본문 속 줄 머리 명령은 명령 자리가 아님
cw() { PYTHONPATH="${root}/base/hooks" "${PY}" -c "
import sys, hooklib as h
print(len(h.command_words(sys.argv[1], r'git\s+push')))" "${1}"; }
[[ "$(cw "$(printf "cat <<'EOF'\ngit push origin main\nEOF")")" == 0 ]] && ok || ng 'command_words: heredoc 본문 속 git push는 명령 아님'
[[ "$(cw "$(printf "cat <<'EOF'\nx\nEOF\ngit push origin main")")" == 1 ]] && ok || ng 'command_words: heredoc 뒤의 git push는 명령'
[[ "$(cw 'echo "a <<EOF b"; git push')" == 1 ]] && ok || ng 'command_words: 따옴표 안 <<EOF 뒤의 git push는 명령'
# baseline-guard: 읽기 명령과 _template 예외는 통과, 쓰기는 확인
expect allow baseline-guard.sh Bash 'npx markdownlint-cli2 base/rules/docs-format.md 2>&1 | tail -5' '읽기 명령 통과'
expect ask   baseline-guard.sh Bash 'cp x.sh base/hooks/' 'base 쓰기 확인'
expect ask   baseline-guard.sh Edit 'C:\Git\AI\base\hooks\x.sh' 'Windows 경로 편집 확인'
expect allow baseline-guard.sh Edit 'C:\Git\AI\base\skills\_template\SKILL.md' '_template 예외'
expect allow baseline-guard.sh Edit 'C:\Git\AI\drafts\hooks\x.sh' 'drafts는 대상 아님'

# 실패 시 동작: 깨진 입력 → 막는 훅은 막거나 확인, 기록 훅은 조용히 통과
out="$(printf '{"tool_name":"Bash","tool_input":{"command":"base/ x' | bash "$(hook baseline-guard.sh)" 2>/dev/null)"
[[ "${out}" == *'"ask"'* ]] && ok || ng '깨진 입력이면 baseline-guard는 확인'
out="$(printf '{"tool_name":"Bash","tool_input":{"command":"x' | bash "$(hook verifier-guard.sh)" 2>/dev/null)"
[[ "${out}" == *'"deny"'* ]] && ok || ng '깨진 입력이면 verifier-guard는 차단'
out="$(printf '{"tool_name":"Bash","tool_input":{"command":"gh --limit 50' | bash "$(hook bulk-read-log.sh)" 2>&1)"
[[ -z "${out}" ]] && ok || ng '깨진 입력이면 bulk-read-log는 조용히 통과'
[[ -s "${tmp}/hook-errors.log" ]] && ok || ng '오류는 hook-errors.log에 기록'
# 파이썬이 없는 환경: PATH에서 파이썬을 빼고 실행
nopy="$(mk Bash 'bash check.sh' | PATH=/usr/bin:/bin bash "$(hook verifier-guard.sh)" 2>/dev/null)"
if PATH=/usr/bin:/bin bash -c 'hash python 2>/dev/null || hash python3 2>/dev/null'; then echo "건너뜀: /usr/bin에도 파이썬이 있어 파이썬 없는 환경 시험 불가"; else
  [[ "${nopy}" == *'"deny"'* ]] && ok || ng '파이썬 없으면 verifier-guard는 차단'; fi

# 기록 훅: 한글 명령이 깨지지 않게 기록
mk Bash 'gh issue list --limit 50 --json body --search "한글 검색어"' | bash "$(hook bulk-read-log.sh)"
"${PY}" -c "import io,sys; t=io.open(sys.argv[1],encoding='utf-8').read(); sys.exit(0 if '한글 검색어' in t else 1)" "${tmp}/bulk-read-log.md" && ok || ng '한글 기록이 UTF-8로 남음'
mk Write 'C:\Users\me\.claude\settings.json' | bash "$(hook config-changelog.sh)"
grep -q 'settings.json' "${tmp}/config-changelog.md" 2>/dev/null && ok || ng 'Windows 경로 설정 파일 수정 기록'

# bulk-read-log 판정(Issue #262): 화면에 쌓이는 대량 조회만 기록, 오탐이던 형태는 건너뜀
bl() { # $1=기대(log|skip) $2=명령 $3=설명
  rm -f "${tmp}/bulk-read-log.md"
  mk Bash "${2}" | bash "$(hook bulk-read-log.sh)"
  if [[ -f "${tmp}/bulk-read-log.md" ]]; then got=log; else got=skip; fi
  [[ "${got}" == "${1}" ]] && ok || ng "bulk-read-log ${3} (기대 ${1}, 실제 ${got})"
}
bl skip 'gh issue list --state open --limit 50' '세션 시작 목록 조회(50건)'
bl skip 'gh issue list --state open --limit 99' '99건은 기준 미만'
bl skip 'cat > f.md <<'"'"'EOF'"'"'
본문 `gh issue list --limit 50 --json body` 예시와 --limit 500
EOF
gh issue create --body-file f.md' '따옴표 heredoc 본문 속 글'
bl skip 'bash tools/pack.sh; gh issue list --state all --limit 500 --json number,body > dist/issues-backup.json' '결과를 파일로 저장'
bl skip 'gh issue list --limit 500 --json number,body >> backup.json 2>&1' '덧붙여 저장'
bl log  'gh issue list --state all --limit 100' '100건 이상 화면 출력'
bl log  'gh issue list --state all --limit 500 --json number,title,body' '본문 포함 화면 출력'
bl log  'gh issue list --limit 500 --json body 2>&1 | tail -5' '2>&1은 파일 저장이 아님'
bl log  'gh issue list --limit 500 --json body > /dev/null; gh issue list --limit 300' '/dev/null 뒤 별도 조각은 기록'
bl log  'echo ok; gh issue list --limit 500 --json body' '다른 조각 뒤의 대량 조회'
# 좁힌 --jq 조회는 건너뜀, 본문·댓글 전체를 내는 --jq는 계속 기록(Issue #353)
bl skip 'gh issue list --state open --limit 100 --json number,title,labels,updatedAt --jq '"'"'.[] | "#\(.number) \(.title)"'"'" '번호·제목만 뽑는 --jq(100건)'
bl skip 'gh issue list --state open --json number,comments --jq '"'"'.[]|"#\(.number) \(.comments|length)"'"'" '댓글 개수만 세는 --jq'
bl skip 'gh issue list --limit 200 --json number -q '"'"'.[].number'"'" '-q로 번호만 뽑음'
bl log  'gh issue list --limit 200 --json number,body --jq '"'"'.[].body'"'" '본문을 내는 --jq'
bl log  'gh issue list --json number,comments --jq '"'"'.[].comments[].body'"'" '댓글 본문을 내는 --jq'
bl log  'gh issue list --json number,comments --jq '"'"'.[]|.comments'"'" '댓글 전체를 내는 --jq'
bl log  'gh issue list --limit 200 --json number,title; gh issue list --limit 5 --jq .x' '--jq가 다른 조각이면 좁힌 것으로 안 침'
bl log  'gh api repos/o/r/issues --jq '"'"'.[].number'"'" 'gh api --jq는 기준 그대로 기록'

# config-changelog Bash 판정: 같은 명령 조각에서 쓰기 명령 뒤에 보호 경로가 있을 때만 기록(Issue #173)
cl() { # $1=기대(log|skip) $2=도구 $3=명령 $4=설명
  rm -f "${tmp}/config-changelog.md"
  mk "${2}" "${3}" | bash "$(hook config-changelog.sh)"
  if [[ -f "${tmp}/config-changelog.md" ]]; then got=log; else got=skip; fi
  [[ "${got}" == "${1}" ]] && ok || ng "config-changelog ${4} (기대 ${1}, 실제 ${got})"
}
cl log  Bash "sed -i 's/a/b/' ~/.claude/settings.json" 'sed -i로 설정 수정'
cl log  Bash 'cp base/claude-md/CLAUDE.md ~/.claude/CLAUDE.md' 'cp 목적지가 설정'
cl log  Bash 'echo x > ~/.claude/rules/a.md' '리디렉션 대상이 규칙'
cl log  Bash 'cd /c/Git/AI && cp x "$HOME/.claude/hooks/y.sh"' '$HOME 경로로 복사'
cl log  Bash 'rm ~/.claude/hooks/old.sh' '훅 삭제'
cl log  Bash 'cat a | tee ~/.claude/CLAUDE.md' 'tee로 덮어쓰기'
cl log  PowerShell 'Set-Content -Path C:\Users\me\.claude\settings.json -Value x' 'PowerShell Set-Content'
cl skip Bash 'grep model ~/.claude/settings.json > /tmp/out.txt' '설정 읽고 다른 곳에 저장'
cl skip Bash 'cp ~/.claude/settings.json /tmp/backup.json' '설정을 다른 곳으로 복사'
cl skip Bash 'bash tools/install.sh 2>&1 | tail -4; diff base/x ~/.claude/CLAUDE.md' '설치와 대조'
cl skip Bash 'sed -n 1,5p ~/.claude/settings.json' '설정 읽기'
cl skip Bash 'cat ~/.claude/CLAUDE.md; echo done > /tmp/x' '읽기와 무관한 쓰기가 다른 조각'
cl skip Bash 'git commit -m "cp 설명 ~/.claude/settings.json"' '따옴표 안 글'
# root 계정의 홈은 /home 아래가 아니다(Issue #307)
cl log  Bash 'echo x > /root/.claude/CLAUDE.md' 'root 홈의 설정에 리디렉션'
cl log  Bash 'cp x "/root/.claude/settings.json"' 'root 홈의 설정에 복사'
# Windows Git Bash는 /로 시작하는 환경변수 값을 Windows 경로로 바꿔 파이썬에 넘기므로 이 사례는 변환을 끈다
MSYS2_ENV_CONV_EXCL=VAL cl log  Write '/root/.claude/rules/a.md' 'root 홈의 규칙 파일 쓰기'
cl skip Bash 'echo x > /root/work/.claude/settings.json' 'root 아래 저장소의 설정은 대상 아님'
cl skip Bash 'echo x > /srv/root/.claude/CLAUDE.md' '다른 폴더 안의 root 이름'

# compact-snapshot: 출력 인코딩이 ASCII여도 테스트 결과 절이 빠지지 않는다(파이썬 3.6에는 reconfigure가 없어 조용히 죽었음, Issue #202)
printf '%s\n' \
  '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"t1","name":"Bash","input":{"command":"pytest tests/"}}]}}' \
  '{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"t1","content":"3 passed 한글 결과"}]}}' > "${tmp}/transcript.jsonl"
printf '{"cwd":"%s","transcript_path":"%s/transcript.jsonl"}' "${tmp}" "${tmp}" \
  | env -u LANG -u LC_ALL -u LC_CTYPE LC_ALL=C PYTHONIOENCODING=ascii bash "$(hook compact-snapshot.sh)"
snap="$(ls "${tmp}"/compact-snapshots/*.md 2>/dev/null | head -1)"
grep -q '최근 테스트/빌드 명령' "${snap:-/nonexistent}" 2>/dev/null && ok || ng 'compact-snapshot 테스트 결과 절 기록(ASCII 출력)'
grep -q '3 passed 한글 결과' "${snap:-/nonexistent}" 2>/dev/null && ok || ng 'compact-snapshot 한글 결과가 UTF-8로 남음'

# Issue #322: 긴 결과의 끝(실패 건수)이 남고, 한글 폴더 이름끼리 파일이 겹치지 않는다
long="$(printf 'x%.0s' $(seq 1 900))"
printf '%s\n' \
  '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"t2","name":"Bash","input":{"command":"pytest tests/"}}]}}' \
  "{\"type\":\"user\",\"message\":{\"content\":[{\"type\":\"tool_result\",\"tool_use_id\":\"t2\",\"content\":\"${long} 7 failed\"}]}}" > "${tmp}/long.jsonl"
rm -rf "${tmp}/compact-snapshots"
for d in 가 나; do
  printf '{"cwd":"%s/%s","transcript_path":"%s/long.jsonl"}' "${tmp}" "${d}" "${tmp}" | bash "$(hook compact-snapshot.sh)"
done
grep -q '7 failed' "${tmp}"/compact-snapshots/*.md && ok || ng 'compact-snapshot 긴 결과의 끝부분 보존'
[[ "$(ls "${tmp}"/compact-snapshots/*.md | wc -l | tr -d ' ')" == 2 ]] && ok || ng 'compact-snapshot 한글 폴더 이름이 겹치지 않음'
shown="$(printf '{"cwd":"%s/가"}' "${tmp}" | bash "$(hook compact-snapshot-show.sh)")"
[[ "${shown}" == *'7 failed'* ]] && ok || ng 'compact-snapshot-show가 같은 파일을 찾음'

echo "통과 ${pass} / 실패 ${fail}"
[[ "${fail}" -eq 0 ]]
