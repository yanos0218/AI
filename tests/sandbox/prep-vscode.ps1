# Sandbox 전용: VS Code, Claude Code CLI, VS Code 확장을 자동으로 설치한다(Issue #290). vscode.wsb가 켜질 때 실행한다.
# Git과 Python은 설치하지 않는다(그 상태가 시험 조건이다).
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
if ($env:USERNAME -ne 'WDAGUtilityAccount') { Write-Host 'Windows Sandbox 전용 스크립트라 실행하지 않음'; return }
try {
  # 실제 PC에서 fetch-cache.ps1로 복사해 둔 프로그램을 그대로 옮긴다(내려받기·설치 없음)
  $cache = Join-Path $PSScriptRoot 'cache'
  foreach ($n in @('vscode\Code.exe', 'claude.exe', 'extensions')) {
    if (-not (Test-Path (Join-Path $cache $n))) { throw "cache\$n 이 없음. 실제 PC에서 fetch-cache.ps1을 먼저 실행해 주세요." }
  }

  Write-Host '1/3 VS Code 복사 중... (몇 분 걸릴 수 있음)'
  $code = Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code'
  & robocopy.exe (Join-Path $cache 'vscode') $code /E /NFL /NDL /NJH /NJS /NP
  if ($LASTEXITCODE -ge 8) { throw "VS Code 복사 실패(robocopy 종료 코드 $LASTEXITCODE)" }
  $link = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'VS Code.lnk'))
  $link.TargetPath = Join-Path $code 'Code.exe'
  $link.Save()

  Write-Host '2/3 Claude Code 복사 중...'
  $bin = Join-Path $env:USERPROFILE '.local\bin'
  New-Item -ItemType Directory -Force -Path $bin | Out-Null
  Copy-Item (Join-Path $cache 'claude.exe') $bin -Force
  $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  if (($userPath -split ';') -notcontains $bin) { [Environment]::SetEnvironmentVariable('Path', "$userPath;$bin", 'User') }

  Write-Host '3/3 VS Code 확장 복사 중...'
  & robocopy.exe (Join-Path $cache 'extensions') (Join-Path $env:USERPROFILE '.vscode\extensions') /E /NFL /NDL /NJH /NJS /NP
  if ($LASTEXITCODE -ge 8) { throw "확장 복사 실패(robocopy 종료 코드 $LASTEXITCODE)" }

  New-Item -ItemType Directory -Force -Path C:\work | Out-Null
  Write-Host '준비 끝. 순서표의 3회차 2번부터 진행해 주세요.'
} catch {
  Write-Host ('준비 실패: ' + $_.Exception.Message) -ForegroundColor Red
}
