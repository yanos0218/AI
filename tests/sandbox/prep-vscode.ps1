# Sandbox 전용: VS Code, Claude Code CLI, VS Code 확장을 자동으로 설치한다(Issue #290). vscode.wsb가 켜질 때 실행한다.
# Git과 Python은 설치하지 않는다(그 상태가 시험 조건이다).
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
if ($env:USERNAME -ne 'WDAGUtilityAccount') { Write-Host 'Windows Sandbox 전용 스크립트라 실행하지 않음'; return }
try {
  Write-Host '1/3 VS Code 내려받아 설치 중...'
  $exe = Join-Path $env:TEMP 'vscode-setup.exe'
  # Invoke-WebRequest는 진행 표시 없이 느려서, 진행 막대가 나오는 curl.exe를 쓴다
  & curl.exe -L --fail -o $exe 'https://code.visualstudio.com/sha/download?build=stable&os=win32-x64'
  if ($LASTEXITCODE -ne 0) { throw "VS Code 내려받기 실패(curl 종료 코드 $LASTEXITCODE)" }
  Write-Host ('  내려받기 끝({0}MB). 설치 중이며 몇 분 걸릴 수 있음' -f [int]((Get-Item $exe).Length / 1MB))
  $p = Start-Process -FilePath $exe -ArgumentList '/VERYSILENT', '/NORESTART', '/SUPPRESSMSGBOXES', '/MERGETASKS=!runcode,addtopath' -PassThru
  $null = $p.Handle
  $sw = [Diagnostics.Stopwatch]::StartNew()
  while (-not $p.WaitForExit(30000)) { Write-Host ('  설치 중... ({0}초 지남)' -f [int]$sw.Elapsed.TotalSeconds) }
  if ($p.ExitCode -ne 0) { throw "VS Code 설치 실패(종료 코드 $($p.ExitCode))" }

  Write-Host '2/3 Claude Code 설치 중...'
  Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression
  $bin = Join-Path $env:USERPROFILE '.local\bin'
  $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  if (($userPath -split ';') -notcontains $bin) { [Environment]::SetEnvironmentVariable('Path', "$userPath;$bin", 'User') }

  Write-Host '3/3 VS Code 확장 설치 중...'
  & "$env:ProgramFiles\Microsoft VS Code\bin\code.cmd" --install-extension anthropic.claude-code
  if ($LASTEXITCODE -ne 0) { throw "확장 설치 실패(종료 코드 $LASTEXITCODE)" }

  New-Item -ItemType Directory -Force -Path C:\work | Out-Null
  Write-Host '준비 끝. 순서표의 3회차 2번부터 진행해 주세요.'
} catch {
  Write-Host ('준비 실패: ' + $_.Exception.Message) -ForegroundColor Red
}
