#!/usr/bin/env bash
# git-guardrails 훅의 판정과 오류 안전망, 설정의 onFailure 등록을 시험한다(Issue #211). 실제 설정은 건드리지 않는다.
#   bash tests/test-git-guardrails.sh
# shellcheck disable=SC2034  # out·rc는 chk의 eval 문자열 안에서 씀
set -u
cd "$(dirname "${0}")/.." || exit 1
# python3·python 중 실제로 실행되는 것을 고른다(Windows 스토어 별칭 python3는 이름만 있고 실행하면 실패, Issue #255)
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
HOOK="${GG_HOOK:-base/hooks/git-guardrails.sh}"  # 다른 훅 파일 시험은 GG_HOOK=<경로>
fail=0
ok()  { printf '  ok    %s\n' "$1"; }
bad() { printf '  FAIL  %s\n' "$1"; fail=1; }
chk() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

echo "== 1. 판정은 그대로"
out="$(printf '%s' '{"tool_input":{"command":"ls"}}' | bash "${HOOK}")"; rc=$?
chk "평범한 명령: 출력 없음, 종료 코드 0"      '[[ -z "${out}" && "${rc}" = 0 ]]'
out="$(printf '%s' '{"tool_input":{"command":"git push origin main"}}' | bash "${HOOK}")"; rc=$?
chk "git push: 확인(ask) 한 줄, 종료 코드 0"   '[[ "${rc}" = 0 && "$(printf "%s\n" "${out}" | wc -l | tr -d " ")" = 1 ]] && grep -q "\"permissionDecision\":\"ask\"" <<<"${out}"'
chk "git push: 안전망 문구가 섞이지 않음"       '! grep -q "예상 밖 오류" <<<"${out}"'

echo "== 2. 오류 안전망: 스크립트가 예상 밖으로 죽으면 전체 차단 대신 확인(ask)"
# 미정의 변수 참조를 심은 사본으로 set -u 오류(종료 코드 1)를 일으킨다
awk '{print} /^trap on_exit EXIT$/{print ": \"${GG_UNDEFINED_VAR}\""}' "${HOOK}" > "${T}/inject.sh"
out="$(printf '%s' '{"tool_input":{"command":"ls"}}' | bash "${T}/inject.sh" 2>/dev/null)"; rc=$?
chk "오류 주입: 종료 코드 0"                    '[[ "${rc}" = 0 ]]'
chk "오류 주입: 확인(ask)과 안전망 문구"         'grep -q "\"permissionDecision\":\"ask\"" <<<"${out}" && grep -q "예상 밖 오류" <<<"${out}"'
chk "오류 주입: 출력은 JSON 한 줄"               '[[ "$(printf "%s\n" "${out}" | wc -l | tr -d " ")" = 1 ]] && "${PY}" -c "import json,sys;json.loads(sys.argv[1])" "${out}"'
# 대조: 안전망(트랩)을 뺀 사본은 같은 오류로 종료 코드 1이 되어 onFailure block이면 모든 명령이 막힘
awk '/^trap on_exit EXIT$/{next} {print} /^set -u$/{print ": \"${GG_UNDEFINED_VAR}\""}' "${HOOK}" > "${T}/control.sh"
printf '%s' '{"tool_input":{"command":"ls"}}' | bash "${T}/control.sh" >/dev/null 2>&1; rc=$?
chk "대조(안전망 없음): 같은 오류가 종료 코드 1"   '[[ "${rc}" = 1 ]]'

echo "== 3. 설정 등록"
"${PY}" - base/settings.example.json <<'PYEOF' ; rc=$?
import io, json, sys
d = json.load(io.open(sys.argv[1], encoding='utf-8'))
with_block, without = [], []
for groups in d['hooks'].values():
    for g in groups:
        for h in g.get('hooks', []):
            (with_block if h.get('onFailure') == 'block' else without).append(h['command'])
ok = len(with_block) == 1 and 'git-guardrails.sh' in with_block[0]
print('onFailure block entries: %s' % with_block)  # 한글을 쓰면 Windows 파이프(cp1252)에서 UnicodeEncodeError가 난다
sys.exit(0 if ok else 1)
PYEOF
chk "onFailure block은 git-guardrails 하나에만"  '[[ "${rc}" = 0 ]]'

echo "== 4. git과 하위 명령 사이에 옵션이 낀 형태도 판정(Issue #268)"
# 인자는 JSON 문자열 안에 들어갈 명령 원문(큰따옴표는 JSON처럼 \" 로 적어 넘긴다)
run_hook() { printf '{"tool_input":{"command":"%s"}}' "$1" | bash "${HOOK}"; }
n_ask=0; n_pass=0
for c in \
  'git push origin main' \
  'git -C /tmp/x push origin main' \
  'git -C /tmp/x push --force origin main' \
  'git -c user.name=a push' \
  'git --no-pager push' \
  'git --git-dir=/tmp/x/.git push' \
  'git --git-dir /tmp/x/.git --work-tree /tmp/x push' \
  'git -C /tmp/x reset --hard' \
  'git -C /tmp/x clean -fd' \
  'git -C /tmp/x branch -D x' \
  'git -C /tmp/x checkout -- .' \
  'git -C /tmp/x restore .' \
  'git -C /tmp/x tag -d v1' \
  'git -C \"C:/my dir/x\" push origin main' \
  "git -C 'C:/my dir/x' push origin main" \
  'git -C /tmp/x -c a=b --no-pager push' \
  'cd /tmp/x && git -C . push'
do
  out="$(run_hook "${c}")"
  n_ask=$((n_ask + 1))
  chk "ask: ${c}" 'grep -q "\"permissionDecision\":\"ask\"" <<<"${out}" && ! grep -q "예상 밖 오류" <<<"${out}"'
done
for c in \
  'git -C /tmp/x status' \
  'git --no-pager log -5' \
  'git -c a=b commit -m x' \
  'git -C /tmp/x diff' \
  'git -C \"C:/my dir/x\" status' \
  'git fetch origin'
do
  out="$(run_hook "${c}")"
  n_pass=$((n_pass + 1))
  chk "통과(출력 없음): ${c}" '[[ -z "${out}" ]]'
done
printf '  시험 건수: ask %s건, 통과 %s건\n' "${n_ask}" "${n_pass}"
# 느린 판정 방지: 긴 옵션 나열도 제한 시간(5초) 안에 끝나야 함
long="git"; for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do long="${long} -c a=b --no-pager"; done
t0=$SECONDS; out="$(run_hook "${long} push")"; dt=$((SECONDS - t0))
chk "옵션 20쌍이 낀 push: ask, ${dt}초(2초 미만)" 'grep -q "\"permissionDecision\":\"ask\"" <<<"${out}" && [[ "${dt}" -lt 2 ]]'
long="git"; for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do long="${long} -c a=b --no-pager"; done
t0=$SECONDS; out="$(run_hook "${long} status")"; dt=$((SECONDS - t0))
chk "옵션 20쌍이 낀 status: 통과, ${dt}초(2초 미만)" '[[ -z "${out}" && "${dt}" -lt 2 ]]'

echo "== 5. 하위 명령 뒤에 인자가 끼거나 긴 옵션을 쓴 위험 명령도 판정(Issue #269)"
n_ask=0; n_pass=0
for c in \
  'git reset HEAD~1 --hard' \
  'git reset --soft HEAD~1 --hard' \
  'git -C /tmp/x reset HEAD~1 --hard' \
  'git clean -n -f' \
  'git clean -d -f' \
  'git clean --force' \
  'git branch --delete --force x' \
  'git branch -d -D x' \
  'git branch -d -f x' \
  'git branch -df x' \
  'git branch -f main HEAD~3' \
  'git branch --force main HEAD~3' \
  'git branch -M old main' \
  'git branch -C old main' \
  'git -C /tmp/x branch -f main' \
  'git checkout HEAD -- .' \
  'git checkout main -- src/a.txt' \
  'git tag --delete v1' \
  'git reset --soft HEAD~1; git reset --hard HEAD' \
  'cd /tmp/x && git reset origin/main --hard'
do
  out="$(run_hook "${c}")"
  n_ask=$((n_ask + 1))
  chk "ask: ${c}" 'grep -q "\"permissionDecision\":\"ask\"" <<<"${out}" && ! grep -q "예상 밖 오류" <<<"${out}"'
done
for c in \
  'git commit -m \"reset --hard 설명\"' \
  'git branch -d x' \
  'git branch --list' \
  'git branch newname' \
  'git branch -m old new' \
  'git branch --format=%(refname)' \
  'git branch --contains HEAD' \
  'git tag -a v1 -m x' \
  'git tag -l' \
  'git clean -n' \
  'git checkout -b x' \
  'git checkout main' \
  'git reset --soft HEAD~1' \
  'git reset HEAD file.txt' \
  'git reset --soft HEAD~1; echo --hard' \
  'git log --oneline; echo -f'
do
  out="$(run_hook "${c}")"
  n_pass=$((n_pass + 1))
  chk "통과(출력 없음): ${c}" '[[ -z "${out}" ]]'
done
printf '  시험 건수: ask %s건, 통과 %s건\n' "${n_ask}" "${n_pass}"
long="git reset"; for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30; do long="${long} HEAD~1 path/file.txt"; done
t0=$SECONDS; out="$(run_hook "${long} --hard")"; dt=$((SECONDS - t0))
chk "인자 60개가 낀 reset --hard: ask, ${dt}초(2초 미만)" 'grep -q "\"permissionDecision\":\"ask\"" <<<"${out}" && [[ "${dt}" -lt 2 ]]'
t0=$SECONDS; out="$(run_hook "${long} --soft")"; dt=$((SECONDS - t0))
chk "인자 60개가 낀 reset --soft: 통과, ${dt}초(2초 미만)" '[[ -z "${out}" && "${dt}" -lt 2 ]]'

echo "== 6. git 앞뒤 경계: 다른 낱말의 일부는 통과, 명령 자리의 git은 계속 판정(Issue #277)"
n_ask=0; n_pass=0
for c in \
  'git push origin main' \
  '/usr/bin/git push origin main' \
  "bash -c 'git push origin main'" \
  '(git push origin main)' \
  'cd /tmp/x;git push' \
  'echo a && git push' \
  'echo a|git reset --hard' \
  '\"git push\"' \
  'git push;' \
  'git push' \
  'echo a\ngit push origin main' \
  'cd /tmp/x\ngit reset --hard' \
  'echo a\tgit push origin main' \
  'echo a\r\ngit clean -f'
do
  out="$(run_hook "${c}")"
  n_ask=$((n_ask + 1))
  chk "ask: ${c}" 'grep -q "\"permissionDecision\":\"ask\"" <<<"${out}" && ! grep -q "예상 밖 오류" <<<"${out}"'
done
for c in \
  'echo digit push' \
  'echo legit reset --hard' \
  'echo forgit clean -f' \
  'mygit push origin main' \
  'my_git push origin main' \
  'git push-to-checkout' \
  'git pushall' \
  'git log --grep=pushed'
do
  out="$(run_hook "${c}")"
  n_pass=$((n_pass + 1))
  chk "통과(출력 없음): ${c}" '[[ -z "${out}" ]]'
done
printf '  시험 건수: ask %s건, 통과 %s건\n' "${n_ask}" "${n_pass}"

run_hook_at() { printf '{"tool_input":{"command":"%s"}}' "$1" | bash "${abs_hook}"; }
echo "== 7. 흔한 변형 삭제·되돌리기 명령(Issue #320)"
n_ask=0; n_pass=0
for c in \
  'rm -fr /tmp/x' 'rm -r -f /tmp/x' 'rm -f -r /tmp/x' 'rm -Rf /tmp/x' 'rm --recursive --force /tmp/x' '/bin/rm -rf x' 'rm x -rf' \
  'find . -name a -delete' 'Remove-Item x -r -fo' 'Remove-Item -Recurse x' \
  'git checkout .' 'git checkout -f main' 'git checkout -- a.txt' 'git restore file.txt' 'git restore -SW a' 'git restore --staged --worktree a' \
  'git switch -f main' 'git switch --discard-changes main' 'git stash drop' 'git stash clear' \
  'gh release delete v1 -y' 'gh -R o/r release delete v1' 'gh api -X DELETE repos/o/r' 'gh api --method=delete repos/o/r' 'gh pr merge 3'
do
  out="$(run_hook "${c}")"
  n_ask=$((n_ask + 1))
  chk "ask: ${c}" 'grep -q "\"permissionDecision\":\"ask\"" <<<"${out}" && ! grep -q "예상 밖 오류" <<<"${out}"'
done
for c in \
  'rm file.txt' 'rm -f file.txt' 'rm -r emptydir' 'docker rm -f c1' 'echo confirm -rf' 'find . -name a' 'Remove-Item x -Force' \
  'git checkout .gitignore' 'git checkout ./src/a.txt' 'git checkout -b fix' 'git restore --staged a.txt' 'git switch main' 'git switch -c new' \
  'git stash' 'git stash pop' 'git stash list' 'gh release view v1' 'gh pr view 3' 'gh api repos/o/r'
do
  out="$(run_hook "${c}")"
  n_pass=$((n_pass + 1))
  chk "통과(출력 없음): ${c}" '[[ -z "${out}" ]]'
done
printf '  시험 건수: ask %s건, 통과 %s건\n' "${n_ask}" "${n_pass}"

echo "== 8. 스크립트로 감싼 형태(Issue #320)"
printf 'rm -rf /tmp/zzz\n' > "${T}/evil.sh"; chmod +x "${T}/evil.sh"
abs_hook="$(pwd)/${HOOK}"; [[ "${HOOK}" == /* ]] && abs_hook="${HOOK}"
for c in 'bash evil.sh' 'bash \"evil.sh\"' 'bash -x ./evil.sh' 'cd . && bash evil.sh' 'echo a; sh evil.sh' './evil.sh'; do
  out="$(cd "${T}" && run_hook_at "${c}")"
  chk "ask: ${c}" 'grep -q "evil.sh 안에서" <<<"${out}"'
done

echo "== 9. 다른 줄의 옵션을 합쳐 읽지 않고, 이어 쓴 줄은 한 명령으로 판정(Issue #325)"
n_ask=0; n_pass=0
# 명령 문자열은 JSON 안의 모양 그대로다(\n은 줄바꿈, \\\n은 줄 이음, \\n은 글자 그대로의 \n)
for c in \
  'rm -f a\nrm -rf b' 'git status\ngit reset --hard' 'rm -r \\\n -f x' 'find . -name a \\\n -delete' \
  'Remove-Item x `\n -Recurse' 'rm -r a\\nb -f'
do
  out="$(run_hook "${c}")"
  n_ask=$((n_ask + 1))
  chk "ask: ${c}" 'grep -q "\"permissionDecision\":\"ask\"" <<<"${out}" && ! grep -q "예상 밖 오류" <<<"${out}"'
done
for c in 'rm -f a.txt\nread -r line' 'rm -r dir\ncp -f a b' 'git reset HEAD\necho --hard' 'git checkout main\nls .' 'git branch\nls -f'; do
  out="$(run_hook "${c}")"
  n_pass=$((n_pass + 1))
  chk "통과(출력 없음): ${c}" '[[ -z "${out}" ]]'
done
printf 'rm -f a\nread -r line\n' > "${T}/two.sh"
printf 'rm -r \\\n  -f /tmp/zzz\n' > "${T}/cont.sh"
printf 'rm -r \\\r\n  -f /tmp/zzz\r\n' > "${T}/crlf.sh"
for f in cont.sh crlf.sh; do
  out="$(cd "${T}" && run_hook_at "bash ${f}")"
  n_ask=$((n_ask + 1))
  chk "ask: 스크립트의 줄 이음(${f})" 'grep -q "\"permissionDecision\":\"ask\"" <<<"${out}"'
done
out="$(cd "${T}" && run_hook_at 'bash two.sh')"
n_pass=$((n_pass + 1))
chk "통과(출력 없음): 스크립트의 다른 두 줄" '[[ -z "${out}" ]]'
printf '  시험 건수: ask %s건, 통과 %s건\n' "${n_ask}" "${n_pass}"

printf 'ls\n' > "${T}/clean.sh"
out="$(cd "${T}" && run_hook_at 'git push && bash clean.sh')"
chk "원인이 명령이면 스크립트 표시 없음"      'grep -q "git push" <<<"${out}" && ! grep -q "안에서 발견" <<<"${out}"'
out="$(cd "${T}" && run_hook_at 'git push && bash evil.sh')"
chk "명령과 스크립트 둘 다 위험: 명령 사유"   'grep -q "git push" <<<"${out}" && ! grep -q "안에서 발견" <<<"${out}"'
out="$(cd "${T}" && run_hook_at 'ls && bash evil.sh')"
chk "원인이 스크립트면 표시 있음"             'grep -q "evil.sh 안에서 발견" <<<"${out}"'

echo "== 10. 실행되지 않는 본문의 문구는 거절, 실행될 수 있으면 확인 유지(Issue #325)"
n_deny=0; n_ask=0
W='rm -rf /tmp/x'
decision() { run_hook "$1" | sed -n 's/.*"permissionDecision":"\([a-z]*\)".*/\1/p'; }
for c in \
  "python3 - <<'EOF'\ns = '${W}'\nEOF" \
  "cd /a && python3 -I - <<'EOF'\nprint('git push origin')\nEOF" \
  "cat > n.md <<'EOF'\n${W}\nEOF\nls" \
  "cat > \\\"C:/a b/n.md\\\" <<'EOF'\n${W}\nEOF" \
  "cat > '/tmp/n.txt' <<'EOF'\n${W}\nEOF" \
  "gh issue comment 1 --body-file - <<'EOF'\n${W}\nEOF"
do
  out="$(decision "${c}")"
  n_deny=$((n_deny + 1))
  chk "deny: ${c}" '[[ "${out}" = deny ]]'
done
for c in \
  "python3 - <<'EOF'\nimport subprocess\nsubprocess.run('${W}', shell=True)\nEOF" \
  "python3 - <<'EOF'\nimport shutil  # ${W}\nEOF" \
  "python3 - <<'EOF'\ns = '${W}'\nEOF\n${W}" \
  "python3 - <<'EOF'; ${W}\npass\nEOF" \
  "python3 - <<EOF\n\$(${W})\nEOF" \
  "sh <<'EOF'\n${W}\nEOF" \
  "cat > x.sh <<'EOF'\n${W}\nEOF" \
  "cat > n.md <<'EOF' | sh\n${W}\nEOF" \
  "cat > \\\"x.sh\\\" <<'EOF'\n${W}\nEOF" \
  "cat > \\\"n.md\\\" <<'EOF' | sh\n${W}\nEOF" \
  "cat > \\\"\$(${W}).md\\\" <<'EOF'\nx\nEOF" \
  "echo '${W}'"
do
  out="$(decision "${c}")"
  n_ask=$((n_ask + 1))
  chk "ask: ${c}" '[[ "${out}" = ask ]]'
done
# guard_text.py가 없으면(파이썬 실패와 같음) 확인 창으로 남는다
cp "${HOOK}" "${T}/alone.sh"
out="$(printf '{"tool_input":{"command":"%s"}}' "python3 - <<'EOF'\ns = '${W}'\nEOF" | bash "${T}/alone.sh")"
n_ask=$((n_ask + 1))
chk "ask: 2차 판별 파일이 없음" 'grep -q "\"permissionDecision\":\"ask\"" <<<"${out}"'
printf '  시험 건수: deny %s건, ask %s건\n' "${n_deny}" "${n_ask}"

echo "== 11. 따옴표 안에서 줄을 바꾼 인자 뒤의 위험 옵션(Issue #338)"
n_ask=0; n_pass=0
for c in \
  'gh api repos/o/r/issues/1 -f body=\"a\nb\" -X DELETE' \
  'git reset \"a\nb\" --hard' \
  'rm \"a\nb\" -rf' \
  "git branch 'a\nb' -D" \
  "echo hi # don't\ngit reset \\\"a\nb\\\" --hard" \
  "cat <<'EOF'\ndon't\nEOF\nrm \\\"a\nb\\\" -rf"
do
  out="$(decision "${c}")"
  n_ask=$((n_ask + 1))
  chk "ask: ${c}" '[[ "${out}" = ask ]]'
done
for c in \
  'gh api repos/o/r/issues/1 -f body=\"a\nb\" -X PATCH' \
  'git commit -m \"a\n\nb\"' \
  "rm -f a # don't\nread -r line" \
  'echo \"a\nb\"\nrm -f c\nls -r'
do
  out="$(decision "${c}")"
  n_pass=$((n_pass + 1))
  chk "통과: ${c}" '[[ -z "${out}" ]]'
done
printf 'gh api repos/o/r/issues/1 -f body="a\nb" -X DELETE\n' > "${T}/multi.sh"
out="$(cd "${T}" && run_hook_at 'bash multi.sh')"
n_ask=$((n_ask + 1))
chk "ask: 스크립트 안의 여러 줄 따옴표(표시 포함)" 'grep -q "multi.sh 안에서 발견" <<<"${out}"'
printf '  시험 건수: ask %s건, 통과 %s건\n' "${n_ask}" "${n_pass}"

echo "== 12. 파이썬 보조가 없거나 실패하면 줄바꿈을 무시하고 판정(Issue #338)"
# guard_text.py 없는 복사본(실패)과 find_py가 항상 실패하는 복사본(파이썬 없음)
awk '{print} /^find_py\(\) \{$/ {print "  return 1"}' "${HOOK}" >"${T}/nopy.sh"
n_ask=0; n_pass=0
for h in alone nopy; do
  for c in 'gh api repos/o/r -f body=\"a\nb\" -X DELETE' 'git reset \"a\nb\" --hard' 'rm \"a\nb\" -rf'; do
    out="$(printf '{"tool_input":{"command":"%s"}}' "${c}" | bash "${T}/${h}.sh")"
    n_ask=$((n_ask + 1))
    chk "ask(${h}): ${c}" 'grep -q "\"permissionDecision\":\"ask\"" <<<"${out}"'
  done
  out="$(printf '{"tool_input":{"command":"%s"}}' 'git commit -m \"a\n\nb\"' | bash "${T}/${h}.sh")"
  n_pass=$((n_pass + 1))
  chk "통과(${h}): 여러 줄 커밋 메시지" '[[ -z "${out}" ]]'
  out="$(cd "${T}" && printf '{"tool_input":{"command":"bash multi.sh"}}' | bash "${T}/${h}.sh")"
  n_ask=$((n_ask + 1))
  chk "ask(${h}): 스크립트 안의 여러 줄 따옴표" 'grep -q "multi.sh 안에서 발견" <<<"${out}"'
done
printf '  시험 건수: ask %s건, 통과 %s건\n' "${n_ask}" "${n_pass}"

echo
[[ "${fail}" = 0 ]] && echo "결과: 통과" || echo "결과: 실패 항목 있음"
exit "${fail}"
