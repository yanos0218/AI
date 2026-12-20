#!/usr/bin/env bash
# session-start-check.sh 1번(전역 설정 낡음 판정) 시험(Issue #150). 임시 원격·복제본·가짜 HOME으로
# 원격이 앞선 경우, 문서만 바뀐 경우, 옛 버전 파일 형식, fetch 주기와 기다리지 않음을 확인한다.
#   bash tests/test-session-start-check.sh [훅 경로]   (기본: base/hooks/session-start-check.sh)
set -u
root="$(cd "$(dirname "${0}")/.." && pwd)"
hook="${1:-${root}/base/hooks/session-start-check.sh}"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT
pass=0; fail=0

git clone -q --bare "${root}" "${tmp}/remote.git"
# PR의 CI는 분리된 HEAD라 main 브랜치가 없을 수 있어, 시험용 원격의 main을 지금 HEAD로 맞춘다(Issue #279)
git -C "${tmp}/remote.git" update-ref refs/heads/main "$(git -C "${root}" rev-parse HEAD)"
git -C "${tmp}/remote.git" symbolic-ref HEAD refs/heads/main
git clone -q "${tmp}/remote.git" "${tmp}/src"
git -C "${tmp}/src" config user.email t@t; git -C "${tmp}/src" config user.name t
mkdir -p "${tmp}/home/.claude"
tree_of() { git -C "${tmp}/src" rev-parse "${1}:base"; }
OLD=v0.11.4; NEW=vtest   # NEW는 아래에서 시험 안에 직접 만드는 태그
OLD_TREE="$(tree_of "${OLD}")"; MAIN_TREE="$(tree_of origin/main)"

ver() { printf '%s\n' "${tmp}/src" "$@" > "${tmp}/home/.claude/.claude-config-version"; }
run() { printf '{"cwd":"%s","transcript_path":""}' "${tmp}" | HOME="${tmp}/home" CLAUDE_CONFIG_DIR='' bash "${hook}" 2>&1; }
expect() { # $1=기대(alert|behind|quiet) $2=설명
  local out; out="$(run)"
  local got=quiet
  [[ "${out}" == *"낡았습니다"* ]] && got=alert
  [[ "${out}" == *"뒤처져"* ]] && got=behind
  if [[ "${got}" == "${1}" ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "실패: ${2} (기대 ${1}, 실제 ${got}) ${out}"; fi
}
at() { git -C "${tmp}/src" checkout -q -B main "${1}"; git -C "${tmp}/src" branch -q -u origin/main; }

# 원격보다 뒤처진 원본(이슈 증상)
at "${OLD}"
ver "${OLD}";                      expect behind '뒤처짐, 옛 형식(태그만)'
ver "${OLD}" "${OLD_TREE}";        expect behind '뒤처짐, 새 형식(트리)'

# 원격과 같은 원본, 태그 뒤에 base/ 밖 커밋만 있음(거짓 경보, Issue #150)
# 실제 저장소 태그에 기대면 태그 뒤 base/가 바뀌는 순간 이 사례가 건너뛰어져(Issue #158) 태그와 문서 커밋을 시험 안에서 만든다
at origin/main
# HEAD에 릴리즈 태그가 있으면 describe가 그 태그를 먼저 고르므로, 빈 커밋을 하나 얹고 시험용 태그를 단다(Issue #279)
git -C "${tmp}/src" commit -q --allow-empty -m tag-point
git -C "${tmp}/src" tag "${NEW}"
echo "문서만 바뀜" >> "${tmp}/src/README.md"; git -C "${tmp}/src" commit -q -am docs
git -C "${tmp}/src" push -q origin HEAD:main; git -C "${tmp}/src" fetch -q
ver "${NEW}";                      expect quiet '문서만 바뀜, 옛 형식 태그'
ver "${NEW}-1-g$(git -C "${tmp}/src" rev-parse --short HEAD)"; expect quiet '문서만 바뀜, 옛 형식 describe 꼬리'
ver "${NEW}" "$(tree_of "${NEW}")"; expect quiet '문서만 바뀜, 새 형식(트리)'
ver "$(git -C "${tmp}/src" describe --tags --always)" "${MAIN_TREE}"; expect quiet '최신 설치, 새 형식'
ver "${OLD}" "${OLD_TREE}";        expect alert 'base 낡음, 새 형식'

# 로컬이 앞섬(push 전 base/ 변경) — 로컬 HEAD 기준
echo x > "${tmp}/src/base/.test-change"; git -C "${tmp}/src" add base/.test-change; git -C "${tmp}/src" commit -q -m t
ver "${NEW}" "${MAIN_TREE}";       expect alert '로컬 base 변경(push 전)'
ver "${NEW}" "$(tree_of HEAD)";    expect quiet '로컬 base 변경을 설치함'

# upstream 없음(분리된 HEAD)
git -C "${tmp}/src" checkout -q --detach origin/main
ver "${NEW}" "${MAIN_TREE}";       expect quiet 'upstream 없음, 최신'
ver "${OLD}" "${OLD_TREE}";        expect alert 'upstream 없음, 낡음'

# 원본 경로가 없음
printf '%s\n' "${tmp}/nowhere" "${OLD}" > "${tmp}/home/.claude/.claude-config-version"; expect quiet '원본 경로 없음'

# 저장소 표준 제안은 GitHub 원격이 있을 때만(Issue #326)
git init -q "${tmp}/plain"
suggest() { # $1=기대(yes|no) $2=설명
  local out got=no
  out="$(printf '{"cwd":"%s","transcript_path":""}' "${tmp}/plain" | HOME="${tmp}/home" CLAUDE_CONFIG_DIR='' bash "${hook}" 2>&1)"
  [[ "${out}" == *"repo-setup"* ]] && got=yes
  if [[ "${got}" == "${1}" ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "실패: ${2} (기대 ${1}, 실제 ${got}) ${out}"; fi
}
suggest no '원격 없는 저장소는 제안 안 함'
git -C "${tmp}/plain" remote add origin https://gitlab.com/o/r.git; suggest no 'GitHub이 아닌 원격은 제안 안 함'
git -C "${tmp}/plain" remote set-url origin git@github.com:o/r.git; suggest yes 'GitHub 원격이면 제안'

# fetch 주기 — FETCH_HEAD가 없으면 백그라운드로 받고, 하루 안에는 다시 받지 않음
at origin/main; ver "${NEW}" "${MAIN_TREE}"
rm -f "${tmp}/src/.git/FETCH_HEAD"; run >/dev/null
for _ in 1 2 3 4 5 6 7 8 9 10; do [[ -f "${tmp}/src/.git/FETCH_HEAD" ]] && break; sleep 0.5; done
if [[ -f "${tmp}/src/.git/FETCH_HEAD" ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "실패: FETCH_HEAD 없을 때 fetch 안 함"; fi
: > "${tmp}/marker"; sleep 1; run >/dev/null; sleep 2
if [[ "${tmp}/src/.git/FETCH_HEAD" -nt "${tmp}/marker" ]]; then fail=$((fail + 1)); echo "실패: 하루 안에 다시 fetch함"; else pass=$((pass + 1)); fi

# 응답 없는 원격이어도 기다리지 않음(라우팅 안 되는 주소)
git -C "${tmp}/src" remote set-url origin https://10.255.255.1/none.git
rm -f "${tmp}/src/.git/FETCH_HEAD"
start="${SECONDS}"; run >/dev/null; took=$((SECONDS - start))
if [[ "${took}" -le 3 ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "실패: 응답 없는 원격에서 ${took}초 기다림"; fi
pkill -f '10.255.255.1/none.git' 2>/dev/null

# 패키지 설치(원본 경로에 .git 없음)의 최신 릴리즈 태그 비교(Issue #252). 가짜 curl로 네트워크 없이 시험한다.
# 훅에 이 기능이 없으면(승격 전 기본 영역 훅) 건너뛴다.
if grep -q 'latest-release-tag' "${hook}"; then
  mkdir -p "${tmp}/bin" "${tmp}/pkg"
  cat > "${tmp}/bin/curl" <<'FAKE'
#!/usr/bin/env bash
[[ "${FAKE_CURL:-fail}" == "ok" ]] || exit 22
printf '{\n  "tag_name": "%s",\n  "name": "x"\n}\n' "${FAKE_TAG:-v9.9.9}"
FAKE
  chmod +x "${tmp}/bin/curl"
  printf '%s\n%s\n\n' "${tmp}/pkg" "v0.18.0" > "${tmp}/home/.claude/.claude-config-version"
  tagf="${tmp}/home/.claude/.latest-release-tag"
  prun() { printf '{"cwd":"%s","transcript_path":""}' "${tmp}" | HOME="${tmp}/home" CLAUDE_CONFIG_DIR='' PATH="${tmp}/bin:${PATH}" bash "${hook}" 2>&1; }
  pexpect() { # $1=기대(alert|quiet) $2=설명
    local out got=quiet; out="$(prun)"
    [[ "${out}" == *"낡았습니다"* && "${out}" == *"한 줄 설치기"* ]] && got=alert
    if [[ "${got}" == "${1}" ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "실패: ${2} (기대 ${1}, 실제 ${got}) ${out}"; fi
  }
  waitfor() { for _ in 1 2 3 4 5 6 7 8 9 10; do [[ -s "${tagf}" ]] && return 0; sleep 0.5; done; return 1; }

  rm -f "${tagf}"; echo v0.18.0 > "${tagf}"; pexpect quiet '패키지 설치, 캐시 태그가 같음'
  echo v0.19.0 > "${tagf}";                   pexpect alert '패키지 설치, 캐시 태그가 더 새로움'
  # 설치본이 캐시보다 새롭거나(재설치 직후 옛 캐시) 버전 꼴이 아니면(수동 zip의 local) 알리지 않음
  printf '%s\n%s\n\n' "${tmp}/pkg" "v0.19.0" > "${tmp}/home/.claude/.claude-config-version"
  echo v0.18.0 > "${tagf}";                   pexpect quiet '패키지 설치, 설치본이 캐시보다 새로움'
  echo v0.9.0 > "${tagf}"; printf '%s\n%s\n\n' "${tmp}/pkg" "v0.10.0" > "${tmp}/home/.claude/.claude-config-version"; pexpect quiet '패키지 설치, 숫자 비교(v0.10.0 > v0.9.0)'
  printf '%s\n%s\n\n' "${tmp}/pkg" "local" > "${tmp}/home/.claude/.claude-config-version"
  echo v0.19.0 > "${tagf}";                   pexpect quiet '패키지 설치, 설치 태그가 local'
  printf '%s\n%s\n\n' "${tmp}/pkg" "v0.18.0" > "${tmp}/home/.claude/.claude-config-version"
  # 캐시 없음 + 네트워크 실패: 조용히 끝나고 캐시를 만들지 않음
  rm -f "${tagf}"; FAKE_CURL=fail pexpect quiet '패키지 설치, 캐시 없음·curl 실패'; sleep 1
  if [[ -e "${tagf}" ]]; then fail=$((fail + 1)); echo "실패: curl 실패인데 캐시가 생김"; else pass=$((pass + 1)); fi
  # 캐시 없음 + curl 성공: 이번엔 조용하고 백그라운드로 캐시가 생기며, 다음 세션에 알림
  rm -f "${tagf}"; FAKE_CURL=ok FAKE_TAG=v0.19.0 pexpect quiet '패키지 설치, 캐시 없음(첫 세션은 조용)'
  if waitfor && [[ "$(head -1 "${tagf}")" == v0.19.0 ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "실패: 백그라운드 curl이 캐시를 만들지 않음"; fi
  pexpect alert '패키지 설치, 받은 캐시로 다음 세션에 알림'
  # 하루 지난 캐시는 다시 받음
  echo v0.19.0 > "${tagf}"; touch -t 202001010000 "${tagf}"
  FAKE_CURL=ok FAKE_TAG=v0.20.0 prun >/dev/null; sleep 2
  if [[ "$(head -1 "${tagf}")" == v0.20.0 ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "실패: 하루 지난 캐시를 다시 받지 않음"; fi
  # Windows의 python3는 실행하면 "Python"만 찍고 종료 코드 49로 실패하는 Microsoft Store 별칭이다(Issue #253).
  # python이 진짜면 그쪽을 써야 한다. jq가 있으면 파이썬 경로를 타지 않아 이 사례를 건너뛴다.
  if command -v jq >/dev/null 2>&1; then
    echo "건너뜀: jq가 있어 파이썬 선택 시험(스토어 별칭 python3)이 의미 없음"
  else
    mkdir -p "${tmp}/alias"
    realpy="$(command -v python || command -v python3)"
    printf '#!/usr/bin/env bash\nexec "%s" "$@"\n' "${realpy}" > "${tmp}/alias/python"
    printf '#!/usr/bin/env bash\necho -n Python\nexit 49\n' > "${tmp}/alias/python3"
    chmod +x "${tmp}/alias/python" "${tmp}/alias/python3"
    echo v0.19.0 > "${tagf}"
    out="$(printf '{"cwd":"%s","transcript_path":""}' "${tmp}" | HOME="${tmp}/home" CLAUDE_CONFIG_DIR='' PATH="${tmp}/alias:${tmp}/bin:${PATH}" bash "${hook}" 2>&1)"
    if [[ "${out}" == *"낡았습니다"* ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "실패: 스토어 별칭 python3가 앞서도 python으로 알림을 내야 함 ${out}"; fi
  fi
fi

# 파이썬도 jq도 없는 PC(Issue #340). 필요한 명령만 감싼 폴더를 PATH로 써서 흉내 낸다.
mkdir -p "${tmp}/nopy"
for name in cat git find wc sed head sort tail grep tr dirname ls curl; do
  real="$(command -v "${name}")" || continue
  printf '#!%s\nexec "%s" "$@"\n' "${BASH}" "${real}" > "${tmp}/nopy/${name}"
  chmod +x "${tmp}/nopy/${name}"
done
at origin/main; ver "${OLD}" "${OLD_TREE}"
bare() { printf '%s' "$1" | HOME="${tmp}/home" CLAUDE_CONFIG_DIR='' PATH="${tmp}/nopy" "${BASH}" "${hook}" 2>&1; }
out="$(bare "$(printf '{"session_id":"s","transcript_path":"","cwd":"%s"}' "${tmp}")")"
if [[ "${out}" == *"낡았습니다"* ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "실패: 파이썬·jq 없이 낡음 알림이 나와야 함 ${out}"; fi
# cwd의 이스케이프를 되돌려 저장소를 찾는다. Windows는 실제 입력처럼 C:\ 경로를 쓰고(파일 이름에 "를 못 씀),
# 그 밖에서는 \와 "가 든 폴더 이름을 쓴다
bs='\'
if command -v cygpath >/dev/null 2>&1; then
  repo="$(cygpath -w "${tmp}/plain")"
else
  repo="${tmp}/q${bs}x\"d"
  git init -q "${repo}"; git -C "${repo}" remote add origin git@github.com:o/r.git
fi
esc="${repo//"${bs}"/${bs}${bs}}"
esc="${esc//\"/${bs}\"}"
out="$(bare "$(printf '{"cwd":"%s","transcript_path":""}' "${esc}")")"
if [[ "${out}" == *"repo-setup"* ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "실패: 파이썬·jq 없이 이스케이프가 든 cwd를 읽어야 함(${esc}) ${out}"; fi

echo "통과 ${pass} / 실패 ${fail}"
[[ "${fail}" -eq 0 ]]
