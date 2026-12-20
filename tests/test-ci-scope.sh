#!/usr/bin/env bash
# tools/ci-scope.sh의 판정(문서만 바뀌면 skip, 그 밖에는 run)을 시험한다(Issue #325).
#   bash tests/test-ci-scope.sh
set -u
cd "$(dirname "${0}")/.." || exit 1
fail=0
chk() {  # $1=기대 결과, 나머지=바뀐 파일들
  local want="${1}" got; shift
  got="$(printf '%s\n' "$@" | bash tools/ci-scope.sh)"
  if [[ "${got}" = "${want}" ]]; then printf '  ok    %s: %s\n' "${want}" "$*"
  else printf '  FAIL  %s 기대, %s 나옴: %s\n' "${want}" "${got}" "$*"; fail=1; fi
}
chk skip 'docs/PROGRESS.md'
chk skip 'docs/sub/a.png' 'README.md' 'CHANGELOG.md' 'CLAUDE.md'
chk run  'base/claude-md/CLAUDE.md'
chk run  'docs/a.md' 'base/hooks/x.sh'
chk run  'tools/ci-scope.sh'
chk run  'tests/test-ci-scope.sh'
chk run  '.github/workflows/lint.yml'
chk run  '.github/release-notes/v1.0.0.md'
chk run  'drafts/README.md'
chk run  '.gitignore'
chk run  'docsx/a.md'
chk run  ''
[[ "${fail}" = 0 ]] && echo "결과: 통과" || echo "결과: 실패 항목 있음"
exit "${fail}"
