# Sandbox 전용: 설치기를 실행하고 화면 출력과 설치 상태를 C:\results에 남긴다(Issue #290, #344).
if ($env:USERNAME -ne 'WDAGUtilityAccount') { Write-Host 'Windows Sandbox 전용 스크립트라 실행하지 않음'; return }
Start-Transcript C:\results\install.txt | Out-Null
$env:CLAUDE_CONFIG_ASSUME = 'yes'
Get-Content C:\tools\install.ps1 -Raw -Encoding UTF8 | Invoke-Expression
Remove-Item Env:CLAUDE_CONFIG_ASSUME
Stop-Transcript | Out-Null
& (Join-Path $PSScriptRoot 'check.ps1')
