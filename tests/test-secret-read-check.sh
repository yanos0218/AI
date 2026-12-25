#!/usr/bin/env bash
# drafts/hooks/secret-read-check.sh 시험(Issue #347). 명령을 실행하지 않고 판정만 본다.
#   bash tests/test-secret-read-check.sh
set -u
cd "$(dirname "${0}")/.." || exit 1
PY=""; for c in python3 python; do p="$(command -v "${c}" 2>/dev/null)" && "${p}" -c 'import sys' >/dev/null 2>&1 && { PY="${p}"; break; }; done
pass=0; fail=0

check() { # $1: 이름, $2: 기대(ask|pass), $3: 명령
  local out got=pass
  out="$(PYTHONIOENCODING=utf-8 "${PY}" -c 'import json,sys; print(json.dumps({"tool_input":{"command":sys.argv[1]}}))' "$3" |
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

echo "결과: pass=${pass} fail=${fail}"
[[ "${fail}" -eq 0 ]]
