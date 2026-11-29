#!/usr/bin/env bash
# 도구·스킬 스크립트의 파이썬 선택 시험(Issue #255). Windows의 python3는 실행하면 "Python"만 찍고 종료 코드 49로 끝나는
# Microsoft Store 별칭일 수 있어, 이름만 보고 고르면 도구가 실패한다.
#   bash tests/test-python-pick.sh
# 1) 이름만 보고 python3를 고르는 줄이 남아 있지 않은지 정적으로 확인한다.
# 2) 가짜 별칭 python3(종료 코드 49)을 PATH 앞에 두고 도구를 실제로 돌려 진짜 python으로 넘어가는지 확인한다.
set -u
cd "$(dirname "${0}")/.." || exit 1
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp}"' EXIT
pass=0; fail=0
ok() { pass=$((pass + 1)); }
ng() { fail=$((fail + 1)); echo "실패: ${1}"; }

# 1) 정적 확인: 이름 순서만 믿는 선택을 금지한다(이 파일은 패턴을 조각으로 만들어 스스로 걸리지 않게 한다)
bare="command -v python3 |""| command -v python"
hits="$(grep -rIn --exclude=test-python-pick.sh --exclude-dir=.git --exclude-dir=node_modules -F -e "${bare}" tools tests base drafts .claude 2>/dev/null)"
if [[ -z "${hits}" ]]; then ok; else ng "이름만 보고 python3를 고르는 줄이 남음"; echo "${hits}"; fi

# 2) 동작 확인: 진짜 python을 찾고, 가짜 별칭을 앞에 둔다
real=""
for c in python3 python; do
  p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { real="${p}"; break; }
done
if [[ -z "${real}" ]]; then echo "미검증: 실행되는 python이 없음"; exit 0; fi
mkdir -p "${tmp}/alias"
printf '#!/usr/bin/env bash\necho -n Python\nexit 49\n' > "${tmp}/alias/python3"
printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "${real}" > "${tmp}/alias/python"
chmod +x "${tmp}/alias/python3" "${tmp}/alias/python"
[[ "$(PATH="${tmp}/alias:${PATH}" command -v python3)" == "${tmp}/alias/python3" ]] || { echo "미검증: 가짜 별칭이 PATH 앞에 오지 않음"; exit 0; }

printf '## 제목\n\n- 항목\n  - 설명\n' > "${tmp}/clean.md"
out="$(PATH="${tmp}/alias:${PATH}" bash tools/check-cram.sh "${tmp}/clean.md" 2>&1)"; rc=$?
if [[ "${rc}" -eq 0 && "${out}" != *"Python"* ]]; then ok; else ng "check-cram.sh가 가짜 별칭 python3에 걸림(종료 코드 ${rc}) ${out}"; fi

out="$(PATH="${tmp}/alias:${PATH}" bash tools/check-docs.sh 2>&1)"
if [[ "${out}" != *"skip doc-sync"* && "${out}" == *"doc-sync"* ]]; then ok; else ng "check-docs.sh가 doc-sync 검사를 건너뜀(가짜 별칭 python3에 걸림) $(printf '%s' "${out}" | tail -3)"; fi

# 3) 훅: 가짜 별칭이 python 자리에 있고 python3만 실행되면 python3로 넘어간다(Issue #303).
# 훅은 경로에 WindowsApps가 있을 때만 실행해 확인하므로 같은 이름의 폴더에 둔다.
apps="${tmp}/hook/WindowsApps"; mkdir -p "${apps}" "${tmp}/config"
printf '#!/usr/bin/env bash\necho -n Python\nexit 49\n' > "${apps}/python"
printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "${real}" > "${apps}/python3"
chmod +x "${apps}/python" "${apps}/python3"
hook() { # 훅 파일 이름, 입력 JSON. 결과는 out, rc
  out="$(printf '%s' "${2}" | CLAUDE_CONFIG_DIR="${tmp}/config" PATH="${apps}:${PATH}" bash "base/hooks/${1}" 2>"${tmp}/err")"; rc=$?
}
hook verifier-guard.sh '{"tool_name":"Bash","tool_input":{"command":"ls"}}'
if [[ "${rc}" -eq 0 && -z "${out}" ]]; then ok; else ng "verifier-guard가 가짜 python에서 읽기 명령을 통과시키지 않음(${rc}) ${out}"; fi
hook verifier-guard.sh '{"tool_name":"Bash","tool_input":{"command":"rm -rf build"}}'
if [[ "${out}" == *deny* ]]; then ok; else ng "verifier-guard가 가짜 python에서 삭제를 막지 않음(${rc}) ${out}"; fi
hook format-guard.sh '{"tool_name":"Bash","tool_input":{"command":"git commit -m t -m \"- 시험으로 #268을 붙여 씀\""}}'
if [[ "${rc}" -eq 2 ]]; then ok; else ng "format-guard가 가짜 python에서 검사를 못 함(${rc}) ${out}"; fi
hook statusline.sh '{"model":{"display_name":"Test"},"workspace":{"current_dir":"."},"context_window":{"used_percentage":5},"cost":{"total_cost_usd":0.01}}'
if [[ "${out}" == *"[Test]"* ]]; then ok; else ng "statusline이 가짜 python에서 모델명을 못 냄(${rc}) ${out}"; fi
# 4) 훅: 실행되는 파이썬이 하나도 없으면 형식 검사 훅은 막지 않고, 건너뛴 사실을 Claude와 사용자에게 알린다(Issue #305).
printf '#!/usr/bin/env bash\necho -n Python\nexit 49\n' > "${apps}/python3"
notice() { # 훅 파일 이름, 이벤트 이름, 입력 JSON
  hook "${1}" "${3}"
  if [[ "${rc}" -eq 0 ]] && printf '%s' "${out}" | "${real}" -c '
import json,sys
d=json.loads(sys.stdin.buffer.read().decode("utf-8"))
h=d["hookSpecificOutput"]
assert h["hookEventName"]==sys.argv[1] and "permissionDecision" not in h
assert "Python" in h["additionalContext"] and "Python" in d["systemMessage"]' "${2}" 2>/dev/null; then ok; else ng "${1}이 파이썬 없음을 알리지 않음(${rc}) ${out}"; fi
}
notice format-guard.sh PreToolUse '{"tool_name":"Bash","tool_input":{"command":"git commit -m t -m \"- 시험으로 #268을 붙여 씀\""}}'
notice md-format-check.sh PostToolUse '{"tool_name":"Write","tool_input":{"file_path":"a.md","content":"- 시험"}}'
# 대상이 아닌 입력에는 알림도 없다
hook format-guard.sh '{"tool_name":"Bash","tool_input":{"command":"ls"}}'
if [[ "${rc}" -eq 0 && -z "${out}" ]]; then ok; else ng "format-guard가 대상 아닌 명령에 출력함(${rc}) ${out}"; fi
hook md-format-check.sh '{"tool_name":"Write","tool_input":{"file_path":"a.txt","content":"x"}}'
if [[ "${rc}" -eq 0 && -z "${out}" ]]; then ok; else ng "md-format-check가 대상 아닌 파일에 출력함(${rc}) ${out}"; fi
# 정적 확인: 파이썬을 부르는 훅은 모두 같은 확인을 거친다
missing=""
for f in base/hooks/*.sh; do
  grep -q 'for c in python python3' "${f}" && continue
  grep -qE 'hash python|command -v python' "${f}" && missing="${missing} ${f}"
done
if [[ -z "${missing}" ]]; then ok; else ng "실행 확인 없이 파이썬을 고르는 훅:${missing}"; fi

echo "통과 ${pass} / 실패 ${fail}"
[[ "${fail}" -eq 0 ]]
