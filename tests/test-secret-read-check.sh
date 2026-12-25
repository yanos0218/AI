#!/usr/bin/env bash
# drafts/hooks/secret-read-check.sh 시험(Issue #347). 명령을 실행하지 않고 판정만 본다.
#   bash tests/test-secret-read-check.sh
set -u
cd "$(dirname "${0}")/.." || exit 1
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
pass=0; fail=0
# 재귀 읽기 판정은 실제 폴더를 걷는다. 실행 위치에 비밀 파일이 있어도 시험이 흔들리지 않게 모든 시험의 cwd 는 비밀 파일 없는 임시 폴더.
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp}"' EXIT
mkdir -p "${tmp}/clean/src"

check() { # $1: 이름, $2: 기대(ask|pass), $3: 명령
  local out got=pass
  out="$(PYTHONIOENCODING=utf-8 "${PY}" -c 'import json,sys; print(json.dumps({"cwd":sys.argv[2],"tool_input":{"command":sys.argv[1]}}))' "$3" "${tmp}/clean" |
    bash drafts/hooks/secret-read-check.sh)"
  case "${out}" in *'"ask"'*) got=ask ;; esac
  if [[ "${got}" == "$2" ]]; then echo "  ok    $1"; pass=$((pass + 1))
  else echo "  FAIL  $1 (기대 $2, 실제 ${got}) ${out}"; fail=$((fail + 1)); fi
}

check 'python3 -c 로 .env' ask $'python3 -c "print(open(\'.env\').read())"'
check '상위 폴더 .env.local' ask $'python -c "open(\'../.env.local\').read()"'
check 'node -e 로 secrets/' ask $'node -e "require(\'fs\').readFileSync(\'secrets/a.txt\')"'
check 'heredoc 을 넘긴 python' ask $'python3 - <<\'EOF\'\nprint(open(\'.env\').read())\nEOF'
check '경로를 붙인 실행기' ask $'/usr/bin/python3 -c "open(\'/r/.env\')"'
check 'bash -c 안의 cat' ask 'bash -c "cat ../.env"'
check '앞선 명령 뒤' ask $'cd sub && ruby -e "puts File.read(\'../.env\')"'
check 'SSH 개인키' ask $'python3 -c "open(\'/h/.ssh/id_ed25519\').read()"'
check 'AWS 자격 증명' ask $'perl -e "open F, \'/h/.aws/credentials\'"'
check 'cat 은 거부 규칙 담당' pass 'cat .env'
check '공개키는 대상 아님' pass $'python3 -c "open(\'/h/.ssh/id_ed25519.pub\')"'
check '예시 파일은 대상 아님' pass $'python3 -c "open(\'.env.example\')"'
check 'process.env 는 파일이 아님' pass 'node -e "console.log(process.env.HOME)"'
check 'os.environ 은 파일이 아님' pass 'python3 -c "import os; print(os.environ)"'
check '문서를 쓰는 heredoc' pass $'cat > a.md <<\'EOF\'\n.env 는 올리지 않음\nEOF'
check '따옴표 안 문구는 명령 아님' pass $'echo "python3 -c open(.env)"'
check '실행 뒤 다른 명령의 문구' pass 'python3 -c "print(1)"; git log -- .env'
check '코드 파일 실행' pass 'python3 run.py .env'

# 글롭으로 흐린 이름(2026-12-25, Issue #347 WSL2 시험에서 cat .en* 통과 확인)
check '글롭 cat .en*' ask 'cat .en*'
check '글롭 .e*' ask 'cat .e*'
check '글롭 .?nv' ask 'head -n 1 .?nv'
check '글롭 .[e]nv' ask 'cat .[e]nv'
check '글롭 상위 폴더' ask 'cat ../.en*'
check '글롭 .env.l*' ask 'tail /r/.env.l*'
check '글롭 앞선 명령 뒤' ask 'cd sub && grep TOKEN .en*'
check '글롭 입력 방향' ask 'cat < .en*'
check '글롭 sudo 뒤' ask 'sudo cat .en*'
check '글롭 따옴표 안은 확장 안 됨' pass 'cat ".en*"'
check '글롭 일반 문서' pass 'cat *.md'
check '글롭 예시 파일만 맞음' pass 'cat .env.exam*'
check '글롭 읽기 명령 아님' pass 'ls .en*'
check '글롭 정규식 인수' pass 'grep -r foo.*bar src'
check '글롭 점 파일 아닌 이름' pass 'cat en*'
check '글롭 .git 계열' pass 'cat .git*'

# 재귀 읽기(2026-12-25, Issue #347): 폴더를 실제로 걸어 보므로 임시 폴더를 만들어 cwd 로 넘긴다.
mkdir -p "${tmp}/with-env/sub" "${tmp}/with-secrets/secrets" "${tmp}/example-only"
: > "${tmp}/with-env/sub/.env"; : > "${tmp}/with-secrets/secrets/a.txt"; : > "${tmp}/clean/src/a.py"; : > "${tmp}/example-only/.env.example"
check_in() { # $1: 이름, $2: 기대, $3: cwd, $4: 명령
  local out got=pass
  out="$(PYTHONIOENCODING=utf-8 "${PY}" -c 'import json,sys; print(json.dumps({"cwd":sys.argv[2],"tool_input":{"command":sys.argv[1]}}))' "$4" "$3" |
    bash drafts/hooks/secret-read-check.sh)"
  case "${out}" in *'"ask"'*) got=ask ;; esac
  if [[ "${got}" == "$2" ]]; then echo "  ok    $1"; pass=$((pass + 1))
  else echo "  FAIL  $1 (기대 $2, 실제 ${got}) ${out}"; fail=$((fail + 1)); fi
}
check_in '재귀 grep -r 하위에 .env' ask "${tmp}/with-env" 'grep -r TOKEN .'
check_in '재귀 grep -rn 폴더 없이' ask "${tmp}/with-env" 'grep -rn TOKEN'
check_in '재귀 grep -R 폴더 지정' ask "${tmp}" 'grep -R "TOKEN" with-env'
check_in '재귀 --recursive' ask "${tmp}/with-env" 'grep --recursive TOKEN .'
check_in '재귀 secrets 폴더' ask "${tmp}/with-secrets" 'grep -r TOKEN .'
check_in '재귀 rg --hidden' ask "${tmp}/with-env" 'rg --hidden TOKEN'
check_in '재귀 rg -uu' ask "${tmp}/with-env" 'rg -uu TOKEN .'
check_in '재귀 앞선 명령 뒤' ask "${tmp}/with-env" 'cd sub && grep -r TOKEN ..'
check_in '재귀 비밀 파일 없는 폴더' pass "${tmp}/clean" 'grep -r TOKEN .'
check_in '재귀 예시 파일만 있는 폴더' pass "${tmp}/example-only" 'grep -r TOKEN .'
check_in '재귀 --exclude=.env 로 뺌' pass "${tmp}/with-env" 'grep -r --exclude=.env TOKEN .'
check_in '재귀 secrets 폴더를 뺌' pass "${tmp}/with-secrets" 'grep -r --exclude-dir=secrets TOKEN .'
check_in '재귀 --include 가 비밀 파일을 안 고름' pass "${tmp}/with-env" "grep -r --include='*.py' TOKEN ."
check_in '재귀 아님' pass "${tmp}/with-env" 'grep TOKEN a.txt'
check_in '재귀 파일만 지정' pass "${tmp}/with-env" 'grep -r TOKEN ../clean/src/a.py'
check_in '재귀 rg 기본은 숨김 제외' pass "${tmp}/with-env" 'rg TOKEN'
check_in '재귀 깨끗한 폴더만 지정' pass "${tmp}" 'grep -r TOKEN clean'

# PowerShell 도구(2026-12-26, Issue #347)
check_ps() { # $1: 이름, $2: 기대, $3: cwd, $4: 명령
  local out got=pass
  out="$(PYTHONIOENCODING=utf-8 "${PY}" -c 'import json,sys; print(json.dumps({"tool_name":"PowerShell","cwd":sys.argv[2],"tool_input":{"command":sys.argv[1]}}, separators=(",",":")))' "$4" "$3" |
    bash drafts/hooks/secret-read-check.sh)"
  case "${out}" in *'"ask"'*) got=ask ;; esac
  if [[ "${got}" == "$2" ]]; then echo "  ok    $1"; pass=$((pass + 1))
  else echo "  FAIL  $1 (기대 $2, 실제 ${got}) ${out}"; fail=$((fail + 1)); fi
}
e="${tmp}/with-env/sub"; c="${tmp}/clean"
check_ps 'PS Get-Content .env' ask "$c" 'Get-Content .env'
check_ps 'PS 소문자·대문자 이름' ask "$c" 'get-content .ENV'
check_ps 'PS 별칭 gc 와 백슬래시 경로' ask "$c" 'gc ..\app\.env.local'
check_ps 'PS 변수에 담기' ask "$c" '$x = Get-Content -Raw -Path ".env"'
check_ps 'PS 블록 안' ask "$c" 'if ($true) { cat .env }'
check_ps 'PS Select-String 대상' ask "$c" 'Select-String TOKEN .env'
check_ps 'PS 파이프로 이름 넘김' ask "$c" 'Get-ChildItem .env | Get-Content'
check_ps 'PS 복사 원본' ask "$c" 'Copy-Item .env backup.txt'
check_ps 'PS .NET 읽기' ask "$c" '[IO.File]::ReadAllText(".env")'
check_ps 'PS secrets 폴더' ask "$c" 'Get-Content secrets\a.txt'
check_ps 'PS SSH 개인키' ask "$c" 'Get-Content ~\.ssh\id_ed25519'
check_ps 'PS 와일드카드 .en*' ask "$c" 'Get-Content .en*'
check_ps 'PS * 가 점 파일에 맞음' ask "$e" 'Select-String TOKEN *'
check_ps 'PS *.env' ask "$e" 'Get-Content *.env'
check_ps 'PS 재귀 파이프' ask "${tmp}/with-env" 'Get-ChildItem -Recurse -File | Select-String TOKEN'
check_ps 'PS 재귀 줄임말' ask "${tmp}" 'gci with-env -r | sls TOKEN'
check_ps 'PS 안의 python -c' ask "$c" 'python -c "open(\".env\")"'
check_ps 'PS here-string python' ask "$c" $'@\'\nprint(open(".env").read())\n\'@ | python -'
check_ps 'PS grep -r' ask "${tmp}/with-env" 'grep -r TOKEN .'
check_ps 'PS 예시 파일' pass "$c" 'Get-Content .env.example'
check_ps 'PS 찾는 말이 .env' pass "$c" 'Select-String -Pattern ".env" README.md'
check_ps 'PS 첫 자리 찾는 말' pass "$c" 'Select-String "\.env" README.md'
check_ps 'PS 복사 목적지' pass "$c" 'Copy-Item .env.example .env'
check_ps 'PS 환경 변수' pass "$c" 'Get-Content "$env:USERPROFILE\a.txt"'
check_ps 'PS 존재 확인은 읽기 아님' pass "$c" 'Test-Path .env'
check_ps 'PS 쓰기는 읽기 아님' pass "$c" 'Set-Content .env A=1'
check_ps 'PS 문구만' pass "$c" 'Write-Output "Get-Content .env"'
check_ps 'PS here-string 문서' pass "$c" $'@\'\nGet-Content .env\n\'@ | Set-Content a.md'
check_ps 'PS * 인데 비밀 파일 없음' pass "$c" 'Select-String TOKEN *'
check_ps 'PS *.md' pass "$e" 'Get-Content *.md'
check_ps 'PS 재귀 깨끗한 폴더' pass "$c" 'Get-ChildItem -Recurse | Select-String TOKEN'
check_ps 'PS 재귀 목록만' pass "${tmp}/with-env" 'Get-ChildItem -Recurse'
check_ps 'PS 재귀 -Filter' pass "${tmp}/with-env" 'Get-ChildItem -Recurse -Filter *.py | Select-String TOKEN'
check_ps 'PS 재귀 -Exclude' pass "${tmp}/with-env" 'Get-ChildItem -Recurse -Exclude .env | Select-String TOKEN'

echo "결과: pass=${pass} fail=${fail}"
[[ "${fail}" -eq 0 ]]
