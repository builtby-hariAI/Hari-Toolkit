# Built by Hari - MIT License
#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Installs a list of apps in one go with winget (official source only, silent), plus optional Ollama model pulls.
.DESCRIPTION
  Admin. Supports -WhatIf. Does NOT accept licence agreements on its own: a package that needs that is marked
  failed and skipped. Progress goes to <LogDir>\install-all-status.json. Edit $Apps below (or pass -Apps).
  Opt-in tidy steps (off by default): -RemoveOllamaAutostart moves the Ollama Startup shortcut into LogDir
  (undo: move it back); -RemovePythonAliases deletes the python.exe/python3.exe App Installer aliases
  (undo: Settings > Apps > Advanced app settings > App execution aliases).
  Undo for installs: Settings > Apps (or winget uninstall --id <id>).
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$LogDir = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog'),
    [hashtable[]]$Apps = @(
        @{id='Ollama.Ollama';               name='Ollama';                  scope='user'}
        @{id='RProject.R';                  name='R';                       scope='machine'}
        @{id='Posit.RStudio';               name='RStudio';                 scope='machine'}
        @{id='Microsoft.PowerShell';        name='PowerShell 7';            scope=''}
        @{id='Proton.ProtonPass';           name='Proton Pass';             scope=''}
        @{id='Proton.ProtonMail';           name='Proton Mail';             scope=''}
        @{id='Proton.ProtonVPN';            name='Proton VPN';              scope=''}
        @{id='Proton.ProtonDrive';          name='Proton Drive';            scope=''}
        @{id='7zip.7zip';                   name='7-Zip';                   scope='machine'}
        @{id='VideoLAN.VLC';                name='VLC';                     scope='machine'}
        @{id='qBittorrent.qBittorrent';     name='qBittorrent';             scope='machine'}
        @{id='WiresharkFoundation.Wireshark'; name='Wireshark';             scope='machine'}
        @{id='Logitech.GHUB';               name='Logitech G HUB';          scope=''}
        @{id='Sonos.Controller';            name='Sonos';                   scope=''}
        @{id='namazso.PawnIO';              name='PawnIO (for FanControl)'; scope=''}
        @{id='Rem0o.FanControl';            name='FanControl';              scope=''}
        @{id='CPUID.HWMonitor';             name='HWMonitor';               scope=''}
        @{id='CPUID.CPU-Z.MSI';             name='CPU-Z';                   scope=''}
        @{id='Blizzard.BattleNet';          name='Battle.net';              scope=''}
        @{id='Ubisoft.Connect';             name='Ubisoft Connect';         scope=''}
        @{id='RockstarGames.Launcher';      name='Rockstar Launcher';       scope=''}
        @{id='Mojang.MinecraftLauncher';    name='Minecraft Launcher';      scope=''}
    ),
    [string[]]$Models = @(
        'huihui_ai/qwen2.5-coder-abliterate:1.5b', 'huihui_ai/qwen3-abliterated:1.7b', 'huihui_ai/qwen2.5-abliterate:1.5b',
        'huihui_ai/qwen3-abliterated:0.6b', 'huihui_ai/qwen2.5-coder-abliterate:0.5b', 'huihui_ai/qwen2.5-abliterate:0.5b',
        'huihui_ai/gemma3-abliterated:1b', 'huihui_ai/llama3.2-abliterate:1b', 'huihui_ai/deepseek-r1-abliterated:1.5b'
    ),
    [string]$OllamaPath = (Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'),
    [switch]$SkipModels,
    [switch]$RemoveOllamaAutostart,
    [switch]$RemovePythonAliases
)
$ErrorActionPreference = 'Continue'
New-Item -ItemType Directory -Force -Path $LogDir -WhatIf:$false | Out-Null
$status = Join-Path $LogDir 'install-all-status.json'
Start-Transcript -Path (Join-Path $LogDir ("{0:yyyy-MM-dd_HHmm}_install-all.log" -f (Get-Date))) | Out-Null

$state = [ordered]@{ started = (Get-Date).ToUniversalTime().ToString('o'); finished = $null; items = @() }
foreach ($a in $Apps) { $state.items += [ordered]@{ key=$a.id; name="Install $($a.name)"; status='queued'; started=$null; ended=$null; detail='' } }
$state.items += [ordered]@{ key='tidy'; name='Optional tidy steps'; status='queued'; started=$null; ended=$null; detail='' }
function Save-State { $state | ConvertTo-Json -Depth 5 | Set-Content -Encoding utf8 -Path $status -WhatIf:$false }
function Write-ItemState($key, $st, $detail) {
    $it = $state.items | Where-Object { $_.key -eq $key }
    $now = (Get-Date).ToUniversalTime().ToString('o')
    if ($st -eq 'running') { $it.started = $now } else { $it.ended = $now }
    $it.status = $st; if ($detail) { $it.detail = $detail }
    Save-State
}
Save-State

# Models are pulled in a background job, in parallel with the app installs (own status file).
$script:modelsJob = $null
function Invoke-ModelPull {
    $modelDir = [Environment]::GetEnvironmentVariable('OLLAMA_MODELS', 'User')
    $file = Join-Path $LogDir 'install-models-status.json'
    $script:modelsJob = Start-Job -ScriptBlock {
        $models = $using:Models; $ollama = $using:OllamaPath; $modelDir = $using:modelDir; $file = $using:file
        if ($modelDir) { $env:OLLAMA_MODELS = $modelDir }
        $items = @(); foreach ($m in $models) { $items += [ordered]@{ key="model:$m"; name="Pull model $($m -replace 'huihui_ai/','')"; status='queued'; started=$null; ended=$null; detail='' } }
        function Save { $items | ConvertTo-Json -Depth 4 | Set-Content -Encoding utf8 -Path $file }
        Save
        # Only start (and later stop) a server if none is running; never kill one the user already has.
        $srv = $null
        if (-not (Get-Process -Name 'ollama' -ErrorAction SilentlyContinue)) {
            $srv = Start-Process -FilePath $ollama -ArgumentList 'serve' -WindowStyle Hidden -PassThru
            Start-Sleep -Seconds 5
        }
        foreach ($it in $items) {
            $m = $it.key.Substring(6)
            $it.status = 'running'; $it.started = (Get-Date).ToUniversalTime().ToString('o'); $it.detail = 'Downloading'; Save
            & $ollama pull $m *> $null
            $it.ended = (Get-Date).ToUniversalTime().ToString('o')
            if ($LASTEXITCODE -eq 0) { $it.status = 'done'; $it.detail = 'Pulled' } else { $it.status = 'failed'; $it.detail = 'Not on Ollama or download failed' }
            Save
        }
        & $ollama list
        if ($srv) { Stop-Process -Id $srv.Id -ErrorAction SilentlyContinue }
    }
}

try {
    # --- Apps ---
    foreach ($a in $Apps) {
        if (-not $PSCmdlet.ShouldProcess("$($a.name) ($($a.id))", 'winget install')) { Write-ItemState $a.id 'skipped' 'WhatIf / declined'; continue }
        Write-ItemState $a.id 'running' 'Downloading and installing'
        Write-Host "`n=== $($a.name) ($($a.id)) ===" -ForegroundColor Cyan
        $wargs = @('install', '--id', $a.id, '-e', '--source', 'winget', '--silent', '--disable-interactivity')
        if ($a.scope) { $wargs += @('--scope', $a.scope) }
        $out = & winget @wargs 2>&1 | Out-String
        $code = $LASTEXITCODE
        Write-Host ($out -split "`n" | Where-Object { $_ -match 'Success|install|agree|error|fail|found' } | Select-Object -Last 4 | Out-String)
        if ($code -eq 0 -or $out -match 'Successfully installed') { Write-ItemState $a.id 'done' 'Installed' }
        elseif ($out -match 'already installed|No available upgrade') { Write-ItemState $a.id 'done' 'Already installed' }
        elseif ($out -match 'agreement') { Write-ItemState $a.id 'failed' 'Needs you to accept its licence; skipped' }
        else { Write-ItemState $a.id 'failed' ("winget exit $code") }
        if ($a.id -eq 'Ollama.Ollama' -and -not $SkipModels -and $Models.Count -gt 0 -and (Test-Path -LiteralPath $OllamaPath)) {
            if ($PSCmdlet.ShouldProcess("$($Models.Count) models", 'ollama pull (background job)')) {
                Write-Host 'Starting model downloads in parallel...' -ForegroundColor Cyan
                Invoke-ModelPull
            }
        }
    }

    # --- Wait for the parallel model downloads ---
    if ($script:modelsJob) { Write-Host "`nWaiting for model downloads to finish..." -ForegroundColor Cyan; Receive-Job $script:modelsJob -Wait -AutoRemoveJob }
    else { Write-Host 'No models were pulled (skipped, WhatIf, or Ollama not installed).' -ForegroundColor Yellow }

    # --- Optional tidy (opt-in) ---
    Write-ItemState 'tidy' 'running' ''
    if ($RemoveOllamaAutostart) {
        $lnk = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup\Ollama.lnk'
        if ((Test-Path -LiteralPath $lnk) -and $PSCmdlet.ShouldProcess($lnk, 'Move to LogDir (backup) to stop Ollama autostart')) {
            Move-Item -LiteralPath $lnk -Destination (Join-Path $LogDir 'Ollama-startup.lnk.bak') -Force
            Write-Host "Ollama autostart removed (shortcut kept in $LogDir)."
        }
    }
    if ($RemovePythonAliases) {
        foreach ($alias in 'python.exe', 'python3.exe') {
            $p = Join-Path $env:LOCALAPPDATA "Microsoft\WindowsApps\$alias"
            if ((Test-Path -LiteralPath $p) -and $PSCmdlet.ShouldProcess($p, 'Delete App Installer alias')) {
                Remove-Item -LiteralPath $p -Force; Write-Host "App Installer alias removed: $alias"
            }
        }
    }
    Write-ItemState 'tidy' 'done' 'Done (undo: Settings > Apps > App execution aliases)'

    $state.finished = (Get-Date).ToUniversalTime().ToString('o'); Save-State
    Write-Host "`nAll done. Summary:" -ForegroundColor Green
    $state.items | ForEach-Object { '{0,-8} {1}  {2}' -f $_.status, $_.name, $_.detail }
} finally {
    Stop-Transcript | Out-Null
}
