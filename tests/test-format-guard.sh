#!/usr/bin/env bash
# format-guard.sh·md-format-check.sh 시험(Issue #141). 명령 형태별로 훅 입력 JSON을 만들어 넣고 종료 코드를 대조한다.
#   bash tests/test-format-guard.sh
set -u
here="$(cd "$(dirname "${0}")/../base/hooks" && pwd)"   # 시험 대상 훅 폴더
tmp="$(mktemp -d)"
# Windows Git Bash의 /tmp는 가상 경로라 훅의 Windows 파이썬이 열지 못한다(Issue #275). cygpath가 있으면 C:/... 꼴로 바꾼다
if command -v cygpath >/dev/null 2>&1; then tmp="$(cygpath -m "${tmp}")"; fi
trap 'rm -rf "${tmp}"' EXIT
export CLAUDE_CONFIG_DIR="${tmp}/home"   # 통과 기록(format-guard.log)을 시험 폴더에 쓴다
mkdir -p "${CLAUDE_CONFIG_DIR}"
: > "${CLAUDE_CONFIG_DIR}/eumseum-all"   # 아래 .md 사례는 모든 .md를 검사하는 기기 설정으로 시험한다(기본값은 뒤에서 따로)
printf '%s\n' '## 결과' '' '- 수정 완료' '  - 시험 3건 통과함' > "${tmp}/good.md"
printf '%s\n' '## 결과' '' '- `a.sh`: 설명이 한 줄에 길게 붙어 있어 목록 줄바꿈 규칙을 어긴 경우' > "${tmp}/bad.md"
printf '%s\n' '## 결과' '' '- 버그를 수정했습니다' > "${tmp}/formal.md"
# 훅과 같은 순서로 파이썬을 고른다. Mac은 python 없이 python3만 있는 경우가 많다
if hash python 2>/dev/null; then PY=python; else PY=python3; fi
pass=0; fail=0

run() { # $1=기대 종료 코드 $2=설명 $3=훅(pre|post) $4=도구 이름 $5=명령 또는 파일 JSON 조각
  local want="${1}" name="${2}" hook="${3}" tool="${4}" payload="${5}" got
  local script="${here}/format-guard.sh"; [[ "${hook}" == post ]] && script="${here}/md-format-check.sh"
  got="$(PAYLOAD="${payload}" TOOL="${tool}" CWD="${RUN_CWD:-${tmp}}" HOOK="${hook}" "${PY}" - <<'PY' | env ${HOOK_LC:+"LC_ALL=${HOOK_LC}"} bash "${script}" 2>/dev/null; echo "${PIPESTATUS[1]}"
import json, os
p = os.environ['PAYLOAD']
ti = json.loads(p) if os.environ['HOOK'] == 'post' else {'command': p}
print(json.dumps({'tool_name': os.environ['TOOL'], 'tool_input': ti, 'cwd': os.environ['CWD']}), end='')
PY
)"
  if [[ "${got}" == "${want}" ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "실패: ${name} (기대 ${want}, 실제 ${got})"; fi
}

D="${tmp}"
run 0 '본문 파일 통과' pre Bash "gh issue comment 1 --body-file ${D}/good.md"
run 2 '본문 파일 목록 위반' pre Bash "gh issue comment 1 --body-file ${D}/bad.md"
run 2 '인라인 본문 위반' pre Bash 'gh issue create --title t --body "- x.sh 파일: 설명이 한 줄에 길게 이어 붙은 목록 항목 문장"'
run 2 '변수+cat 위반' pre Bash "D=\"${D}\"; gh issue close 1 --comment \"\$(cat \"\$D/bad.md\")\""
run 0 '변수+cat 통과' pre Bash "D=\"${D}\"; gh issue close 1 --comment \"\$(cat \"\$D/good.md\")\""
run 2 'pr -F 위반' pre Bash "gh pr create --title t -F ${D}/bad.md"
run 2 '릴리즈 노트 파일 위반' pre Bash "gh release create v1 --notes-file ${D}/bad.md"
run 2 '릴리즈 노트 문장형' pre Bash 'gh release create v1 --notes "- 버그를 수정했습니다"'
run 0 '릴리즈 노트 음슴체' pre Bash 'gh release create v1 --notes "- 버그 수정함"'
run 2 '이슈 본문 문장형' pre Bash "gh issue comment 1 --body-file ${D}/formal.md"
run 2 'env 접두 명령 위반(Issue #164 합친 뒤 검사 대상)' pre Bash 'env A=1 gh issue create --title t --body "- x.sh 파일: 설명이 한 줄에 길게 이어 붙은 목록 항목 문장"'
run 0 'echo 안의 gh 글은 통과' pre Bash 'echo "gh issue create --body - x.sh 파일: 설명이 한 줄에 길게 이어 붙은 목록"'
run 2 '커밋 -m 여러 개 위반' pre Bash 'git commit -m "feat: x" -m "- a.sh 파일: 설명이 한 줄에 길게 붙어 있는 경우를 막는다"'
run 0 '커밋 heredoc 통과' pre Bash "$(printf '%s\n' "git commit -q -F - <<'EOF'" 'feat(x): 제목' '' '- 수정' '  - 설명(괄호)과 "따옴표"' '' 'Refs #1' '' 'Co-Authored-By: A <a@b>' 'EOF')"
run 2 '커밋 heredoc 위반' pre Bash "$(printf '%s\n' "git commit -q -F - <<'EOF'" 'feat(x): 제목' '' '- `b.sh`: 설명이 한 줄에 길게 붙어 있는 경우를 막는다' 'EOF')"
run 2 '커밋 $(cat <<EOF) 위반' pre Bash "$(printf '%s\n' "git commit -m \"\$(cat <<'EOF'" 'feat(x): 제목' '' '- `c.sh`: 설명(괄호 포함)과 "따옴표"가 한 줄에 길게 붙음' 'EOF' ')"')"
run 0 '커밋 제목만' pre Bash 'git commit -m "fix: 제목만 있음"'
run 0 '커밋 문장형은 대상 아님' pre Bash 'git commit -m "fix: 제목" -m "설명 문장을 한다체로 썼다."'
run 0 '사용자 승인 통과' pre Bash "FORMAT_GUARD_SKIP=1 gh issue comment 1 --body-file ${D}/bad.md"
run 2 '본문 글 안의 SKIP 문구는 무시' pre Bash 'git commit -m "fix: x" -m "- a.sh 파일: FORMAT_GUARD_SKIP=1을 붙이면 통과한다는 설명이 길게 붙음"'
run 2 '같은 명령에서 만든 본문 파일 위반' pre Bash "$(printf '%s\n' "D=\"${D}/new\"; mkdir -p \"\$D\"; cat > \"\$D/n.md\" <<'EOF'" '- `n.sh`: 설명이 한 줄에 길게 붙어 있어 목록 줄바꿈 규칙을 어긴 경우' 'EOF' 'gh issue create --title t --body-file "$D/n.md"')"
run 0 '같은 명령에서 만든 본문 파일 통과' pre Bash "$(printf '%s\n' "D=\"${D}/new2\"; cat > \"\$D/n.md\" <<'EOF'" '- 수정함' '  - 설명' 'EOF' 'gh issue create --title t --body-file "$D/n.md"')"
run 0 'heredoc 데이터 안의 명령 글' pre Bash "$(printf '%s\n' "python - <<'EOF'" 'print("git commit -m \"x\" -m \"- a.sh 파일: 설명이 한 줄에 길게 붙어 있는 경우\"")' 'EOF')"
run 0 '문자열 안의 명령 글' pre Bash 'echo "gh issue comment 1 --body \"- a.sh 파일: 설명이 한 줄에 길게 붙어 있는 경우\""'
run 0 '꺼내지 못하면 통과' pre Bash 'gh issue comment 1 --body "$(make_body)"'
run 0 '대상 아닌 명령' pre Bash 'ls -la'
run 0 'gh 조회' pre Bash 'gh issue view 1 --comments'
run 0 '코드 블록 안은 제외' pre Bash "$(printf '%s\n' "git commit -q -F - <<'EOF'" 'feat: x' '' '```' '- a.sh: 코드 블록 안의 예시 줄이라 검사하지 않는다' '```' 'EOF')"
run 0 '인용 안 문장형은 제외' pre Bash 'gh issue comment 1 --body "- \"합니다\"라고 쓰지 않음"'
run 2 'PowerShell 본문 파일' pre PowerShell "gh issue comment 1 --body-file ${D}/bad.md"
run 2 '.md 편집 위반' post Edit "{\"file_path\": \"${D}/x.md\", \"old_string\": \"a\", \"new_string\": \"- \`a.sh\`: 설명이 한 줄에 길게 붙어 있는 목록 항목\"}"
run 0 '.md 쓰기 통과' post Write "{\"file_path\": \"${D}/x.md\", \"content\": \"# 제목\\n\\n- 항목\\n  - 설명\\n\"}"
run 0 '.md 아닌 파일' post Edit "{\"file_path\": \"${D}/x.txt\", \"old_string\": \"a\", \"new_string\": \"- \`a.sh\`: 설명이 한 줄에 길게 붙어 있는 목록 항목\"}"
run 0 '.md 문단은 줄바꿈 규칙 대상 아님' post Write "{\"file_path\": \"${D}/x.md\", \"content\": \"질문: 목록이 아닌 일반 문단은 줄바꿈 규칙 대상이 아니므로 검사하지 않음\\n\"}"
run 2 '.md 문단 문장형 위반(Issue #188)' post Write "{\"file_path\": \"${D}/x.md\", \"content\": \"# 제목\\n\\n이 문단은 문장형으로 끝난다.\\n\"}"
run 2 '.md 목록 문장형 위반' post Edit "{\"file_path\": \"${D}/x.md\", \"old_string\": \"a\", \"new_string\": \"- 설정을 고친다\"}"
run 2 '.md 표 셀 문장형 위반' post Edit "{\"file_path\": \"${D}/x.md\", \"old_string\": \"a\", \"new_string\": \"| 항목 | 값을 고친다 |\"}"
run 0 '.md 표 셀 음슴체 통과' post Edit "{\"file_path\": \"${D}/x.md\", \"old_string\": \"a\", \"new_string\": \"| 항목 | 값을 고침 |\"}"
run 0 '.md 음슴체 문단 통과' post Write "{\"file_path\": \"${D}/x.md\", \"content\": \"# 제목\\n\\n이 문단은 음슴체로 끝남\\n\"}"
run 0 '.md 코드 블록·백틱 안 문장형은 제외' post Write "{\"file_path\": \"${D}/x.md\", \"content\": \"예시는 \`했다\`처럼 씀\\n\\n\`\`\`\\n이 줄은 예시이다.\\n\`\`\`\\n\"}"
run 0 'rules 아래 지침 문서는 제외' post Write "{\"file_path\": \"${D}/rules/x.md\", \"content\": \"이 규칙은 명령형으로 쓴다.\\n\"}"
run 0 'claude-md-details 아래 지침 문서는 제외' post Write "{\"file_path\": \"${D}/claude-md-details/x.md\", \"content\": \"이 규칙은 명령형으로 쓴다.\\n\"}"
run 0 'CLAUDE.md는 제외' post Write "{\"file_path\": \"${D}/CLAUDE.md\", \"content\": \"이 지침은 명령형으로 쓴다.\\n\"}"
run 2 '.md 문장형 뒤 괄호(Issue #261)' post Write "{\"file_path\": \"${D}/x.md\", \"content\": \"# 제목\\n\\n한도가 있다(2026-09 기준). 그 뒤는 음슴체임\\n\"}"
run 2 '.md 문장형 뒤 대시(Issue #261)' post Write "{\"file_path\": \"${D}/x.md\", \"content\": \"# 제목\\n\\n경우는 사실상 하나다 — 직접 편집할 때\\n\"}"
run 2 '.md 목록 문장형 뒤 닫는 괄호(Issue #261)' post Edit "{\"file_path\": \"${D}/x.md\", \"old_string\": \"a\", \"new_string\": \"- 항목(막는다)\"}"
run 0 '.md 조사 마다는 문장형 아님(Issue #261)' post Write "{\"file_path\": \"${D}/x.md\", \"content\": \"| 항목 | 값 |\\n| --- | --- |\\n| timeout (잡마다) | 5분 |\\n\"}"
# Issue #264: 이슈 번호 뒤에 한글·영문이 붙으면 GitHub이 링크로 바꾸지 않는다
run 2 '번호 인접: 이슈 본문 조사' pre Bash 'gh issue comment 1 --body "- #242는 끝남"'
run 2 '번호 인접: 이슈 본문 괄호 앞 조사' pre Bash 'gh issue comment 1 --body "- 근거(#242의 댓글)"'
run 2 '번호 인접: 커밋 본문' pre Bash 'git commit -m "feat: x" -m "- #12abc 처리함"'
run 0 '번호 인접: 괄호·띄어쓰기·쉼표는 통과' pre Bash 'gh issue comment 1 --body "- (#242)는 끝남, #243 는 대기, #244, #245."'
run 0 '번호 인접: 링크 주소·앵커는 통과' pre Bash 'gh issue comment 1 --body "- [#242](https://github.com/o/r/issues/242)는 끝남, [표](a.md#0-자산)과 https://x.y/p#1a"'
run 0 '번호 인접: 백틱 속 색상 코드는 통과' pre Bash 'gh issue comment 1 --body "- 색은 `#1a2b3c`로 지정함"'
run 2 '번호 인접: .md 새 내용' post Write "{\"file_path\": \"${D}/x.md\", \"content\": \"# 제목\\n\\n- #242는 끝남\\n\"}"
run 0 '번호 인접: 지침 문서(CLAUDE.md)는 제외' post Write "{\"file_path\": \"${D}/CLAUDE.md\", \"content\": \"- #242는 끝남\\n\"}"
# 본문 파일 위치를 환경 변수·cd 뒤 상대 경로로 적어도 읽는다. 작업 폴더에 파일이 없는 상태로 시험한다
mkdir -p "${tmp}/other" "${tmp}/sub"
cp "${tmp}/bad.md" "${tmp}/sub/bad.md"
export FG_DIR="${tmp}"
unset FG_UNKNOWN
RUN_CWD="${tmp}/other"
run 2 '환경 변수 경로 위반' pre Bash 'gh issue comment 1 --body-file "$FG_DIR/bad.md"'
run 2 '환경 변수 중괄호 경로 위반' pre Bash 'gh issue comment 1 --body-file ${FG_DIR}/bad.md'
run 2 '환경 변수를 담은 변수 위반' pre Bash 'S=$FG_DIR/sub; gh issue comment 1 --body-file "$S/bad.md"'
run 0 '환경 변수 경로 통과' pre Bash 'gh issue comment 1 --body-file "$FG_DIR/good.md"'
run 2 'cd 뒤 상대 경로 위반' pre Bash "cd \"${D}\" && gh issue comment 1 --body-file bad.md"
run 2 'cd 환경 변수 뒤 상대 경로 위반' pre Bash 'cd "$FG_DIR"; cd sub && gh issue comment 1 --body-file bad.md'
run 2 'cd 뒤 커밋 -F 위반' pre Bash "cd ${D}/sub && git commit -F bad.md"
run 2 'cd 뒤 $(cat) 위반' pre Bash "cd ${D} && gh issue comment 1 --body \"\$(cat bad.md)\""
run 0 'cd 뒤 상대 경로 통과' pre Bash "cd ${D} && gh issue comment 1 --body-file good.md"
run 0 '모르는 변수는 통과' pre Bash 'gh issue comment 1 --body-file "$FG_UNKNOWN/bad.md"'
run 0 '하위 셸의 cd는 남지 않음' pre Bash "(cd ${D}); gh issue comment 1 --body-file bad.md"
RUN_CWD="${tmp}"
run 0 '모르는 폴더로 cd하면 작업 폴더 파일을 읽지 않음' pre Bash 'cd "$FG_UNKNOWN" && gh issue comment 1 --body-file bad.md'
unset RUN_CWD
# Issue #324: 묶은 짧은 옵션과 붙여 쓴 값
for o in '-am' '-sam' '--message='; do
  run 2 "커밋 ${o} 본문 위반" pre Bash "git commit ${o} \"feat: x\" -m \"- a.sh 파일: 설명이 한 줄에 길게 붙어 있는 경우를 막는다\""
done
run 2 '커밋 -am 하나에 담은 본문 위반' pre Bash "$(printf 'git commit -am "feat: x\n\n- a.sh 파일: 설명이 한 줄에 길게 붙어 있는 경우를 막는다"')"
run 2 '커밋 -m 붙여 쓴 값 위반' pre Bash 'git commit -m"feat: x" -m"- a.sh 파일: 설명이 한 줄에 길게 붙어 있는 경우를 막는다"'
run 0 '커밋 -am 정상 본문 통과' pre Bash 'git commit -am "feat: x" -m "- 수정함"'
# Issue #270: git과 commit 사이에 전역 옵션이 껴도 커밋 본문을 검사한다
BADBODY='- a.sh 파일: 설명이 한 줄에 길게 붙어 있는 경우를 막는다'
run 2 'git -C 경로 commit 위반' pre Bash "git -C /tmp/x commit -m \"feat: x\" -m \"${BADBODY}\""
run 2 'git -C 큰따옴표 공백 경로 commit 위반' pre Bash "git -C \"/tmp/my x\" commit -m \"feat: x\" -m \"${BADBODY}\""
run 2 'git -C 작은따옴표 공백 경로 commit 위반' pre Bash "git -C '/tmp/my x' commit -m \"feat: x\" -m \"${BADBODY}\""
run 2 'git -c 키=값 commit 위반' pre Bash "git -c user.name=a commit -m \"feat: x\" -m \"${BADBODY}\""
run 2 'git --no-pager commit 위반' pre Bash "git --no-pager commit -m \"feat: x\" -m \"${BADBODY}\""
run 2 'git 옵션 여러 개 commit 위반' pre Bash "git -C /tmp/x -c a=b --no-pager commit -m \"feat: x\" -m \"${BADBODY}\""
run 0 'git -c 키=값 commit 정상 본문' pre Bash 'git -c user.name=a commit -m "fix: 제목" -m "- 수정" -m "  - 설명(괄호)"'
run 0 'git -C 공백 경로 commit 정상 본문' pre Bash 'git -C "/tmp/my x" commit -m "fix: 제목만 있음"'
run 0 'git -c 키=값 status는 대상 아님' pre Bash "git -c user.name=a status \"${BADBODY}\""
run 0 'git 옵션 낀 commit 글이 heredoc 데이터 안에 있으면 통과' pre Bash "$(printf '%s\n' "python - <<'EOF'" "print('git -c a=b commit -m x -m \"${BADBODY}\"')" 'EOF')"
mkdir -p "${tmp}/off/.claude"&& : > "${tmp}/off/.claude/no-eumseum-check"
RUN_CWD="${tmp}/off" run 0 '.claude/no-eumseum-check가 있으면 문장형 검사 끔' post Write "{\"file_path\": \"${tmp}/off/x.md\", \"content\": \"이 문단은 문장형으로 끝난다.\\n\"}"
# Issue #349: Edit·MultiEdit 조각이 저장된 파일의 코드 블록 안이면 그 줄은 검사하지 않는다(Write와 같은 판정)
# 파일은 이미 저장된 상태(PostToolUse)라 조각이 파일 안에 있어야 한다. 아래 파일의 코드 블록은 3~6줄
FENCE="${tmp}/fence.md"
printf '%s\n' '# 노트' '' '```text' '- 코드 안 문장을 고쳤다.' '- `b.sh`: 코드 안 크램 예시를 이어서 쓴 문장' '```' '' '- 밖의 문장도 고쳤다.' > "${FENCE}"
run 0 '코드 블록 안 문장형 줄 Edit는 통과(Issue #349)' post Edit "{\"file_path\": \"${FENCE}\", \"old_string\": \"x\", \"new_string\": \"- 코드 안 문장을 고쳤다.\"}"
run 0 '코드 블록 안 크램 줄 Edit는 통과(Issue #349)' post Edit "{\"file_path\": \"${FENCE}\", \"old_string\": \"x\", \"new_string\": \"- \`b.sh\`: 코드 안 크램 예시를 이어서 쓴 문장\"}"
run 0 '코드 블록 안 줄 MultiEdit는 통과(Issue #349)' post MultiEdit "{\"file_path\": \"${FENCE}\", \"edits\": [{\"old_string\": \"x\", \"new_string\": \"- 코드 안 문장을 고쳤다.\"}]}"
run 2 '코드 블록 밖 문장형 줄 Edit는 계속 검출(Issue #349)' post Edit "{\"file_path\": \"${FENCE}\", \"old_string\": \"x\", \"new_string\": \"- 밖의 문장도 고쳤다.\"}"
run 2 'MultiEdit에서 코드 안 조각과 밖 위반 조각이 섞이면 밖만 검출(Issue #349)' post MultiEdit "{\"file_path\": \"${FENCE}\", \"edits\": [{\"old_string\": \"x\", \"new_string\": \"- 코드 안 문장을 고쳤다.\"}, {\"old_string\": \"y\", \"new_string\": \"- 밖의 문장도 고쳤다.\"}]}"
printf '%s\n' '```text' '- 같은 문장을 고쳤다.' '```' '' '- 같은 문장을 고쳤다.' > "${tmp}/twice.md"
run 0 '조각이 파일에 두 곳이고 한 곳이 코드 안이면 막지 않음(Issue #349)' post Edit "{\"file_path\": \"${tmp}/twice.md\", \"old_string\": \"x\", \"new_string\": \"- 같은 문장을 고쳤다.\"}"
run 2 '파일에서 조각을 못 찾으면 기존처럼 검사(Issue #349)' post Edit "{\"file_path\": \"${FENCE}\", \"old_string\": \"x\", \"new_string\": \"- 파일에 없는 문장을 쓴다\"}"

# Issue #326: 기기 설정이 없으면 릴리즈 노트만 문장형을 본다
rm "${CLAUDE_CONFIG_DIR}/eumseum-all"
SENT='"content": "이 문단은 문장형으로 끝난다.\n"'
run 0 '기본값: 일반 .md 문장형 통과' post Write "{\"file_path\": \"${D}/x.md\", ${SENT}}"
run 2 '기본값: release-notes 폴더는 검사' post Write "{\"file_path\": \"${D}/release-notes/v1.md\", ${SENT}}"
run 2 '기본값: RELEASE_NOTES.md는 검사' post Write "{\"file_path\": \"${D}/RELEASE_NOTES.md\", ${SENT}}"
mkdir -p "${tmp}/all/.claude" && : > "${tmp}/all/.claude/eumseum-all"
RUN_CWD="${tmp}/all" run 2 '저장소 .claude/eumseum-all이 있으면 모든 .md 검사' post Write "{\"file_path\": \"${tmp}/all/x.md\", ${SENT}}"
: > "${CLAUDE_CONFIG_DIR}/eumseum-all"

# Issue #306: LC_ALL이 C·POSIX·없는 로캘이어도 한글 작업 폴더에서 검사한다(Linux의 파이썬 3.6에서만 수정 전 실패)
mkdir -p "${tmp}/한글"
for lc in C POSIX xx_XX.UTF-8; do
  HOOK_LC="${lc}" RUN_CWD="${tmp}/한글" run 2 "LC_ALL=${lc} 한글 폴더 .md 위반" post Write "{\"file_path\": \"${D}/x.md\", \"content\": \"- 설정을 고친다\\n\"}"
  HOOK_LC="${lc}" RUN_CWD="${tmp}/한글" run 2 "LC_ALL=${lc} 한글 폴더 커밋 본문 위반" pre Bash "git commit -m \"feat: x\" -m \"${BADBODY}\""
done

echo "통과 ${pass} / 실패 ${fail}"
[[ -f "${CLAUDE_CONFIG_DIR}/format-guard.log" ]] && { echo "통과 기록:"; cut -f2 "${CLAUDE_CONFIG_DIR}/format-guard.log"; }
[[ "${fail}" -eq 0 ]]
