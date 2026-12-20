# tools/install.ps1 test for CI (Windows PowerShell 5.1) - Issue #249
#   powershell -File tests/test-install-ps1.ps1   (run from the repo root)
# ASCII only on purpose: Windows PowerShell 5.1 reads a BOM-less UTF-8 .ps1 as ANSI and garbles non-ASCII text.
# So this test judges by state (files, settings.json content), never by Korean messages.
# Scenario A runs everywhere (bash hidden), scenario B needs the real Git for Windows + Python of the runner.
$ErrorActionPreference = 'Stop'
$repo = (Get-Location).Path
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('ccfg-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
$script:pass = 0
$script:fail = 0
function Ok($m) { $script:pass++; Write-Host "  ok   $m" }
function Bad($m) { $script:fail++; Write-Host "  FAIL $m" }
function Check($cond, $m) { if ($cond) { Ok $m } else { Bad $m } }

$zip = Join-Path $tmp 'pkg.zip'
& git archive --format=zip --prefix=AI-test/ HEAD -o $zip
if ($LASTEXITCODE -ne 0) { throw 'git archive failed' }
# the installer is run the way users run it (iex of the decoded text), not as a .ps1 file
$installer = [IO.File]::ReadAllText((Join-Path (Join-Path $repo 'tools') 'install.ps1'), (New-Object System.Text.UTF8Encoding($false)))

function Set-Env($name, $value) { [Environment]::SetEnvironmentVariable($name, $value, 'Process') }

function Invoke-Installer($dir, $isolate) {
  $names = @('CLAUDE_CONFIG_DIR', 'CLAUDE_CONFIG_ZIP', 'CLAUDE_CONFIG_ASSUME', 'ProgramFiles', 'ProgramFiles(x86)', 'LOCALAPPDATA', 'Path')
  $saved = @{}
  foreach ($n in $names) { $saved[$n] = [Environment]::GetEnvironmentVariable($n, 'Process') }
  try {
    # forward slashes so the Git Bash side of install.sh gets a path it understands
    Set-Env 'CLAUDE_CONFIG_DIR' ($dir -replace '\\', '/')
    Set-Env 'CLAUDE_CONFIG_ZIP' $zip
    Set-Env 'CLAUDE_CONFIG_ASSUME' 'no'
    if ($isolate) {
      # hide Git for Windows: installer looks at ProgramFiles, LOCALAPPDATA and git.exe on PATH
      $empty = Join-Path $tmp 'empty'
      New-Item -ItemType Directory -Force -Path $empty | Out-Null
      Set-Env 'ProgramFiles' $empty
      Set-Env 'ProgramFiles(x86)' $empty
      Set-Env 'LOCALAPPDATA' $empty
      $sep = [IO.Path]::PathSeparator
      $kept = @($saved['Path'] -split [regex]::Escape($sep)) | Where-Object { $_ -and ($_ -notmatch '[\\/]Git([\\/]|$)') }
      Set-Env 'Path' ($kept -join $sep)
    }
    return (Invoke-Expression $installer *>&1 | Out-String)
  } finally {
    foreach ($n in $names) { Set-Env $n $saved[$n] }
  }
}

function Read-Settings($dir) {
  $p = Join-Path $dir 'settings.json'
  if (-not (Test-Path $p)) { return $null }
  $bytes = [IO.File]::ReadAllBytes($p)
  $bom = ($bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191)
  $obj = [Text.Encoding]::UTF8.GetString($bytes) | ConvertFrom-Json
  return @{ Bom = $bom; Obj = $obj }
}

Write-Host "PowerShell $($PSVersionTable.PSVersion)"

Write-Host '== A: no bash (phase 1 only)'
$a = Join-Path $tmp 'a'
$null = Invoke-Installer $a $true
Check ((Test-Path (Join-Path $a 'CLAUDE.md')) -and (Test-Path (Join-Path (Join-Path $a 'skills') 'config-update')) -and (Test-Path (Join-Path (Join-Path $a 'hooks') 'git-guardrails.sh'))) 'CLAUDE.md, skills and hooks files copied'
$s = Read-Settings $a
Check ($null -ne $s) 'settings.json created'
if ($s) {
  Check (-not $s.Bom) 'settings.json has no BOM'
  $props = @($s.Obj.PSObject.Properties | ForEach-Object { $_.Name })
  Check (($props -notcontains 'hooks') -and ($props -notcontains 'statusLine')) 'settings.json has no hooks and no statusLine'
  Check (@($s.Obj.permissions.allow).Count -gt 0) 'settings.json keeps permissions.allow'
}

Write-Host '== C: no bash, existing settings.json is merged (Issue #304)'
$noBom = New-Object System.Text.UTF8Encoding($false)
$c = Join-Path $tmp 'c'
New-Item -ItemType Directory -Force -Path $c | Out-Null
$cPath = Join-Path $c 'settings.json'
# single-item lists on purpose: Windows PowerShell 5.1 can collapse them into scalars
$userJson = '{"theme":"dark","model":"user-model","env":{"MY_KEY":"1"},"permissions":{"allow":["Bash(mytool*)"],"ask":[],"blockReadsOutsideWorkingDirectories":false,"additionalDirectories":["C:/mine"]},"hooks":{"Stop":[{"hooks":[{"type":"command","command":"echo hi"}]}]}}'
[IO.File]::WriteAllText($cPath, $userJson, $noBom)
$null = Invoke-Installer $c $true
$base = [IO.File]::ReadAllText((Join-Path (Join-Path $repo 'base') 'settings.example.json'), $noBom) | ConvertFrom-Json
$s = Read-Settings $c
$o = $s.Obj
$raw = [IO.File]::ReadAllText($cPath, $noBom)
Check (-not $s.Bom) 'merged settings.json has no BOM'
Check (($o.theme -eq 'dark') -and ($o.env.MY_KEY -eq '1')) 'user keys kept'
Check (($o.model -eq $base.model) -and ($o.language -eq $base.language) -and ($o.env.CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH -eq '1')) 'base model, language and env applied'
$allow = @($o.permissions.allow)
Check (($allow[0] -ceq 'Bash(mytool*)') -and ($allow.Count -eq (@($base.permissions.allow).Count + 1))) 'allow list is a union, user entry first'
Check (@($o.permissions.deny).Count -eq @($base.permissions.deny).Count) 'deny rules added'
Check ($o.permissions.blockReadsOutsideWorkingDirectories -eq $true) 'read blocking turned on'
$dirs = @($o.permissions.additionalDirectories)
Check (($dirs.Count -eq 3) -and ($dirs[0] -ceq 'C:/mine')) 'additionalDirectories keeps the user entry and adds two'
Check (($raw -match '"Stop":\s*\[') -and ($raw -match '"ask":\s*\[') -and ($raw -match '"echo hi"')) 'single and empty lists stay lists, user hook kept'
Check (($raw -notmatch 'git-guardrails') -and ($raw -notmatch '"statusLine"')) 'no base hooks and no statusLine'
$backups = @(Get-ChildItem (Join-Path $c 'backups') -Recurse -Filter 'settings.json' -ErrorAction SilentlyContinue)
Check (($backups.Count -eq 1) -and ([IO.File]::ReadAllText($backups[0].FullName) -ceq $userJson)) 'original settings.json backed up'
$null = Invoke-Installer $c $true
Check ([IO.File]::ReadAllText($cPath, $noBom) -ceq $raw) 'second run changes nothing'

# parity: phase 1 merge must give the same permissions, env and scalar keys as settings_merge.py
$py = $null
foreach ($n in @('python', 'python3')) {
  $cmd = Get-Command $n -ErrorAction SilentlyContinue
  if (-not $cmd) { continue }
  try { $null = & $cmd.Source -c 'import sys' 2>$null; if ($LASTEXITCODE -eq 0) { $py = $cmd.Source; break } } catch {}
}
if ($py) {
  $pPath = Join-Path $c 'parity.json'
  [IO.File]::WriteAllText($pPath, $userJson, $noBom)
  $src = Join-Path (Join-Path (Join-Path $c '.config-source') 'base') 'settings.example.json'
  $null = & $py (Join-Path (Join-Path $repo 'tools') 'settings_merge.py') install $pPath $src
  $p = [IO.File]::ReadAllText($pPath, $noBom) | ConvertFrom-Json
  $diff = @()
  foreach ($k in @('permissions', 'env', 'model', 'effortLevel', 'modelSettings', 'language', '$schema')) {
    if (($p.$k | ConvertTo-Json -Depth 20 -Compress) -cne ($o.$k | ConvertTo-Json -Depth 20 -Compress)) { $diff += $k }
  }
  Check ($diff.Count -eq 0) "same result as settings_merge.py $($diff -join ',')"
} else {
  Write-Host '  skip parity: no python'
}

# the file Claude Code writes on first run: no permissions and no env at all
$f = Join-Path $tmp 'first-run'
New-Item -ItemType Directory -Force -Path $f | Out-Null
[IO.File]::WriteAllText((Join-Path $f 'settings.json'), '{"autoUpdatesChannel":"latest","theme":"auto"}', $noBom)
$null = Invoke-Installer $f $true
$o = (Read-Settings $f).Obj
Check (($o.theme -eq 'auto') -and (@($o.permissions.allow).Count -eq @($base.permissions.allow).Count) -and (@($o.permissions.additionalDirectories).Count -eq 2) -and ($o.permissions.blockReadsOutsideWorkingDirectories -eq $true)) 'first-run settings.json gets the permission rules'

Write-Host '== D: no bash, unreadable settings.json is left alone'
foreach ($bad in @('{ broken', '[1]', '{"permissions":{"allow":"x"}}')) {
  $d = Join-Path $tmp ('d' + [guid]::NewGuid().ToString('N').Substring(0, 4))
  New-Item -ItemType Directory -Force -Path $d | Out-Null
  [IO.File]::WriteAllText((Join-Path $d 'settings.json'), $bad, $noBom)
  $null = Invoke-Installer $d $true
  Check (([IO.File]::ReadAllText((Join-Path $d 'settings.json')) -ceq $bad) -and (Test-Path (Join-Path $d '.claude-config-version'))) "unchanged and install continues: $bad"
}

if ([Environment]::OSVersion.Platform -eq 'Win32NT') {
  Write-Host '== B: real Git for Windows + Python (phase 2)'
  $b = Join-Path $tmp 'b'
  $null = Invoke-Installer $b $false
  $s = Read-Settings $b
  Check ($null -ne $s) 'settings.json created'
  if ($s) {
    $props = @($s.Obj.PSObject.Properties | ForEach-Object { $_.Name })
    Check (($props -contains 'hooks') -and ($props -contains 'statusLine')) 'hooks and statusLine merged by install.sh'
  }
  $vf = Join-Path $b '.claude-config-version'
  $lines = if (Test-Path $vf) { [IO.File]::ReadAllLines($vf) } else { @() }
  Check (($lines.Count -ge 2) -and ($lines[1] -eq 'local')) 'version file records the release tag (CLAUDE_CONFIG_BASE_VER)'
} else {
  Write-Host '== B: skipped (not Windows)'
}

if ([Environment]::OSVersion.Platform -eq 'Win32NT') {
  Write-Host '== E: busy detection and installer exit codes (Issue #344)'
  # take only the two functions from install.ps1; nothing is downloaded or installed
  $ast = [System.Management.Automation.Language.Parser]::ParseInput($installer, [ref]$null, [ref]$null)
  $fns = $ast.FindAll({ param($n) ($n -is [System.Management.Automation.Language.FunctionDefinitionAst]) -and (@('Install-Exe', 'Test-InstallBusy') -contains $n.Name) }, $true)
  Check (@($fns).Count -eq 2) 'Install-Exe and Test-InstallBusy found'
  foreach ($fn in $fns) { Invoke-Expression $fn.Extent.Text }
  $script:said = @()
  function Say($m) { $script:said += $m }
  $ts = 'test'

  Check (-not (Test-InstallBusy)) 'idle machine is not busy'
  $holder = Start-Process powershell -PassThru -WindowStyle Hidden -ArgumentList '-NoProfile', '-Command', "`$m = New-Object Threading.Mutex(`$true, 'Global\_MSIExecute'); Start-Sleep 60"
  $busy = $false
  for ($i = 0; ($i -lt 100) -and (-not $busy); $i++) { Start-Sleep -Milliseconds 200; $busy = Test-InstallBusy }
  Check $busy 'another installation is detected'
  Stop-Process -Id $holder.Id -Force
  $holder.WaitForExit()

  function Invoke-WebRequest { param($Uri, $OutFile, [switch]$UseBasicParsing, $UserAgent) [IO.File]::WriteAllText($OutFile, $script:fake) }
  $script:fake = "@exit /b 0`r`n"
  Check ((Install-Exe 'Python 3' 'http://test/fake.cmd' $null @('x')) -eq $true) 'exit code 0 is success'
  $script:fake = "@exit /b 1618`r`n"
  $script:said = @()
  Check (((Install-Exe 'Python 3' 'http://test/fake.cmd' $null @('x')) -eq $false) -and (($script:said -join ' ') -match '1618')) 'exit code 1618 is failure and reported'
  # longer than one 30s wait, so the progress line must appear
  $script:fake = "@ping -n 35 127.0.0.1 >nul`r`n@exit /b 0`r`n"
  $script:said = @()
  Check ((Install-Exe 'Python 3' 'http://test/fake.cmd' $null @('x')) -eq $true) 'long install is waited for'
  Check ($script:said.Count -ge 4) 'progress line printed while waiting'
}

Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "result: $($script:pass) passed, $($script:fail) failed"
if ($script:fail -gt 0) { exit 1 }
