#!/usr/bin/env bash
# 실시간 현황 초안의 자동 종료와 화면 없는 환경 안내 시험(Issue #335). 실제 claude를 쓰지 않는다.
#   bash tests/test-live-idle.sh
# shellcheck disable=SC2034  # 변수는 chk의 eval 문자열 안에서 씀
set -u
cd "$(dirname "${0}")/.." || exit 1
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
SH="drafts/skills/live-status/scripts/live.sh"
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) echo "건너뜀  Windows는 서버 시작·종료 시험을 생략(실제 기기에서 확인)"; exit 0;; esac
T="$(mktemp -d)"; trap 'bash "${SH}" stop >/dev/null 2>&1; rm -rf "${T}"' EXIT
fail=0
chk() { if eval "$2"; then printf '  ok    %s\n' "$1"; else printf '  FAIL  %s\n' "$1"; fail=1; fi; }
printf '#!/usr/bin/env bash\necho "[]"\n' > "${T}/fakeclaude"; chmod +x "${T}/fakeclaude"
LP="$("${PY}" -I -c "import socket;s=socket.socket();s.bind(('127.0.0.1',0));print(s.getsockname()[1]);s.close()")"
export CLAUDE_BIN="${T}/fakeclaude" LIVE_PORT="${LP}" LIVE_POLL_SEC=0.3 CLAUDE_CONFIG_DIR="${T}/cfg"
unset SSH_CONNECTION SSH_TTY LIVE_FORCE
U="http://127.0.0.1:${LP}"
PID="${T}/cfg/live-status/server.pid"

out="$(SSH_CONNECTION='1 2 3 4' bash "${SH}" start 2>&1)"; rc=$?
chk '화면 없는 환경이면 켜지 않고 대안을 안내'  '[[ "${rc}" = 1 && "${out}" == *"claude agents"* && ! -e "${PID}" ]]'

export LIVE_FORCE=1 LIVE_IDLE_MIN=0.05   # 3초
bash "${SH}" start >/dev/null 2>&1
chk 'LIVE_FORCE=1이면 켜짐'                     'curl -s -m 2 -o /dev/null "${U}/api/state"'
for _ in 1 2 3 4 5 6; do sleep 1; curl -s -m 2 -o /dev/null "${U}/api/ping"; done
chk '신호가 오면 기준 시간이 지나도 유지'        'curl -s -m 2 -o /dev/null "${U}/"'
for _ in 1 2 3 4 5 6; do sleep 1; curl -s -m 2 -o /dev/null "${U}/"; done
chk "'/' 확인 요청만으로는 유지되지 않음"        '! curl -s -m 2 -o /dev/null "${U}/"'
chk '자동 종료 때 프로세스 번호 파일을 지움'     '[[ ! -e "${PID}" ]]'
chk '자동 종료를 로그에 남김'                    'grep -q "자동으로 끔" "${T}/cfg/live-status/server.log"'

export LIVE_IDLE_MIN=0
bash "${SH}" start >/dev/null 2>&1; sleep 5
chk 'LIVE_IDLE_MIN=0이면 끄지 않음'              'curl -s -m 2 -o /dev/null "${U}/"'
mkdir -p "${T}/cfg/usage-log"; echo '<html><body>u</body></html>' > "${T}/cfg/usage-log/dashboard.html"
chk '사용량 화면에 유지 신호가 들어감'          'curl -s -m 2 "${U}/usage/" | grep -q "/api/ping"'
[[ "${fail}" = 0 ]] && echo "결과: 통과" || echo "결과: 실패 항목 있음"
exit "${fail}"
