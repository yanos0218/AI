#!/usr/bin/env bash
# SessionStart 훅(전역, matcher: startup) — 새 세션이 시작될 때마다 조용히 네 가지를 확인한다.
# 1) ~/.claude/ 설치본이 원본 저장소(claude-config)의 최신 base/보다 낡았는지
# 2) 지금 연 저장소에 최소 표준(CLAUDE.md)이 있는지
# 3) self-audit(base/skills/self-audit)을 안 돌린 지 세션이 많이 쌓였는지
# 4) 대량 조회(서브에이전트 위임 없이 직접 실행)가 얼마나 쌓였는지
# 읽기만 한다 — 파일을 쓰거나 지우지 않는다. 조건에 안 걸리면 아무 말도 안 한다(2026-09-12, Issue #62 / 2026-09-13, 3번 추가 / 2026-09-15, 4번 추가).
# 예외: 1번은 하루 한 번 원본 저장소에서 git fetch를 백그라운드로 돌린다. .git 안의 원격 추적 정보만 바뀌고
# 작업 트리 파일은 건드리지 않는다. 기다리지 않으므로 판정은 직전 fetch 결과로 한다(Issue #150).
# 예외 2: 패키지 설치(원본 경로에 .git이 없음)는 하루 한 번 GitHub 최신 릴리즈 태그를 백그라운드 curl로 받아
# ~/.claude/.latest-release-tag에 적고, 설치된 태그와 다르면 알린다. 이 파일만 쓴다(Issue #252).
#
# 4번 배경: PreToolUse/PostToolUse 훅이 매 도구 호출마다 Claude에게 실시간으로
# 알려주는 게 기술적으로 안 됨을 실제 세션 3개로 확인함(systemMessage·평문 stdout
# 전부 트랜스크립트 로그에만 남고 모델 컨텍스트엔 주입 안 됨). 그래서 대량 조회를
# bulk-read-log.sh(PostToolUse)가 조용히 기록만 하고, 이 SessionStart 훅이 쌓인
# 개수를 세서(self-audit과 같은 방식) 다음 세션 시작 때 알려준다.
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

# jq도 실행되는 파이썬도 없으면 bash로 읽는다. 그러지 않으면 cwd가 비어 아래 알림이 전부 꺼진다(Issue #340).
# 문자열 값 하나만 읽고, 이스케이프는 Windows 경로의 \\와 \"만 되돌린다.
read_field() {
  local re="\"${1}\"[[:space:]]*:[[:space:]]*\"(([^\"\\]|\\\\.)*)\"" value bs='\'
  [[ "${input}" =~ ${re} ]] || return 0
  value="${BASH_REMATCH[1]}"
  value="${value//"${bs}${bs}"/${bs}}"
  printf '%s' "${value//"${bs}\""/\"}"
}

get_field() {
  local out
  out="$(parse_field "${1}")"
  [[ -n "${out}" ]] || out="$(read_field "${1}")"
  printf '%s' "${out}"
}

parse_field() {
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

# 1. 전역 설정 버전 확인 — 설치 때 기록한 base/ 트리 해시(버전 파일 3행)와 최신 base/ 트리 해시를 비교한다.
# 문서·도구만 바뀐 커밋은 base/ 트리가 같아 알리지 않는다. 3행이 없는 옛 설치본은 태그끼리 비교한다.
# 최신 = 로컬이 원격(upstream)보다 뒤처져 있으면 원격, 아니면 로컬 HEAD(Issue #150).
VER_FILE="${HOME}/.claude/.claude-config-version"
if [[ -f "${VER_FILE}" ]]; then
  { read -r SRC_PATH; read -r INSTALLED_VER; read -r INSTALLED_TREE; } < "${VER_FILE}"
  if [[ -n "${SRC_PATH:-}" ]] && [[ -n "${INSTALLED_VER:-}" ]] && [[ -d "${SRC_PATH}/.git" ]]; then
    if [[ -z "$(find "${SRC_PATH}/.git/FETCH_HEAD" -mmin -1440 2>/dev/null)" ]]; then
      (GIT_TERMINAL_PROMPT=0 git -C "${SRC_PATH}" fetch -q --tags </dev/null >/dev/null 2>&1 &)
    fi
    # upstream이 없으면 뒤의 두 줄이 비어 로컬 HEAD 기준이 된다
    { read -r HEAD_ID; read -r HEAD_TREE; read -r UP_ID; read -r UP_TREE; } < <(git -C "${SRC_PATH}" rev-parse HEAD HEAD:base '@{u}' '@{u}:base' 2>/dev/null)
    TARGET=HEAD; TARGET_TREE="${HEAD_TREE:-}"; BEHIND=""
    if [[ -n "${UP_ID:-}" ]] && [[ "${UP_ID}" != "${HEAD_ID:-}" ]] && git -C "${SRC_PATH}" merge-base --is-ancestor HEAD '@{u}' 2>/dev/null; then
      TARGET='@{u}'; TARGET_TREE="${UP_TREE:-}"; BEHIND=" 원본 저장소가 원격보다 뒤처져 있어 config-update가 먼저 pull합니다."
    fi
    STALE=0
    if [[ -n "${INSTALLED_TREE:-}" ]]; then
      [[ -n "${TARGET_TREE}" ]] && [[ "${TARGET_TREE}" != "${INSTALLED_TREE}" ]] && STALE=1
    else
      TARGET_TAG="$(git -C "${SRC_PATH}" describe --tags --abbrev=0 "${TARGET}" 2>/dev/null || true)"
      [[ -n "${TARGET_TAG}" ]] && [[ "${TARGET_TAG}" != "${INSTALLED_VER%-[0-9]*-g*}" ]] && STALE=1
    fi
    if [[ "${STALE}" == 1 ]]; then
      CURRENT_VER="$(git -C "${SRC_PATH}" describe --tags --always "${TARGET}" 2>/dev/null || true)"
      echo "[claude-config] 전역 설정이 낡았습니다(설치됨 ${INSTALLED_VER} → 최신 ${CURRENT_VER}).${BEHIND} 사용자에게 갱신 여부만 물으세요. 승인되면 config-update 스킬로만 갱신하고, 원본 저장소의 파일은 읽거나 고치지 마세요."
    fi
  elif [[ -n "${SRC_PATH:-}" ]] && [[ -n "${INSTALLED_VER:-}" ]] && [[ -d "${SRC_PATH}" ]]; then
    # 패키지 설치: 원본 경로가 있는데 .git이 없다(경로 자체가 없으면 건너뛴다). 최신 릴리즈 태그와 설치된 태그를 비교한다.
    TAG_FILE="${HOME}/.claude/.latest-release-tag"
    if [[ -z "$(find "${TAG_FILE}" -mmin -1440 2>/dev/null)" ]] && command -v curl >/dev/null 2>&1; then
      (
        tag="$(curl -fsS --max-time 10 https://api.github.com/repos/yanos0218/AI/releases/latest </dev/null 2>/dev/null | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)"
        [[ -n "${tag}" ]] && printf '%s\n' "${tag}" > "${TAG_FILE}"
      ) >/dev/null 2>&1 &
    fi
    LATEST_TAG="$(head -1 "${TAG_FILE}" 2>/dev/null | tr -d '\r')"
    # 설치 태그가 v숫자 꼴이고 최신 태그가 더 새로울 때만 알린다(재설치 직후 옛 캐시, 수동 zip 설치의 local 태그 제외)
    NEWER=""
    if [[ "${INSTALLED_VER}" =~ ^v[0-9] ]] && [[ "${LATEST_TAG}" =~ ^v[0-9] ]] && [[ "${LATEST_TAG}" != "${INSTALLED_VER}" ]]; then
      NEWER="$(printf '%s\n%s\n' "${INSTALLED_VER}" "${LATEST_TAG}" | sort -V | tail -1)"
    fi
    if [[ -n "${NEWER}" ]] && [[ "${NEWER}" == "${LATEST_TAG}" ]]; then
      echo "[claude-config] 전역 설정이 낡았습니다(설치됨 ${INSTALLED_VER} → 최신 ${LATEST_TAG}, 패키지 설치). 사용자에게 갱신 여부만 물으세요. 이 설치는 원본 저장소가 없어 config-update로 갱신할 수 없으니, 설치할 때 쓴 한 줄 설치기(docs/install.md)를 다시 실행하도록 안내하세요."
    fi
  fi
fi

# 2. 저장소 최소 표준 확인 — GitHub 원격이 있을 때만(GitHub을 쓰지 않는 저장소에는 끼어들지 않는다, Issue #326)
if REPO_ROOT="$(git -C "${CWD}" rev-parse --show-toplevel 2>/dev/null)" && [[ "$(git -C "${REPO_ROOT}" remote -v 2>/dev/null)" == *github.com* ]]; then
  if [[ ! -f "${REPO_ROOT}/CLAUDE.md" ]] && [[ ! -f "${REPO_ROOT}/.claude/.no-repo-setup-suggest" ]]; then
    echo "[claude-config] 이 저장소엔 CLAUDE.md가 없습니다. repo-setup 스킬로 최소 표준 확인을 이 세션에서 한 번 제안하세요. 사용자가 원치 않으면 \"${REPO_ROOT}/.claude/.no-repo-setup-suggest\"를 만들어 다음부턴 묻지 마세요."
  fi
fi

# 3. self-audit 오래됨 확인 — transcript_path(이 세션 트랜스크립트 파일)의 폴더에
# 감사 표시 파일(.self-audit-marker, self-audit 스킬이 씀)이 있으면 그때의 세션 개수와
# 지금 세션 개수를 비교한다. 15개쯤 쌓였으면 알려만 준다 — 실행(비용 발생)은 사용자 몫.
TRANSCRIPT_PATH="$(get_field transcript_path)"
if [[ -n "${TRANSCRIPT_PATH}" ]]; then
  PROJ_DIR="$(dirname "${TRANSCRIPT_PATH}")"
  if [[ -d "${PROJ_DIR}" ]]; then
    CUR_N="$(ls "${PROJ_DIR}"/*.jsonl 2>/dev/null | wc -l)"
    LAST_N=0
    MARKER="${PROJ_DIR}/.self-audit-marker"
    if [[ -f "${MARKER}" ]]; then
      READ_N="$(sed -n '1p' "${MARKER}" 2>/dev/null)"
      [[ "${READ_N}" =~ ^[0-9]+$ ]] && LAST_N="${READ_N}"
    fi
    if (( CUR_N - LAST_N >= 15 )); then
      echo "[claude-config] self-audit 안 돌린 지 세션 $((CUR_N - LAST_N))개 지났습니다. CLAUDE.md가 실제 작업 방식과 어긋났는지 보려면 \"self-audit 해줘\"라고 하세요."
    fi
  fi
fi

# 4. 대량 조회 로그 누적 확인 — bulk-read-log.sh가 조용히 기록한 표의 데이터 행 개수.
# 10건 넘으면 알려만 준다. 검토 후 표 내용만 지워 비우면(월 점검 3번과 같은 방식)
# 다음부터 다시 0부터 쌓인다 — 별도 마커 파일 없이 로그 자체의 남은 줄 수로 판단.
BULK_LOG="${CLAUDE_CONFIG_DIR:-${HOME}/.claude}/bulk-read-log.md"
if [[ -f "${BULK_LOG}" ]]; then
  CUR_BULK="$(grep -c '^| [0-9]' "${BULK_LOG}" 2>/dev/null)"
  [[ "${CUR_BULK}" =~ ^[0-9]+$ ]] || CUR_BULK=0
  if (( CUR_BULK >= 10 )); then
    echo "[claude-config] 대량 조회가 ${CUR_BULK}건 쌓였습니다(서브에이전트 위임 없이 직접 실행). \"${BULK_LOG}\"를 검토한 뒤 표 내용만 지워 비우세요."
  fi
fi

exit 0
