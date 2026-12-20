# Sandbox test only: download the python-check draft hook (Issue #339) and register it in settings.json.
# Keep this file ASCII: Windows PowerShell 5.1 reads UTF-8 without BOM as ANSI.
# Do not run on a real PC: it rewrites PreToolUse/PostToolUse/SessionStart hooks.
param([string]$Dir = (Join-Path $env:USERPROFILE '.claude'))
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$hooks = Join-Path $Dir 'hooks'
New-Item -ItemType Directory -Force -Path $hooks | Out-Null
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/yanos0218/AI/main/drafts/hooks/python-check.sh' -OutFile (Join-Path $hooks 'python-check.sh') -UseBasicParsing

$path = Join-Path $Dir 'settings.json'
$cfg = New-Object PSObject
if (Test-Path $path) { $cfg = Get-Content $path -Raw -Encoding UTF8 | ConvertFrom-Json }

function New-Entry($matcher, $mode) {
  $h = @{ type = 'command'; command = "bash ~/.claude/hooks/python-check.sh $mode"; timeout = 30 }
  return @{ matcher = $matcher; hooks = @($h) }
}
$tools = 'Bash|PowerShell|Edit|Write|MultiEdit|NotebookEdit'
$value = @{
  SessionStart       = @(New-Entry 'startup' 'start')
  PreToolUse         = @(New-Entry $tools 'pre')
  PostToolUse        = @(New-Entry $tools 'post')
  PostToolUseFailure = @(New-Entry $tools 'post')
}
$cfg | Add-Member -NotePropertyName hooks -NotePropertyValue $value -Force
[IO.File]::WriteAllText($path, ($cfg | ConvertTo-Json -Depth 20), (New-Object System.Text.UTF8Encoding($false)))
Write-Host "registered: $path"
