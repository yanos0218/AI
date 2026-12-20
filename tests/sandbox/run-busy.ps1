# Sandbox 전용: 실제 Python 설치가 도는 중에 설치기가 Python 설치를 시작하지 않는지 자동으로 확인한다(Issue #344).
# busy.wsb가 켜질 때 실행한다. 결과는 C:\results에 남기고 2분 뒤 Sandbox를 끈다.
if ($env:USERNAME -ne 'WDAGUtilityAccount') { Write-Host 'Windows Sandbox 전용 스크립트라 실행하지 않음'; return }
$ErrorActionPreference = 'Stop'
$out = 'C:\results\busy.txt'
function Note($m) { $line = (Get-Date -Format 'HH:mm:ss') + ' ' + $m; Write-Host $line; Add-Content $out $line -Encoding UTF8 }
try {
  $cache = Join-Path $PSScriptRoot 'cache'
  foreach ($n in @('git-setup.exe', 'python-3.12.10-amd64.exe')) {
    Copy-Item (Join-Path $cache $n) (Join-Path $env:TEMP $n) -Force
  }
  Note '1/3 Git 설치'
  $g = Start-Process (Join-Path $env:TEMP 'git-setup.exe') -ArgumentList '/VERYSILENT', '/NORESTART', '/SUPPRESSMSGBOXES' -Wait -PassThru
  Note "Git 설치 종료 코드 $($g.ExitCode)"

  Note '2/3 Python 설치를 먼저 시작(끝나기를 기다리지 않음)'
  $first = Start-Process (Join-Path $env:TEMP 'python-3.12.10-amd64.exe') -ArgumentList '/quiet', 'InstallAllUsers=0', 'PrependPath=1', 'Include_launcher=0', 'Include_test=0' -PassThru
  Start-Sleep -Seconds 30
  Note "먼저 시작한 설치가 도는 중: $(-not $first.HasExited)"

  Note '3/3 설치기 실행'
  Start-Transcript C:\results\install.txt | Out-Null
  $env:CLAUDE_CONFIG_ASSUME = 'yes'
  Get-Content C:\tools\install.ps1 -Raw -Encoding UTF8 | Invoke-Expression
  Remove-Item Env:CLAUDE_CONFIG_ASSUME
  Stop-Transcript | Out-Null

  $log = Get-Content C:\results\install.txt -Raw
  Note "안내 후 멈춤: $($log -match '다른 설치가 진행 중이라 Python 3 설치를 시작하지 않음')"
  Note "설치기가 Python을 내려받음: $($log -match 'Python 3 설치 파일 내려받는 중')"
  Note "설치기 종료 시점에 먼저 시작한 설치가 도는 중: $(-not $first.HasExited)"
  Note '끝'
} catch {
  Note ('실패: ' + $_.Exception.Message)
}
Write-Host '2분 뒤 Sandbox가 꺼집니다.'
& shutdown.exe /s /t 120
