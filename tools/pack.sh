#!/usr/bin/env bash
# base/skills/* 폴더를 dist/<이름>.zip 으로 압축한다 (Claude.ai Customize → Skills 업로드용).
# 이름이 _로 시작하는 폴더(예: _template), 숨김 파일, 파이썬 캐시(__pycache__, Issue #160)는 제외한다.
# zip 명령이 없는 환경(Windows Git Bash)에서는 python zipfile로 같은 규칙을 적용한다(C-29).
# 웹 Project instructions용 합본 dist/claude-md-web.md도 만든다(Issue #243): 전역 지침 뒤에 claude-md-details/*.md를
# 부록으로 붙이고, 본문의 "~/.claude/claude-md-details/..." 안내를 부록 안내로 바꾼다(웹에는 그 경로가 없음).
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKILLS_DIR="${ROOT_DIR}/base/skills"
DIST_DIR="${ROOT_DIR}/dist"
# python3·python 중 실제로 실행되는 것을 고른다(Windows 스토어 별칭 python3는 이름만 있고 실행하면 실패, Issue #255)
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
mkdir -p "${DIST_DIR}"

for skill_path in "${SKILLS_DIR}"/*/; do
  skill_name="$(basename "${skill_path}")"
  [[ "${skill_name}" == _* ]] && continue
  zip_path="${DIST_DIR}/${skill_name}.zip"
  rm -f "${zip_path}"
  if command -v zip >/dev/null 2>&1; then
    (cd "${SKILLS_DIR}" && zip -qr "${zip_path}" "${skill_name}" -x '.*' '*/.*' '*/__pycache__/*')
  else
    "${PY}" - "${SKILLS_DIR}" "${skill_name}" "${zip_path}" <<'PY'
import sys, zipfile, pathlib
root, name, out = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3]
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for f in sorted((root / name).rglob('*')):
        rel = f.relative_to(root)
        if f.is_file() and not any(p.startswith('.') or p == '__pycache__' for p in rel.parts):
            z.write(f, rel.as_posix())
PY
  fi
  echo "packed: ${zip_path}"
done

# ---- 웹용 합본 (Issue #243) ----
MD_FILE="${ROOT_DIR}/base/claude-md/CLAUDE.md"
DETAILS_DIR="${ROOT_DIR}/base/claude-md-details"
WEB_MD="${DIST_DIR}/claude-md-web.md"
tmp_md="$(mktemp)"; trap 'rm -f "${tmp_md}"' EXIT
cp "${MD_FILE}" "${tmp_md}"
# 안내 문구를 정확히 한 곳씩만 바꾼다. 지침 문구가 바뀌어 맞는 곳이 없거나 둘 이상이면 조용히 깨지지 않게 실패시킨다.
swap_once() {
  local old="$1" new="$2" n
  n="$({ grep -oF -- "${old}" "${tmp_md}" || true; } | wc -l | tr -d ' ')"   # 줄 수가 아니라 실제 출현 횟수(한 줄에 둘이어도 셈)
  if [[ "${n}" != "1" ]]; then echo "실패: 웹용 합본 치환 대상이 ${n}곳(1곳이어야 함): ${old}" >&2; exit 1; fi
  awk -v old="${old}" -v new="${new}" '{ i = index($0, old); if (i) { $0 = substr($0, 1, i - 1) new substr($0, i + length(old)) } print }' "${tmp_md}" > "${tmp_md}.new"
  mv "${tmp_md}.new" "${tmp_md}"
}
swap_once '`~/.claude/claude-md-details/subagents.md`를 읽고' '이 문서 끝의 부록 `subagents.md`를 읽고'
swap_once '`~/.claude/claude-md-details/research.md`를 읽고' '이 문서 끝의 부록 `research.md`를 읽고'
# 웹이 부록 끝의 조사 규칙을 놓치는 일이 반복돼(Issue #310), 첫 제목 바로 뒤에 조사 규칙 요약을 앞세운다. 첫 줄이 제목이 아니면 끼울 자리가 없으니 실패시킨다.
if [[ "$(head -n 1 "${tmp_md}" | cut -c1-2)" != "# " || -n "$(sed -n 2p "${tmp_md}")" ]]; then echo "실패: 웹용 합본의 요약을 끼울 자리(첫 줄 제목 + 빈 줄)가 없음" >&2; exit 1; fi
{
  head -n 2 "${tmp_md}"
  cat <<'PREAMBLE'
## 조사 요청이면 먼저 (웹용 요약)

사용자가 "조사해서", "비교해줘"라고 하면 답하기 전에 아래 셋을 지키고, 자세한 규칙은 문서 끝 부록 `research.md`를 따른다.

- GitHub 등에 공개된 도구·프로젝트를 비교할 때는 항목마다 스타 수와 최근 활동을 확인해 적고, 스타 100 미만은 "소규모"로 표시한다(정책·방법 비교에는 적용하지 않는다).
- 주장마다 확인·부분 확인·미확인을 붙인다. 확인하지 못한 가격·수치는 "미확인"으로 쓴다.
- "없다"고 쓰지 않고 찾아본 범위(검색어·건수)를 적고, 답변 끝에 출처를 남긴다.

PREAMBLE
  tail -n +3 "${tmp_md}"
  printf '\n---\n\n## 부록 (웹용: 분리 파일 내용)\n\n본문이 읽으라고 한 세부 규칙. 이 저장소의 `claude-md-details/`와 같은 내용.\n'
  for f in "${DETAILS_DIR}"/*.md; do
    printf '\n### %s\n\n' "$(basename "${f}")"
    tail -n +2 "${f}"   # 첫 줄은 제목(# ...)이라 부록 제목으로 대신함
  done
} > "${WEB_MD}"
echo "packed: ${WEB_MD}"
