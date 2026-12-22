#!/usr/bin/env bash
# 목록 줄바꿈 규칙(base/rules/docs-format.md) 위반 — "라벨: 흐르는 문장" /
# "라벨 — 흐르는 문장" 크램을 기계적으로 찾는다. 표 줄은 셀·<br> 조각 단위로 본다. 정규식 휴리스틱이라 오탐이
# 있을 수 있다 — 진짜 크램이면 고치고, 나열·필드-값 등 예외면
# `--add-exception`으로 예외 목록에 올린다(Issue #99).
#
# 사용법
#   tools/check-cram.sh --staged          # git 스테이징된 .md diff의 추가된 줄만 검사
#   tools/check-cram.sh <file...>         # 파일 전체를 검사(GitHub 댓글/이슈 본문 등
#                                          #   git이 관리하지 않는 텍스트를 커밋 전 확인할 때)
#   tools/check-cram.sh --add-exception <file> <line-number>
#                                          # 그 줄을 예외 목록에 등록(오탐 확정 시)
set -u
# 저장소 루트로 cd하기 전에 호출한 폴더를 기억한다. 상대 경로 인자는 그 폴더 기준이다(Issue #350)
CALLER_PWD="$(pwd)"
cd "$(dirname "${0}")/.." || exit 1

# 호출한 폴더 기준 상대 경로를 읽을 수 있는 경로로 바꾼다(절대 경로·Windows 드라이브 경로는 그대로)
resolve() {
  case "$1" in
    /* | [A-Za-z]:[\\/]*) printf '%s' "$1" ;;
    *) printf '%s/%s' "${CALLER_PWD}" "$1" ;;
  esac
}

# python3·python 중 실제로 실행되는 것을 고른다(Windows 스토어 별칭 python3는 이름만 있고 실행하면 실패, Issue #255)
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
EXCEPTIONS_FILE=".claude/cram-exceptions.txt"

if [[ "${1:-}" == "--add-exception" ]]; then
  file="${2:?파일 경로 필요}"
  lineno="${3:?줄 번호 필요}"
  src="$(resolve "${file}")"
  if [[ ! -r "${src}" ]]; then
    echo "파일을 읽을 수 없음: ${file}" >&2
    exit 2
  fi
  line="$(sed -n "${lineno}p" "${src}")"
  trimmed="$(printf '%s' "${line}" | sed -E 's/^[[:space:]]+|[[:space:]]+$//g')"
  if [[ -z "${trimmed}" ]]; then
    echo "그 줄이 비어있거나 파일/줄 번호가 잘못됨" >&2
    exit 1
  fi
  printf '%s\n' "${trimmed}" >> "${EXCEPTIONS_FILE}"
  echo "예외 등록: ${file}:${lineno}"
  exit 0
fi

# 입력은 "경로<TAB>줄번호<TAB>내용" 한 줄씩. python -로 heredoc을 넘기면 그 heredoc
# 자체가 프로그램 소스로 stdin을 다 써버려 실제 데이터를 못 읽으므로, 별도 .py 파일로 둔다.
detect() {
  PYTHONIOENCODING=utf-8 "${PY}" base/hooks/check-cram.py "${EXCEPTIONS_FILE}"   # 전역 형식 검사 훅(format_check.py)과 같은 판정기를 쓰려고 base/hooks에 둠(Issue #141)
}

if [[ "${1:-}" == "--staged" ]]; then
  # test-fixtures는 검사 대상이 아니라 검사 스크립트 자체의 시험 데이터라 제외
  files="$(git diff --cached --name-only --diff-filter=ACM -- '*.md' ':!tests/test-fixtures/*' 2>/dev/null || true)"
  if [[ -z "${files}" ]]; then
    exit 0
  fi
  tmp="$(mktemp)"
  trap 'rm -f "${tmp}"' EXIT
  while IFS= read -r f; do
    [[ -z "${f}" ]] && continue
    # 어떤 줄이 새로 추가됐는지(코드펜스 상태는 파일 전체를 봐야 정확하므로,
    # 스테이징된 전체 내용에 "추가됨" 표시만 얹어서 넘긴다)
    added_lines="$(git diff --cached --unified=0 -- "${f}" | awk '
      /^@@/ { match($0, /\+[0-9]+(,[0-9]+)?/); spec=substr($0, RSTART+1, RLENGTH-1); split(spec, a, ","); start=a[1]; count=(a[2]=="" ? 1 : a[2]); for (i=0;i<count;i++) print start+i }
    ')"
    # 줄 번호 목록은 여러 줄이라 환경변수로 넘긴다. Mac 기본 awk는 -v 값에 줄바꿈이 있으면
    # 오류를 내고 이 파일을 통째로 건너뛰어 검사가 무조건 통과했다(2026-09-28)
    git show ":${f}" 2>/dev/null | ADDED="${added_lines}" awk -v path="${f}" '
      BEGIN { n=split(ENVIRON["ADDED"], arr, "\n"); for (i=1;i<=n;i++) is_added[arr[i]]=1 }
      { line=$0; gsub(/\t/, "    ", line); print path "\t" FNR "\t" (FNR in is_added ? 1 : 0) "\t" line }
    ' >> "${tmp}"
  done <<< "${files}"
  detect < "${tmp}"
  exit $?
fi

if [[ $# -eq 0 ]]; then
  echo "사용법: tools/check-cram.sh --staged | <file...> | --add-exception <file> <line>" >&2
  exit 1
fi

tmp="$(mktemp)"
trap 'rm -f "${tmp}"' EXIT
for f in "$@"; do
  src="$(resolve "${f}")"
  # 못 읽는 파일을 조용히 통과시키지 않는다(Issue #350)
  if [[ ! -r "${src}" ]]; then
    echo "파일을 읽을 수 없음: ${f}" >&2
    exit 2
  fi
  awk -v path="${f}" '{ line=$0; gsub(/\t/, "    ", line); print path "\t" FNR "\t1\t" line }' "${src}" >> "${tmp}" || exit 2
done
detect < "${tmp}"
exit $?
