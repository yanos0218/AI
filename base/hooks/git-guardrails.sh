#!/usr/bin/env bash
# PreToolUse(Bash/PowerShell) 훅.
# 되돌리기 어려운 명령은 auto 모드에서도 반드시 사용자 확인 프롬프트를 띄우게 한다.
# CLAUDE.md의 "확인 후 진행" 목록을 문장이 아니라 실행 시점에 강제하는 장치.
# 차단(deny)이 아니라 확인(ask)이므로, 사용자가 승인하면 그대로 실행된다.
# 예외(Issue #325): 위험 문구가 실행되지 않는 heredoc 본문(python3에 넘기는 것, 문서 저장)에만 있으면
# 거절(deny)하고 Claude에게 전용 도구를 쓰라고 안내한다. 실행되지 않으므로 확인 없이 통과하는 일은 없다.
#
# 명령을 스크립트 파일로 감싸면(bash x.sh) 문자열 매칭이 뚫리는 우회가 실제
# 사고(Issue #71)로 확인돼, 그런 형태면 스크립트 내용까지 같이 검사한다
# (Issue #73). 한 단계만 열어본다 — 스크립트가 또 다른 스크립트를 감싸는
# 경우까지는 다루지 않는다.
#
# git push는 이미 사용자 확인(ask)을 띄우던 지점이라, 그 확인 전에 문서
# 갱신도 같이 상기시킨다(Issue #102). "HANDOFF/PROGRESS/CHANGELOG만"처럼
# 특정 파일을 못 박지 않는다 — 이번 세션에서 config-lifecycle.md·README.md처럼
# 나열에 없던 문서도 실제로 갱신이 필요했던 사례가 나와서, 대신 이번 push에
# 실제로 포함된 `.md` 파일 목록을 사실 그대로 보여주고 "이 밖에도 있을 수
# 있다"고만 알린다. 판단(그 밖에 뭘 더 봐야 하는지)은 훅이 못 하므로 여전히
# Claude가 그 순간 직접 한다.
#
# 모든 Bash 호출마다 도는 훅이라 판정은 bash 내장 기능([[ =~ ]], read)만으로 한다. 예전처럼 grep·sed를
# 20번 넘게 띄우면 Windows Git Bash가 느린 시각에 9.5초가 걸려 제한 시간(5초)을 넘겼고, 제한 시간을 넘긴
# 훅은 막지 못하는 오류로 처리돼 확인 창 없이 통과될 수 있었다(Issue #142, 2026-09-28). 하위 프로세스는
# git push일 때 문서 목록을 만드는 git 명령과, 확인 창을 띄우기 직전의 2차 판별(guard_text.py)뿐이다.
#
# 설정에서 onFailure "block"을 켰으므로(Issue #211) 이 스크립트가 시작 실패, 시간 초과, 종료 코드 0·2 이외로 끝나면
# 모든 Bash·PowerShell 명령이 막힌다. 시간 초과는 스크립트 안에서 못 잡아 막히는 대로 둔다. 그 밖의 예상 밖 종료
# (set -u의 미정의 변수 등, 종료 코드 1)는 EXIT 트랩이 잡아 전체 차단 대신 확인 창(ask)을 띄우고 종료 코드 0으로 끝낸다.
set -u
finished=0
on_exit() {
  [[ "${finished}" = 1 ]] && return
  printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"git-guardrails가 예상 밖 오류로 끝나 확인을 요청함. 되돌리기 어려운 명령이 아닌지 확인하세요."}}'
  exit 0
}
trap on_exit EXIT

IFS= read -r -d '' input || true
cmd_re='"command"[[:space:]]*:[[:space:]]*"[[:space:]]*'

script_path=""
# 명령 자리(문자열 처음, && ; | 뒤)의 bash·sh·source x.sh와 ./x.sh. bash 옵션(-x 등)과 따옴표를 허용한다(Issue #320)
at="(${cmd_re}|[\;\&\|][[:space:]]*)"
q="(\\\\\"|')?"
p='([^][&|;"'"'"'\\[:space:]]+\.sh)'
if [[ "${input}" =~ ${at}(bash|sh|source)[[:space:]]+(-[A-Za-z]+[[:space:]]+)*${q}${p} ]]; then
  script_path="${BASH_REMATCH[5]}"
elif [[ "${input}" =~ ${at}${q}(\./[^][\&\|\;\"\'\\[:space:]]+\.sh) ]]; then
  script_path="${BASH_REMATCH[3]}"
fi
# cd 폴더 && bash x.sh: 상대 경로가 여기 없으면 옮겨 간 폴더에서 찾는다
if [[ -n "${script_path}" && ! -f "${script_path}" && "${input}" =~ ${cmd_re}cd[[:space:]]+([^\&\;\"[:space:]]+) ]]; then
  script_path="${BASH_REMATCH[1]}/${script_path}"
fi

script_content=""
if [[ -n "${script_path}" && -f "${script_path}" ]]; then
  # 역슬래시로 이은 줄은 한 줄로 붙인다. CRLF 스크립트의 줄 끝 CR은 먼저 뗀다
  bs='\'
  while IFS= read -r line || [[ -n "${line}" ]]; do
    line="${line%$'\r'}"
    if [[ "${line}" == *"${bs}" ]]; then
      script_content+="${line%?} "
    else
      script_content+="${line}"$'\n'
    fi
  done < "${script_path}"
fi


s='[[:space:]]+'
# git과 하위 명령 사이에 낀 전역 옵션을 건너뛰는 접두 패턴(Issue #268).
#   값을 따로 받는 옵션(-C 경로, -c 키=값, --git-dir 경로 등)은 값 토큰까지, 그 밖의 -로 시작하는 토큰은 하나만 건너뛴다.
#   값은 JSON 안의 따옴표(\"...\"), 작은따옴표, 공백 없는 토큰 중 하나다.
gopt='(-C|-c|--git-dir|--work-tree|--namespace|--config-env|--super-prefix)'
gval='(\\"[^"]*\\"|'"'"'[^'"'"']*'"'"'|[^[:space:]]+)'
# 앞 경계(Issue #277): git이 다른 낱말의 끝(digit, legit, my_git)이면 명령이 아니므로 제외한다. 앞 글자가 영숫자·_가 아니거나 문자열 처음이어야 한다.
#   입력은 JSON이라 실제 줄바꿈·탭이 \n \r \t 두 글자로 들어온다. 그 바로 뒤의 git(여러 줄 명령의 둘째 줄)은 명령 자리이므로 허용한다.
gp="(^|[^[:alnum:]_]|\\\\[nrt])git(${s}${gopt}${s}${gval}|${s}-[^[:space:]]*)*${s}"

# 하위 명령 뒤에 다른 인자가 끼거나 긴 옵션(--delete 등)을 써도 판정하기 위한 장치(Issue #269).
# 하위 명령($1)이 나올 때마다 그 뒤 같은 명령 조각(; & | 줄바꿈 전까지)의 인자를 rest에 담고 판정 함수($2)를 부른다.
# 한 조각에 같은 하위 명령이 여러 번 나와도 모두 본다. 하나라도 참이면 0.
# 줄바꿈에서 끊지 않으면 윗줄의 rm -f와 아랫줄의 read -r이 rm -rf로 합쳐 읽힌다(Issue #325).
#   스크립트 내용의 줄바꿈은 실제 글자라 seg에서 제외한다. 명령(JSON)의 줄바꿈은 \n 두 글자라 jl로 그 앞까지만 남긴다.
#   jl은 줄 이음(역슬래시·백틱 뒤 줄바꿈)과 글자 그대로의 \n(JSON에서는 \\n)은 넘어간다. 따옴표 안의 실제 줄바꿈에서도 끊긴다.
#   일괄 치환(${var//a/b})은 bash 3.2에서 긴 입력에 수십 분이 걸려 쓰지 않는다.
seg=$'[^;&|\n]*'
# 1이면 줄바꿈에서 끊지 않는다(judge_loose)
loose=""
jl='^([^\\]|\\\\\\n|`\\n|\\[^n])*'
rest=""
# $1 = 명령 앞부분 패턴, $2 = 하위 명령(또는 명령 이름) 낱말, $3 = 판정 함수
sub_any() { scan_part "${input}" 1 "$@" || scan_part "${script_content}" 0 "$@"; }
# $1 = 볼 글, $2 = JSON이면 1, 나머지는 sub_any와 같음
scan_part() {
  local text="${1}" json="${2}" pre="${3}" sub="${4}" pred="${5}" m tail
  while [[ "${text}" =~ ${pre}${sub}(${seg}) ]]; do
    m="${BASH_REMATCH[0]}"
    rest="${m#*"${sub}"}"
    if [[ -z "${loose}" && "${json}" = 1 && "${rest}" =~ ${jl} ]]; then
      tail="${rest:${#BASH_REMATCH[0]}}"
      rest="${BASH_REMATCH[0]}"
      m="${m%"${tail}"}"
    fi
    "${pred}" && return 0
    text="${text#*"${m}"}"
  done
  return 1
}
git_sub_any() { sub_any "${gp}" "${1}" "${2}"; }
# 낱말 끝: 공백, 문자열 끝, JSON의 닫는 따옴표나 이스케이프
e='($|[[:space:]]|"|\\)'
# git이 아닌 명령의 앞 경계(term, confirm 같은 낱말의 끝은 제외)
wb='(^|[^[:alnum:]_-]|\\[nrt])'
ghp="${wb}gh(${s}(-R|--repo)(${s}|=)[^[:space:]]+)?${s}"
p_true()     { return 0; }
p_reset()    { [[ "${rest}" =~ ${s}--hard ]]; }
p_clean()    { [[ "${rest}" =~ ${s}(-[A-Za-z]*f|--force) ]]; }
p_checkout() {
  [[ "${rest}" =~ ${s}--(${s}|$) ]] && return 0
  [[ "${rest}" =~ ${s}\./?${e} ]] && return 0
  [[ "${rest}" =~ ${s}(-[A-Za-z]*f[A-Za-z]*|--force)${e} ]]
}
p_switch()   { [[ "${rest}" =~ ${s}(-[A-Za-z]*f[A-Za-z]*|--force|--discard-changes)${e} ]]; }
# 스테이징만 되돌리는 것(--staged, -S)은 작업 파일이 남으므로 제외
p_restore()  {
  [[ "${rest}" =~ ^${s} ]] || return 1
  [[ "${rest}" =~ ${s}(--staged|-S)${e} ]] || return 0
  [[ "${rest}" =~ ${s}(--worktree|-W)${e} ]]
}
p_stash()    { [[ "${rest}" =~ ^${s}(drop|clear)${e} ]]; }
p_tag()      { [[ "${rest}" =~ ${s}(-[A-Za-z]*d|--delete) ]]; }
# 강제 삭제(-D), 강제 이동·덮어쓰기(-f, -M, -C, --force)는 커밋을 잃을 수 있어 확인한다(Issue #325). -d·-m·-c와 조회는 통과
p_branch() {
  [[ "${rest}" =~ ${s}-[A-Za-z]*[DfMC] ]] && return 0
  [[ "${rest}" =~ ${s}--force${e} ]]
}
# rm은 재귀(-r, -R, --recursive)와 강제(-f, --force)가 순서·묶음과 상관없이 함께 있을 때
p_rm() {
  [[ "${rest}" =~ ^${s} ]] || return 1
  [[ "${rest}" =~ ${s}(-[A-Za-z]*[rR][A-Za-z]*|--recursive)${e} ]] && [[ "${rest}" =~ ${s}(-[A-Za-z]*f[A-Za-z]*|--force)${e} ]]
}
p_find()     { [[ "${rest}" =~ ${s}-delete${e} ]]; }
p_ri()       { [[ "${rest}" =~ ${s}-[Rr](e(c(u(r(s(e)?)?)?)?)?)?${e} ]]; }
p_api()      { [[ "${rest}" =~ (${s}-X|${s}--method)(${s}|=)?[\"\'\\]*[Dd][Ee][Ll][Ee][Tt][Ee] ]]; }
# 명령만 먼저 판정하고, 걸리는 것이 없을 때만 스크립트 내용까지 본다. 그래야 "스크립트 안에서 발견" 표시가
# 원인이 실제로 스크립트일 때만 붙는다(Issue #329).
judge() {
reason=""
# push 뒤 경계(Issue #277): push-to-checkout, pushall처럼 push로 시작하는 다른 낱말은 제외한다.
if [[ "${search_text}" =~ ${gp}push($|[^[:alnum:]_-]) ]]; then
  reason="git push -- 원격 저장소에 반영됩니다. force push라면 히스토리를 덮어씁니다."
  upstream="$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)"
  if [[ -n "${upstream}" ]]; then
    md_list="" base_changed=""
    while IFS= read -r f; do
      [[ "${f}" == *.md ]] && md_list="${md_list:+${md_list}, }${f}"
      [[ "${f}" == base/* ]] && base_changed=1
    done <<< "$(git diff "${upstream}..HEAD" --name-only 2>/dev/null || true)"
    if [[ -n "${md_list}" || -n "${base_changed}" ]]; then
      [[ -n "${md_list}" ]] || md_list="(.md 없음, base/만 변경)"
      reason="${reason} 확정된 사실이 관련 문서 전반에 반영됐는지 확인하세요(이번 push에 포함된 .md: ${md_list} -- 나열 안 된 다른 주제 문서에도 걸쳐 있을 수 있습니다)."
    fi
  fi
elif git_sub_any reset p_reset; then
  reason="git reset --hard -- 커밋 안 된 로컬 변경이 전부 사라집니다."
elif git_sub_any clean p_clean; then
  reason="git clean -f -- untracked 파일이 복구 불가능하게 삭제됩니다."
elif git_sub_any branch p_branch; then
  reason="git branch -D / -f / -M / -C -- 브랜치를 강제로 지우거나 옮기거나 덮어써서 커밋을 잃을 수 있습니다."
elif git_sub_any checkout p_checkout || git_sub_any restore p_restore || git_sub_any switch p_switch; then
  reason="git checkout / restore / switch -f -- 커밋 안 된 로컬 변경이 되돌려집니다."
elif git_sub_any stash p_stash; then
  reason="git stash drop / clear -- 보관해 둔 변경이 삭제됩니다."
elif git_sub_any tag p_tag; then
  reason="git tag -d -- 로컬 태그가 삭제됩니다(원격 태그는 별도로 지워야 함)."
elif [[ "${search_text}" == *--no-verify* ]]; then
  reason="--no-verify -- 커밋/푸시 훅(검증)을 건너뜁니다."
elif [[ "${search_text}" =~ npm${s}publish ]]; then
  reason="npm publish -- 패키지가 공개 레지스트리에 배포됩니다(사실상 되돌리기 불가)."
elif [[ "${search_text}" =~ gh${s}release${s}create ]]; then
  reason="gh release create -- GitHub Release가 공개로 생성됩니다."
elif [[ "${search_text}" =~ gh${s}repo${s}delete ]]; then
  reason="gh repo delete -- 저장소가 영구 삭제됩니다."
elif sub_any "${ghp}" "release${s}delete" p_true; then
  reason="gh release delete -- GitHub Release가 삭제됩니다."
elif sub_any "${ghp}" "pr${s}merge" p_true; then
  reason="gh pr merge -- 원격 브랜치에 병합됩니다."
elif sub_any "${ghp}" api p_api; then
  reason="gh api DELETE -- 원격의 대상이 삭제됩니다."
elif sub_any "${wb}" rm p_rm || sub_any "${wb}" Remove-Item p_ri || [[ "${search_text}" =~ Remove-Item[^\|]*-Recurse ]]; then
  reason="rm -rf / Remove-Item -Recurse -- 파일이 복구 불가능하게 삭제됩니다."
elif sub_any "${wb}" find p_find; then
  reason="find -delete -- 찾은 파일이 복구 불가능하게 삭제됩니다."
fi
}

# 파이썬 보조(guard_text.py)를 부를 준비. py와 here를 채우고, 파이썬이 없으면 1
py="" here=.
find_py() {
  local c
  [[ -n "${py}" ]] && return 0
  # Windows 스토어 별칭(WindowsApps)은 있어도 실행하면 실패해 그 경로만 돌려 본다(Issue #303)
  for c in python python3; do
    hash "${c}" 2>/dev/null || continue
    [[ "$(command -v "${c}")" == */WindowsApps/* ]] && ! "${c}" -c '' >/dev/null 2>&1 && continue
    py="${c}"; break
  done
  [[ "${0}" == */* ]] && here="${0%/*}"
  [[ -n "${py}" ]]
}

# 따옴표 안에서 줄을 바꾼 인자 뒤의 옵션은 줄바꿈에서 끊겨 안 보인다. 처음에 걸리는 것이 없을 때만
# 그 줄바꿈을 공백으로 바꿔 다시 판정한다(Issue #338). 파이썬은 따옴표가 있는 여러 줄 글에 아래 낱말이
# 있을 때만 띄운다. 파이썬이 없거나 실패하면 따옴표를 가리지 않고 줄바꿈을 무시해 판정한다(judge_loose).
# 조각을 잘라 보는 규칙(scan_part)은 모두 이 중 하나를 요구하므로, 그런 규칙을 더하면 여기에도 넣는다.
cut_words='(reset|clean|branch|checkout|restore|switch|stash|tag|api|delete|merge|rm|Remove-Item|find)'
# 확인 창이 더 뜨는 쪽으로만 틀린다. 일괄 치환은 쓰지 않고(위 seg 설명) 끊는 조건만 끈다
judge_loose() {
  local keep="${seg}"
  loose=1 seg='[^;&|]*'
  judge
  loose="" seg="${keep}"
}
judge_joined_input() {
  local joined original="${input}"
  [[ "${input}" == *'\n'* ]] && [[ "${input}" == *'\"'* || "${input}" == *"'"* ]] || return 0
  [[ "${input}" =~ ${wb}${cut_words}${e} ]] || return 0
  if ! { find_py && joined="$(printf '%s' "${input}" | "${py}" "${here}/guard_text.py" join 2>/dev/null)"; }; then
    judge_loose
    return 0
  fi
  [[ -n "${joined}" ]] || return 0
  input="${joined}"
  search_text="${input}"
  judge
  [[ -n "${reason}" ]] || input="${original}"
}
judge_joined_script() {
  local joined
  [[ "${script_content}" == *'"'* || "${script_content}" == *"'"* ]] || return 0
  [[ "${script_content}" =~ ${cut_words} ]] || return 0
  if ! { find_py && joined="$(printf '%s' "${script_content}" | "${py}" "${here}/guard_text.py" join-text 2>/dev/null)"; }; then
    judge_loose
    return 0
  fi
  [[ -n "${joined}" ]] || return 0
  script_content="${joined}"
  search_text="${input}
${script_content}"
  judge
}

full_script="${script_content}"
script_content="" from_script=""
search_text="${input}"
judge
[[ -n "${reason}" ]] || judge_joined_input
if [[ -z "${reason}" && -n "${full_script}" ]]; then
  script_content="${full_script}"
  search_text="${input}
${script_content}"
  judge
  [[ -n "${reason}" ]] || judge_joined_script
  from_script=1
fi

# 2차 판별: 실행되지 않는 본문을 지우고 다시 판정해 위험이 사라지면 거절한다.
# 파이썬이 없거나 실패하면 아래의 확인 창으로 간다. GUARD_SECOND는 다시 판정할 때 무한 반복을 막는다.
second_pass() {
  local stripped again
  [[ -z "${GUARD_SECOND:-}" && "${input}" == *"<<"* ]] || return 1
  find_py || return 1
  stripped="$(printf '%s' "${input}" | "${py}" "${here}/guard_text.py" 2>/dev/null)" || return 1
  [[ -n "${stripped}" ]] || return 1
  again="$(printf '%s' "${stripped}" | GUARD_SECOND=1 bash "${0}")" || return 1
  [[ -z "${again}" ]]
}

if [[ -n "${reason}" ]] && second_pass; then
  msg="git-guardrails: 위험 명령 문구가 실행되지 않는 본문(python3 또는 문서 저장)에만 있어 실행하지 않음. 파일을 만들거나 고치는 것이면 Write·Edit 도구로 대상 파일을 직접 고치고, 계산·분석 코드면 Write로 .py 파일을 만들어 실행할 것. 같은 명령을 다시 보내지 말 것."
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "${msg}"
elif [[ -n "${reason}" ]]; then
  via=""
  if [[ -n "${from_script}" ]]; then
    via="(스크립트 ${script_path} 안에서 발견) "
  fi
  msg="되돌리기 어려운 명령입니다 (git-guardrails). ${via}${reason}"
  msg="${msg//\\/\\\\}"
  msg="${msg//\"/\\\"}"
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "${msg}"
fi

finished=1
exit 0
