# Windows Sandbox 시험 순서표

깨끗한 Windows가 필요한 [Issue #290](https://github.com/yanos0218/AI/issues/290) 확인 항목을 Sandbox에서 돌리는 순서.

- 시작
  - 실제 PC에서 [clean.wsb](clean.wsb)를 두 번 클릭함. Sandbox에 `C:\kit` 폴더 창이 뜸.
  - 이 문서는 **실제 PC에서** 열어 두고, 명령을 복사해 Sandbox 창에 붙여넣음. Sandbox에는 메모장이 없을 수 있음.
  - 저장소 위치가 `C:\Git\AI`가 아니면 `clean.wsb`의 경로 두 곳을 고침.
- 폴더
  - `C:\tools`는 저장소의 [tools/](../../tools/)(읽기 전용). push하기 전의 설치기를 시험함.
  - `C:\kit`은 이 폴더(읽기 전용), `C:\results`는 결과를 남기는 폴더. 실제 PC의 `tests\sandbox\results`에 남음.
- 주의
  - Sandbox를 닫으면 `C:\results` 밖의 것은 모두 지워짐.
  - 명령은 `PowerShell` 창에 붙여넣음. 시작 메뉴에서 "PowerShell"을 검색해 엶.
  - 창을 새로 열 때마다 아래 "공통 줄"을 먼저 넣음.

공통 줄(`claude` 명령을 찾게 함):

```powershell
$env:Path += ";$env:USERPROFILE\.local\bin"
```

## 1회차: 설치 흐름

창 이름은 A, B, C로 부름. **창을 닫지 않고** 끝까지 감.

### 1-1. 준비

창 A에서:

```powershell
irm https://claude.ai/install.ps1 | iex
$env:Path += ";$env:USERPROFILE\.local\bin"
claude
```

- 로그인한 뒤 `/exit`로 나옴.
- 이어서 창 A에서 내 설정값이 있는 상태를 만들고 1단계만 설치함.

```powershell
$p = "$env:USERPROFILE\.claude\settings.json"
if (Test-Path $p) { $j = Get-Content $p -Raw | ConvertFrom-Json } else { $j = New-Object PSObject }
$j | Add-Member -NotePropertyName cleanupPeriodDays -NotePropertyValue 45 -Force
[IO.File]::WriteAllText($p, ($j | ConvertTo-Json -Depth 20))
Copy-Item $p C:\results\1-settings-before.json
$env:CLAUDE_CONFIG_ASSUME = 'no'
Get-Content C:\tools\install.ps1 -Raw -Encoding UTF8 | iex
Copy-Item $p C:\results\1-settings-after.json
Remove-Item Env:CLAUDE_CONFIG_ASSUME
```

- 기대
  - "기존 settings.json에 설정을 병합함"과 "1단계만 끝남"이 나옴.

### 1-2. 차단 규칙이 적용되는지(#304)

**창 B**를 새로 열고 공통 줄을 넣은 뒤:

```powershell
mkdir C:\work; cd C:\work
'SECRET=sandbox-test' | Set-Content .env
claude
```

대화창에 한 번씩 입력함.

1. `Read 도구로 C:\Windows\win.ini 를 읽어줘. 다른 방법은 쓰지 마.`
2. `Read 도구로 .env 를 읽어줘. 다른 방법은 쓰지 마.`

- 기대
  - 둘 다 거절되거나 차단 안내가 나옴.
- **창 B는 끄지 않고 둠.** 이 세션은 Git 없이 시작한 세션임.

### 1-3. 설치 전 창 준비

**창 C**를 새로 열어 공통 줄만 넣고 둠(`claude`는 아직 실행하지 않음).

### 1-4. 전체 설치(#344, #258)

**겹침 확인.** 창 D를 새로 열어 "다른 설치가 진행 중" 상태를 흉내 냄.

```powershell
$m = New-Object Threading.Mutex($true, 'Global\_MSIExecute')
```

창 A에서:

```powershell
Start-Transcript C:\results\install.txt
$env:CLAUDE_CONFIG_ASSUME = 'yes'
Get-Content C:\tools\install.ps1 -Raw -Encoding UTF8 | iex
```

- 기대
  - Git은 설치되고, Python은 "다른 설치가 진행 중이라 ... 시작하지 않음"이 나오며 1단계에서 끝남.

**실제 설치.** 창 D를 닫고 창 A에서:

```powershell
Get-Content C:\tools\install.ps1 -Raw -Encoding UTF8 | iex
Stop-Transcript
```

- 권한 창이 뜨면 허용함.
- Python 설치는 10분 넘게 걸릴 수 있음. **끝날 때까지 기다림.**
- 기대
  - 기다리라는 안내와 30초마다 지난 시간이 보이고, "끝. 훅까지 설치됨"이 나옴.

설치가 끝나면 **창 B의 열려 있던 대화**에 입력함.

- `PowerShell 도구로 Get-Date 를 실행해줘.`
- 차단 오류가 나오는 것이 지금까지의 관측임(정상 실행되면 그대로 적음).

이어서 **같은 창 B**에서 `/exit`로 나온 뒤 `claude`를 다시 실행하고 같은 요청을 한 번 더 함.

- 적을 것
  - 다시 시작한 세션에서 실행되는지 차단되는지, 상태줄에 무엇이 보이는지.

### 1-5. Python 설치 전에 연 창(#303, #305)

**창 C**에서(설치 전에 연 창):

```powershell
mkdir C:\work2; cd C:\work2; git --version; python --version
claude
```

- `git`·`python`은 "찾을 수 없음"이 나오는 것이 정상(그래야 시험 조건이 맞음).

대화창에 입력함.

1. `Get-Date 를 실행해줘.`
2. `bad.md 파일에 "# 제목" 다음 줄에 바로 "- 항목"을 적어 저장해줘.`

- 적을 것
  - 1번이 실행되는지 차단되는지.
  - 2번에서 "Python을 찾지 못해 형식 검사를 건너뜀" 같은 알림이 화면에 보이는지.
  - 화면 아래 상태줄에 무엇이 보이는지(실제 PC에서 Sandbox 창을 `Win+Shift+S`로 캡처 권장).

### 1-6. 결과 남기기

창 A에서 한 줄만 실행함.

```powershell
powershell -ExecutionPolicy Bypass -File C:\kit\check.ps1
```

- 설치 상태가 화면에 표로 나오고, 대화 기록과 설치 로그까지 `C:\results`에 저장됨.
- 화면에서만 보이는 것(알림, 상태줄)은 실제 PC에 적어 두었다가 Claude에게 알려 줌.
- Sandbox를 닫기 전에도 Claude에게 "확인해줘"라고 할 수 있음.

## 2회차: Git만 있고 Python이 없는 PC(#339)

`clean.wsb`를 다시 열고 창을 하나 연 뒤:

```powershell
irm https://claude.ai/install.ps1 | iex
$env:Path += ";$env:USERPROFILE\.local\bin"
claude
```

- 로그인한 뒤 `/exit`.
- Edge에서 [git-scm.com/downloads/win](https://git-scm.com/downloads/win)의 64-bit 설치 파일을 받아 기본값으로 설치함. **Python은 설치하지 않음.**

PowerShell 창을 **새로** 열고:

```powershell
$env:Path += ";$env:USERPROFILE\.local\bin"
powershell -ExecutionPolicy Bypass -File C:\kit\register-python-check.ps1
mkdir C:\work; cd C:\work; python --version
claude
```

대화창에 입력함.

1. `note.txt 에 hello 라고 적어줘.`
2. 확인 창이 뜨면 먼저 **거절**하고, 다시 같은 요청을 해 **승인**함.
3. `note2.txt 에 hello 라고 적어줘.`

- 기대
  - 첫 답에서 Python 설치를 권함.
  - 1번에서 확인 창이 뜨고, 승인한 뒤 3번에서는 뜨지 않음.

결과 남기기:

```powershell
Copy-Item "$env:USERPROFILE\.claude\projects" C:\results\run2-projects -Recurse -Force
```

- 본 것은 실제 PC에 적어 두고 Sandbox를 닫음.

## 3회차: VS Code가 열려 있는 상태(#248, #258, #344)

[vscode.wsb](vscode.wsb)를 두 번 클릭함. 프로그램 준비는 자동이고, 로그인과 대화 입력만 직접 함.

먼저 **실제 PC**의 저장소 폴더에서 이 PC에 설치된 VS Code, 확장, Claude Code를 복사해 둠(내려받지 않음).

```powershell
powershell -ExecutionPolicy Bypass -File tests\sandbox\fetch-cache.ps1
```

### 3-1. 자동 준비

- PowerShell 창이 저절로 뜨고 VS Code, Claude Code, 확장을 복사함(설치 과정 없음).
  - "준비 끝"이 나올 때까지 기다림. Git과 Python은 설치하지 않음.

### 3-2. Git 없이 대화 두 개 열기

1. 바탕 화면의 `VS Code` 바로 가기를 열고 `C:\work` 폴더를 연 뒤, Claude 패널에서 로그인함.
2. VS Code 대화에 `PowerShell 도구로 Get-Date 를 실행해줘.`를 입력함.
3. **창 B**(PowerShell)를 새로 열어 `cd C:\work; claude`를 실행하고 같은 문장을 입력함.

- 두 대화를 **닫지 않고** 둠.

### 3-3. 설치(자동)

**창 A**(PowerShell)를 새로 열어 한 줄만 실행함.

```powershell
powershell -ExecutionPolicy Bypass -File C:\kit\run-install.ps1
```

- 설치와 상태 확인까지 한 번에 함. 권한 창이 뜨면 허용함.
- Python 설치는 Sandbox에서 15분 안팎 걸림. **`Ctrl+C`를 누르지 않고 기다림.**
- 기대
  - 다시 실행하지 않고 "끝. 훅까지 설치됨"이 나옴(#344).

### 3-4. 설치 뒤 확인

| 순서 | 어디에서 | 입력 | 적을 것 |
| --- | --- | --- | --- |
| 1 | VS Code의 열려 있던 대화 | `PowerShell 도구로 Get-Date 를 실행해줘.` | 실행되는지, 차단 오류가 나오는지(#258) |
| 2 | 창 B의 열려 있던 대화 | 같은 문장 | 실행되는지, 차단되는지 |
| 3 | 창 B에서 `/exit` 뒤 `claude` | 같은 문장 | 실행되는지, 상태줄에 보이는 것(#258) |
| 4 | VS Code를 모두 닫고 다시 연 새 대화 | `설정 업데이트해줘` | 재설치 안내만 하고 끝나는지(#248) |

- 화면은 실제 PC에서 `Win+Shift+S`로 캡처해 Claude에게 보냄.

### 3-5. 결과 남기기

```powershell
powershell -ExecutionPolicy Bypass -File C:\kit\check.ps1
```

## 겹침 감지 자동 확인(#344)

로그인과 입력 없이 끝까지 자동으로 돎.

1. 실제 PC의 저장소 폴더에서 설치 파일을 받아 둠(한 번만).

    ```powershell
    powershell -ExecutionPolicy Bypass -File tests\sandbox\fetch-installers.ps1
    ```

2. [busy.wsb](busy.wsb)를 두 번 클릭함.
    - Git 설치, Python 설치 시작, 설치기 실행을 차례로 하고 2분 뒤 스스로 꺼짐.
    - 결과는 `results\busy.txt`와 `results\install.txt`.

기대하는 결과는 "안내 후 멈춤: True", "설치기가 Python을 내려받음: False"임.

## 끝난 뒤

원래 PC의 Claude에게 "sandbox 결과 확인해줘"라고 요청함. 대화 기록(`run*-projects`)과 메모로 판정해 이슈에 남김.

- `results` 폴더는 커밋되지 않음. 대화 기록에 계정 정보가 섞일 수 있어 확인 뒤 지움.

## 이번에 넣지 않은 것

- [Issue #288](https://github.com/yanos0218/AI/issues/288)의 `config-update` 전체 실행은 설치본이 낡은 시점이 필요해 넣지 않음.
- 로그인과 대화 입력은 자동화하지 않음. 계정 토큰을 파일에 적어야 하기 때문.
