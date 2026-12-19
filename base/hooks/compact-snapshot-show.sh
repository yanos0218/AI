#!/usr/bin/env bash
# SessionStart 훅(전역, matcher: compact) — 컴팩션 직후 compact-snapshot.sh(PreCompact)가
# 저장한 스냅샷을 보여주고 파일을 지운다(다음 컴팩션 때 새로 써서 쌓이지 않게). (Issue #104)
set -u
input="$(cat)"
# python을 먼저 찾는다(Issue #253)
# 이름만 보고 고르지 않는다. Windows 스토어 별칭(WindowsApps)은 있어도 실행하면 실패해 그 경로만 돌려 본다(Issue #303)
PY=""
for c in python python3; do
  hash "${c}" 2>/dev/null || continue
  [[ "$(command -v "${c}")" == */WindowsApps/* ]] && ! "${c}" -c '' >/dev/null 2>&1 && continue
  PY="${c}"; break
done
[[ -n "${PY}" ]] || PY="$(command -v python || command -v python3 || true)"

get_field() {
  if command -v jq >/dev/null 2>&1; then
    printf '%s' "${input}" | jq -r ".${1} // empty" 2>/dev/null
  elif [[ -n "${PY}" ]]; then
    printf '%s' "${input}" | "${PY}" -c "import json,sys
try:
    d=json.load(sys.stdin)
    print(d.get('${1}') or '')
except Exception:
    print('')" 2>/dev/null
  fi
}

CWD="$(get_field cwd)"
[[ -n "${CWD}" ]] || exit 0

SNAP_DIR="${CLAUDE_CONFIG_DIR:-${HOME}/.claude}/compact-snapshots"
# 한글 폴더 이름은 _로 바뀌어 겹칠 수 있어 경로의 검사합을 붙인다(Issue #322). compact-snapshot-show.sh와 같은 식
SLUG="$(printf '%s' "${CWD}" | tr -c 'A-Za-z0-9' '_')_$(printf '%s' "${CWD}" | cksum | cut -d' ' -f1)"
SNAP_FILE="${SNAP_DIR}/${SLUG}.md"

if [[ -f "${SNAP_FILE}" ]]; then
  echo "[claude-config] 컴팩션 직전 스냅샷(요약에서 빠졌을 수 있는 정보 — 대조해서 필요하면 보완):"
  cat "${SNAP_FILE}"
  rm -f "${SNAP_FILE}"
fi

exit 0
