# 실제 PC에서 실행: 겹침 감지 시험(busy.wsb)에 쓸 Git·Python 설치 파일을 tests\sandbox\cache에 받는다(Issue #344).
#   powershell -ExecutionPolicy Bypass -File tests\sandbox\fetch-installers.ps1
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$cache = Join-Path $PSScriptRoot 'cache'
New-Item -ItemType Directory -Force -Path $cache | Out-Null

function Get-File($url, $name) {
  Write-Host "받는 중: $name"
  & curl.exe -sS -L --fail -o (Join-Path $cache $name) $url
  if ($LASTEXITCODE -ne 0) { throw "내려받기 실패($name, curl 종료 코드 $LASTEXITCODE)" }
  $sig = Get-AuthenticodeSignature (Join-Path $cache $name)
  if ($sig.Status -ne 'Valid') { throw "서명 확인 실패($name): $($sig.Status)" }
  Write-Host ('  서명 확인: ' + $sig.SignerCertificate.Subject.Split(',')[0])
}

$rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/git-for-windows/git/releases/latest' -UserAgent 'claude-config-installer'
$asset = $rel.assets | Where-Object { $_.name -match '^Git-.*-64-bit\.exe$' } | Select-Object -First 1
Get-File $asset.browser_download_url 'git-setup.exe'
Get-File 'https://www.python.org/ftp/python/3.12.10/python-3.12.10-amd64.exe' 'python-3.12.10-amd64.exe'
