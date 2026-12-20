#!/usr/bin/env bash
# 바뀐 파일 목록(표준입력, 한 줄에 하나)을 보고 CI의 설치·훅 시험이 필요한지 한 낱말로 출력한다(Issue #325).
#   skip: 바뀐 것이 docs/ 아래와 저장소 루트의 .md뿐
#   run : 그 밖의 파일이 하나라도 있거나 목록이 비어 있음(판단할 수 없으면 실행)
# 문서 검사(lint 작업)는 이 결과와 상관없이 항상 돈다.
set -u
count=0
while IFS= read -r f || [[ -n "${f}" ]]; do
  [[ -n "${f}" ]] || continue
  count=$((count + 1))
  case "${f}" in
    docs/*) ;;
    */*) echo run; exit 0 ;;
    *.md) ;;
    *) echo run; exit 0 ;;
  esac
done
if [[ "${count}" = 0 ]]; then echo run; else echo skip; fi
