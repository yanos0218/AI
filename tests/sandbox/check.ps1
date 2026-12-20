# Windows Sandbox 시험 결과를 화면에 보여 주고 C:\results에 남긴다(Issue #344).
#   powershell -ExecutionPolicy Bypass -File C:\kit\check.ps1
param(
  [string]$Out = 'C:\results',
  [string]$Dir = (Join-Path $env:USERPROFILE '.claude')
)
$ErrorActionPreference = 'SilentlyContinue'
New-Item -ItemType Directory -Force -Path $Out | Out-Null
$lines = @()
function Add-Line($name, $value) { $script:lines += ('{0} | {1}' -f $name, $value) }

Add-Line '확인 시각' (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
Add-Line 'Windows' (Get-CimInstance Win32_OperatingSystem).Version
foreach ($n in @('git', 'python', 'winget', 'claude')) {
  $c = Get-Command $n
  Add-Line "$n 위치" $(if ($c) { $c.Source } else { '없음' })
}
$py = Join-Path $env:LOCALAPPDATA 'Programs\Python\Python312\python.exe'
Add-Line 'Python 실행(설치 폴더)' $(if (Test-Path $py) { (& $py -c 'import sys;print(sys.version.split()[0])' 2>&1) -join ' ' } else { '없음' })

$s = Get-Content (Join-Path $Dir 'settings.json') -Raw -Encoding UTF8 | ConvertFrom-Json
Add-Line '훅 등록' $(if ($s.hooks) { '있음' } else { '없음' })
Add-Line '상태줄 등록' $(if ($s.statusLine) { '있음' } else { '없음' })
Add-Line '읽기 차단' $(if ($s.permissions.blockReadsOutsideWorkingDirectories) { '켜짐' } else { '꺼짐' })
$v = Get-Content (Join-Path $Dir '.claude-config-version')
Add-Line '설치 버전' $(if ($v) { $v[1] } else { '없음' })

$lines | Set-Content (Join-Path $Out 'check.txt') -Encoding UTF8
Copy-Item (Join-Path $Dir 'settings.json') (Join-Path $Out 'settings-final.json') -Force
if (Test-Path (Join-Path $Dir 'projects')) { Copy-Item (Join-Path $Dir 'projects') $Out -Recurse -Force }
Get-ChildItem $env:TEMP -Recurse -Filter 'Python*.log' | Copy-Item -Destination $Out -Force
$lines
"저장함: $Out"
