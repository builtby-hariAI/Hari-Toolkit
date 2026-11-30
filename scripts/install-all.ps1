# Installs the remaining apps in one go (run as admin). Writes progress to changelog\install-all-status.json.
# Uses winget (official source only) with silent installs. Does NOT accept license agreements on its own:
# a package that requires that is marked "needs-agreement" and skipped.
$ErrorActionPreference = 'Continue'
$root   = Join-Path $env:USERPROFILE 'Developer - Hari'
$status = Join-Path $root 'changelog\install-all-status.json'
$log    = Join-Path $root ("changelog\{0:yyyy-MM-dd_HHmm}_install-all.log" -f (Get-Date))
Start-Transcript -Path $log | Out-Null

$apps = @(
  @{id='Ollama.Ollama';               name='Ollama';                 scope='user'}
  @{id='RProject.R';                  name='R 4.6';                  scope='machine'}
  @{id='Posit.RStudio';               name='RStudio';                scope='machine'}
  @{id='Microsoft.PowerShell';        name='PowerShell 7';           scope=''}
  @{id='Proton.ProtonPass';           name='Proton Pass';            scope=''}
  @{id='Proton.ProtonMail';           name='Proton Mail';            scope=''}
  @{id='Proton.ProtonVPN';            name='Proton VPN';             scope=''}
  @{id='Proton.ProtonDrive';          name='Proton Drive';           scope=''}
  @{id='7zip.7zip';                   name='7-Zip';                  scope='machine'}
  @{id='VideoLAN.VLC';                name='VLC';                    scope='machine'}
  @{id='qBittorrent.qBittorrent';     name='qBittorrent';            scope='machine'}
  @{id='WiresharkFoundation.Wireshark'; name='Wireshark';            scope='machine'}
  @{id='Logitech.GHUB';               name='Logitech G HUB';         scope=''}
  @{id='Sonos.Controller';            name='Sonos';                  scope=''}
  @{id='namazso.PawnIO';              name='PawnIO (for FanControl)'; scope=''}
  @{id='Rem0o.FanControl';            name='FanControl';             scope=''}
  @{id='CPUID.HWMonitor';             name='HWMonitor';              scope=''}
  @{id='CPUID.CPU-Z.MSI';             name='CPU-Z';                  scope=''}
  @{id='Blizzard.BattleNet';          name='Battle.net';             scope=''}
  @{id='Ubisoft.Connect';             name='Ubisoft Connect';        scope=''}
  @{id='RockstarGames.Launcher';      name='Rockstar Launcher';      scope=''}
  @{id='Mojang.MinecraftLauncher';    name='Minecraft Launcher';     scope=''}
)
$models = @(
  'huihui_ai/qwen2.5-coder-abliterate:1.5b','huihui_ai/qwen3-abliterated:1.7b','huihui_ai/qwen2.5-abliterate:1.5b','huihui_ai/qwen3-abliterated:0.6b',
  'huihui_ai/qwen2.5-coder-abliterate:0.5b','huihui_ai/qwen2.5-abliterate:0.5b','huihui_ai/gemma3-abliterated:1b','huihui_ai/llama3.2-abliterate:1b','huihui_ai/deepseek-r1-abliterated:1.5b'
)

$state = [ordered]@{ started = (Get-Date).ToUniversalTime().ToString('o'); finished = $null; items = @() }
foreach ($a in $apps)   { $state.items += [ordered]@{ key=$a.id; name="Install $($a.name)"; status='queued'; started=$null; ended=$null; detail='' } }
$state.items += [ordered]@{ key='tidy'; name='Python aliases off, Ollama autostart off'; status='queued'; started=$null; ended=$null; detail='' }
function Save-State { $state | ConvertTo-Json -Depth 5 | Set-Content -Encoding utf8 $status }
function Set-Item2($key, $st, $detail) {
  $it = $state.items | Where-Object { $_.key -eq $key }
  $now = (Get-Date).ToUniversalTime().ToString('o')
  if ($st -eq 'running') { $it.started = $now } else { $it.ended = $now }
  $it.status = $st; if ($detail) { $it.detail = $detail }; Save-State
}
Save-State

# --- Models run in PARALLEL with the app installs (separate job, own status file) ---
$modelsJob = $null
function Start-ModelPulls {
  $script:modelsJob = Start-Job -ArgumentList $models, (Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'), [Environment]::GetEnvironmentVariable('OLLAMA_MODELS','User'), (Join-Path $root 'changelog\install-models-status.json') -ScriptBlock {
    param($models, $ollama, $modelDir, $file)
    $env:OLLAMA_MODELS = $modelDir
    $items = @(); foreach ($m in $models) { $items += [ordered]@{ key="model:$m"; name="Pull model $($m -replace 'huihui_ai/','')"; status='queued'; started=$null; ended=$null; detail='' } }
    function Save { $items | ConvertTo-Json -Depth 4 | Set-Content -Encoding utf8 $file }
    Save
    Get-Process 'ollama*' -ErrorAction SilentlyContinue | Stop-Process -Force
    $srv = Start-Process $ollama -ArgumentList 'serve' -WindowStyle Hidden -PassThru
    Start-Sleep -Seconds 5
    foreach ($it in $items) {
      $m = $it.key.Substring(6)
      $it.status = 'running'; $it.started = (Get-Date).ToUniversalTime().ToString('o'); $it.detail = 'Downloading'; Save
      & $ollama pull $m *> $null
      $it.ended = (Get-Date).ToUniversalTime().ToString('o')
      if ($LASTEXITCODE -eq 0) { $it.status = 'done'; $it.detail = 'Pulled' } else { $it.status = 'failed'; $it.detail = 'Not on Ollama or download failed' }
      Save
    }
    & $ollama list
    Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue
  }
}

# --- Apps ---
foreach ($a in $apps) {
  Set-Item2 $a.id 'running' 'Downloading and installing'
  Write-Host "`n=== $($a.name) ($($a.id)) ===" -ForegroundColor Cyan
  $wargs = @('install','--id',$a.id,'-e','--source','winget','--silent','--disable-interactivity')
  if ($a.scope) { $wargs += @('--scope', $a.scope) }
  $out = & winget @wargs 2>&1 | Out-String
  $code = $LASTEXITCODE
  Write-Host ($out -split "`n" | Where-Object { $_ -match 'Success|install|agree|error|fail|found' } | Select-Object -Last 4 | Out-String)
  if ($code -eq 0 -or $out -match 'Successfully installed') { Set-Item2 $a.id 'done' 'Installed' }
  elseif ($out -match 'already installed|No available upgrade') { Set-Item2 $a.id 'done' 'Already installed' }
  elseif ($out -match 'agreement') { Set-Item2 $a.id 'failed' 'Needs you to accept its licence; skipped' }
  else { Set-Item2 $a.id 'failed' ("winget exit $code") }
  if ($a.id -eq 'Ollama.Ollama' -and (Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'))) { Write-Host 'Starting model downloads in parallel...' -ForegroundColor Cyan; Start-ModelPulls }
}

# --- Wait for the parallel model downloads ---
if ($modelsJob) { Write-Host "`nWaiting for model downloads to finish..." -ForegroundColor Cyan; Receive-Job $modelsJob -Wait -AutoRemoveJob }
else { Write-Host 'Ollama did not install, so no models were pulled.' -ForegroundColor Yellow }

# --- Tidy ---
Set-Item2 'tidy' 'running' ''
$lnk = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup\Ollama.lnk'
if (Test-Path $lnk) { Move-Item $lnk (Join-Path $root 'changelog\Ollama-startup.lnk.bak') -Force; Write-Host 'Ollama autostart removed (shortcut backed up in changelog).' }
foreach ($alias in 'python.exe','python3.exe') {
  $p = Join-Path $env:LOCALAPPDATA "Microsoft\WindowsApps\$alias"
  if (Test-Path $p) { Remove-Item $p -Force; Write-Host "App Installer alias removed: $alias" }
}
Set-Item2 'tidy' 'done' 'Done (undo: Settings > Apps > App execution aliases)'

$state.finished = (Get-Date).ToUniversalTime().ToString('o'); Save-State
Write-Host "`nAll done. Summary:" -ForegroundColor Green
$state.items | ForEach-Object { '{0,-8} {1}  {2}' -f $_.status, $_.name, $_.detail }
Stop-Transcript | Out-Null
