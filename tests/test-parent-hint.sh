#!/usr/bin/env bash
# parent-hint 훅 초안 시험(Issue #355). 사용법: bash tests/test-parent-hint.sh
set -u
here="$(cd "$(dirname "${0}")/.." && pwd)"
hook="${here}/drafts/hooks/parent-hint.sh"
if hash python 2>/dev/null; then PY=python; else PY=python3; fi
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
export CLAUDE_CONFIG_DIR="${T}/cfg"; mkdir -p "${CLAUDE_CONFIG_DIR}" # 깨진 JSON 사례가 실제 hook-errors.log를 오염시키지 않게 격리(Issue #225)
printf '## 배경\n\n- #12 조사에서 나온 작업\n' > "${T}/with-ref.md"
printf '## 배경\n\n- 참조 없는 본문\n' > "${T}/no-ref.md"
printf '## 배경\n\n- 자기 번호 #361 만 적음\n' > "${T}/self-ref.md"
export PH_BODY_DIR="${T}"
pass=0; fail=0
mk() { # 명령 출력 -> PostToolUse 입력 JSON(tool_response는 stdout 딕셔너리)
  "${PY}" -c 'import json,sys; print(json.dumps({"tool_input":{"command":sys.argv[1]},"tool_response":{"stdout":sys.argv[2]}}))' "${1}" "${2}"
}
check() { # 이름 입력JSON 기대(hit|none)
  local out; out="$(printf '%s' "${2}" | bash "${hook}")"
  local got=none; case "${out}" in *additionalContext*) got=hit;; esac
  if [ "${got}" = "${3}" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "실패: ${1} (기대 ${3}, 결과 ${got})"; fi
}
URL='https://github.com/o/r/issues/361'
check 부모없음_본문파일참조   "$(mk "gh issue create --title t --label task --body-file ${T}/with-ref.md" "${URL}")" hit
check 부모있음               "$(mk "gh issue create --parent 12 --title t --body-file ${T}/with-ref.md" "${URL}")" none
check 부모등호               "$(mk "gh issue create --parent=12 --title t --body-file ${T}/with-ref.md" "${URL}")" none
check 부모없음_참조없음       "$(mk "gh issue create --title t --body-file ${T}/no-ref.md" "${URL}")" none
check 자기번호만             "$(mk "gh issue create --title t --body-file ${T}/self-ref.md" "${URL}")" none
check 인라인본문참조          "$(mk 'gh issue create --title t --body "원본 #12 에서 파생"' "${URL}")" hit
check heredoc본문참조        "$(mk "gh issue create --title t --body \"\$(cat <<'EOF'
- #12 에서 나온 작업
EOF
)\"" "${URL}")" hit
check 제목에_parent_글        "$(mk "gh issue create --title '--parent 누락' --body-file ${T}/with-ref.md" "${URL}")" hit
check 본문안_parent_글        "$(mk "gh issue create --title t --body '--parent 를 빼먹음 #12'" "${URL}")" hit
check 조사라벨               "$(mk "gh issue create --title t --label research --body-file ${T}/with-ref.md" "${URL}")" none
check 조사라벨_짧은형        "$(mk "gh issue create --title t -l research --body-file ${T}/with-ref.md" "${URL}")" none
check 조사라벨_등호_여러개    "$(mk "gh issue create --title t --label=task,research --body-file ${T}/with-ref.md" "${URL}")" none
check 조사라벨_따옴표        "$(mk "gh issue create --title t --label 'bug,research' --body-file ${T}/with-ref.md" "${URL}")" none
check 다른라벨               "$(mk "gh issue create --title t --label task --label bug --body-file ${T}/with-ref.md" "${URL}")" hit
check 본문안_조사라벨_글      "$(mk "gh issue create --title t --label task --body '--label research 를 쓰지 않음 #12'" "${URL}")" hit
check 제목에_조사라벨_글      "$(mk "gh issue create --title 'research -l research' --label task --body-file ${T}/with-ref.md" "${URL}")" hit
check 같은줄_다른명령_참조    "$(mk "gh issue create --title t --body ok && gh issue comment 5 --body '#12 참고'" "${URL}")" none
check 같은줄_따옴표_글_참조   "$(mk "gh issue create --title t --body ok; claude -p \"gh issue create --body '#12'\"" "${URL}")" none
check 같은줄_다른명령_parent  "$(mk "gh issue edit 3 --parent 5; gh issue create --title t --body-file ${T}/with-ref.md" "${URL}")" hit
check 앞명령_뒤_create_참조    "$(mk "echo ok; gh issue create --title t --body '#12 에서 파생'" "${URL}")" hit
check 뒤에_리다이렉트_파이프   "$(mk "gh issue create --title t --body-file ${T}/with-ref.md 2>&1 | tail -1" "${URL}")" hit
check 둘째create만_부모없음    "$(mk "gh issue create --parent 5 --title a --body '#12'; gh issue create --title b --body '#12'" "${URL}")" hit
check 댓글명령             "$(mk "gh issue comment 12 --body-file ${T}/with-ref.md" '')" none
check 이슈조회               "$(mk "gh issue view 12" '')" none
check echo안의_create        "$(mk "echo gh issue create --body-file ${T}/with-ref.md" '')" none
check 파일없음_참조없음       "$(mk "gh issue create --title t --body-file ${T}/없음.md" "${URL}")" none
check 응답이_문자열          "$(printf '{"tool_input":{"command":"gh issue create --title t --body-file %s"},"tool_response":"%s"}' "${T}/with-ref.md" "${URL}")" hit
check 응답없음               "$(printf '{"tool_input":{"command":"gh issue create --title t --body-file %s"}}' "${T}/with-ref.md")" hit
check 깨진JSON              '{"tool_input":{"command":"gh issue create' none
check 빈입력                 '' none
check 변수경로               "$(mk "S=${T}; gh issue create --title t --body-file \$S/with-ref.md" "${URL}")" hit
check 변수경로_따옴표_중괄호  "$(mk "S=\"${T}\" && gh issue create --title t --body-file \"\${S}/with-ref.md\"" "${URL}")" hit
check 변수가_변수를_참조      "$(mk "A=${T}; B=\$A; gh issue create --title t -F \$B/with-ref.md" "${URL}")" hit
check url치환_안의_변수경로   "$(mk "S=${T}; url=\$(gh issue create --title t --body-file \$S/with-ref.md | tail -1); echo \$url" "${URL}")" hit
check 환경변수경로           "$(mk 'gh issue create --title t --body-file $PH_BODY_DIR/with-ref.md' "${URL}")" hit
check 모르는변수             "$(mk 'gh issue create --title t --body-file $PH_NO_SUCH/with-ref.md' "${URL}")" none
check 작은따옴표는_안_풂      "$(mk "S=${T}; gh issue create --title t --body-file '\$S/with-ref.md'" "${URL}")" none
check 뒤에서_정한_변수        "$(mk "gh issue create --title t --body-file \$PH_LATE/with-ref.md; PH_LATE=${T}" "${URL}")" none
check 변수경로_참조없음       "$(mk "S=${T}; gh issue create --title t --body-file \$S/no-ref.md" "${URL}")" none
mkps() { # PowerShell 도구 입력
  "${PY}" -c 'import json,sys; print(json.dumps({"tool_name":"PowerShell","tool_input":{"command":sys.argv[1]},"tool_response":{"stdout":sys.argv[2]}}))' "${1}" "${URL}"
}
# Windows 파이썬이 읽을 수 있는 경로(백슬래시 사례용)
W="${T}"; hash cygpath 2>/dev/null && W="$(cygpath -w "${T}")"
check ps_인라인본문          "$(mkps "gh issue create --title t --body '#12 에서 파생'")" hit
check ps_변수경로            "$(mkps "\$S = \"${W}\"; gh issue create --title t --body-file \"\$S/with-ref.md\"")" hit
check ps_환경변수경로        "$(mkps 'gh issue create --title t --body-file "$env:PH_BODY_DIR/with-ref.md"')" hit
check ps_대입_앞의_gh        "$(mkps "\$url = gh issue create --title t --body-file \"${W}/with-ref.md\"")" hit
check ps_호출연산자          "$(mkps "& gh issue create --title t --body '#12'")" hit
check ps_백틱줄잇기          "$(mkps "gh issue create --title t \`
  --body '#12'")" hit
check ps_here_string         "$(mkps "gh issue create --title t --body @'
- #12 에서 나온 작업 (작은따옴표 ' 하나)
'@")" hit
check ps_here_string_변수     "$(mkps "\$b = @\"
- #12 에서 나온 작업
\"@
gh issue create --title t --body \$b")" hit
check ps_부모있음            "$(mkps "gh issue create --parent 5 --title t --body '#12'")" none
check ps_조사라벨            "$(mkps "gh issue create --label research --title t --body '#12'")" none
check ps_here_string_안의_명령 "$(mkps "\$x = @'
gh issue create --body '#12'
'@")" none
check ps_모르는변수          "$(mkps 'gh issue create --title t --body-file "$PH_NO_SUCH/with-ref.md"')" none
check ps_참조없음            "$(mkps "gh issue create --title t --body-file \"${W}/no-ref.md\"")" none
# 안내문에 이슈 번호와 연결 명령이 들어가는지
out="$(mk "gh issue create --title t --body-file ${T}/with-ref.md" "${URL}" | bash "${hook}")"
case "${out}" in
  *"#361"*"#12"*"--add-sub-issue 361"*) pass=$((pass+1));;
  *) fail=$((fail+1)); echo "실패: 안내문에 번호·연결 명령이 없음 (${out})";;
esac
echo "통과 ${pass}건, 실패 ${fail}건"
[ "${fail}" -eq 0 ]
