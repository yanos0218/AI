# 실제 PC에서 실행: Sandbox 3회차에 필요한 프로그램을 이 PC의 설치본에서 tests\sandbox\cache로 복사한다(Issue #290).
# 내려받지 않는다. 로그인 정보와 사용자 설정(%APPDATA%, .claude)은 복사하지 않는다.
#   powershell -ExecutionPolicy Bypass -File tests\sandbox\fetch-cache.ps1
$ErrorActionPreference = 'Stop'
$cache = Join-Path $PSScriptRoot 'cache'
New-Item -ItemType Directory -Force -Path $cache | Out-Null

function Copy-Tree($src, $name) {
  if (-not (Test-Path $src)) { throw "이 PC에 없음: $src" }
  Write-Host "복사 중: $name"
  & robocopy.exe $src (Join-Path $cache $name) /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "복사 실패($name, robocopy 종료 코드 $LASTEXITCODE)" }
}

$code = Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code'
if (-not (Test-Path $code)) { $code = Join-Path $env:ProgramFiles 'Microsoft VS Code' }
Copy-Tree $code 'vscode'

$ext = Get-ChildItem (Join-Path $env:USERPROFILE '.vscode\extensions') -Directory -Filter 'anthropic.claude-code-*' | Sort-Object LastWriteTime | Select-Object -Last 1
if (-not $ext) { throw '이 PC에 Claude Code VS Code 확장이 없음' }
if (Test-Path (Join-Path $cache 'extensions')) { Remove-Item (Join-Path $cache 'extensions') -Recurse -Force }
Copy-Tree $ext.FullName (Join-Path 'extensions' $ext.Name)

$claude = Join-Path $env:USERPROFILE '.local\bin\claude.exe'
if (-not (Test-Path $claude)) { throw "이 PC에 claude.exe가 없음: $claude" }
Write-Host '복사 중: claude.exe'
Copy-Item $claude (Join-Path $cache 'claude.exe') -Force
Write-Host "끝: $cache"
