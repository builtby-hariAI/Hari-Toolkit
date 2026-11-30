# Built by Hari - MIT License
#Requires -RunAsAdministrator
<#
.SYNOPSIS
  New-PC playbook, Phase 4 (startup, background, Windows Search) and Phase 5 (gaming) tuning.

.DESCRIPTION
  Admin. Supports -WhatIf / -Confirm. Run from an elevated PowerShell opened by the SAME Windows account that
  uses the PC (pass it as -ExpectedUser), so HKCU is that user's hive. Safe to re-run: every change checks the
  current value first and is skipped if it already matches.

  Every registry key is exported to changelog\reg-backups\<name>-before.reg before it is
  changed. On a re-run the first backup is kept and a timestamped one is added.

  What this script does NOT do (playbook "Never" list + caller scope):
    - no services disabled, no page file, no Defender, no hibernation, no debloat,
      no Run values deleted, no scheduled tasks touched.

.UNDO (summary; each block below has its own exact undo)
  - Import the matching .reg from changelog\reg-backups\ (reg import "<file>"), OR
  - Re-enable in Task Manager -> Startup apps / Settings, as noted per block.
  - Power plan: powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e  (Balanced)
#>

[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    # the Windows account name that uses this PC; the script stops if it runs as anyone else
    [Parameter(Mandatory = $true)][string]$ExpectedUser,
    [string]$LogDir = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog'),
    # HKCU Run values to turn off in Task Manager's Startup list (Edge auto-launch values are always included)
    [string[]]$StartupApps = @('Steam', 'Discord'),
    # Realtek audio service startup (RtkAudUService, HKLM Run). Default: leave it on, it drives the
    # Realtek Audio Console / jack detection on some boards.
    [switch]$DisableRealtekStartup,
    # Delivery Optimization is set to LAN-only (policy DODownloadMode=1) unless you pass this. Windows Update
    # itself keeps working; Settings shows "managed by your organization" for that one toggle.
    [switch]$SkipDeliveryOptimization
)
$DeliveryOptimizationLanOnly = -not $SkipDeliveryOptimization

$ErrorActionPreference = 'Continue'
$Stamp      = Get-Date -Format 'yyyy-MM-dd_HHmm'
$BackupDir  = Join-Path $LogDir 'reg-backups'
$LogFile    = Join-Path $LogDir "${Stamp}_phase4-5.log"

New-Item -ItemType Directory -Force -Path $LogDir    -WhatIf:$false | Out-Null
New-Item -ItemType Directory -Force -Path $BackupDir -WhatIf:$false | Out-Null
Start-Transcript -Path $LogFile -Append | Out-Null

Write-Host "Phase 4-5 tuning  $(Get-Date)  user=$env:USERNAME  computer=$env:COMPUTERNAME" -ForegroundColor Cyan
if ($env:USERNAME -ne $ExpectedUser) {
    Write-Warning "Running as '$env:USERNAME', not '$ExpectedUser'. HKCU changes would go to the wrong profile. Stopping."
    Stop-Transcript | Out-Null
    return
}

$Summary = New-Object System.Collections.Generic.List[object]
function Add-Result([string]$Item, $Before, $After, [string]$Status) {
    $Summary.Add([pscustomobject]@{ Item = $Item; Before = "$Before"; After = "$After"; Status = $Status })
}

# ---------- helpers ----------
function ConvertTo-RegExePath([string]$PsPath) {
    # 'HKCU:\Software\X' -> 'HKCU\Software\X'
    return ($PsPath -replace '^Registry::', '' -replace '^(HKCU|HKLM|HKU|HKCR):', '$1')
}

function Backup-RegKey([string]$PsPath, [string]$Name) {
    # Exports the key before any change. Keeps the very first backup; later runs add a timestamped copy.
    $file = Join-Path $BackupDir "$Name-before.reg"
    if (Test-Path $file) { $file = Join-Path $BackupDir "$Name-before-$Stamp.reg" }
    if (Test-Path $PsPath) {
        $regPath = ConvertTo-RegExePath $PsPath
        & reg.exe export "$regPath" "$file" /y | Out-Null
        if ($LASTEXITCODE -eq 0) { Write-Host "  backup: $file" -ForegroundColor DarkGray }
        else { Write-Warning "  reg export failed for $regPath (exit $LASTEXITCODE)" }
    } else {
        # Key does not exist yet: record that, so undo = delete the key.
        "Key did not exist before $Stamp : $PsPath`r`nUndo: delete the key (Remove-Item '$PsPath' -Recurse)." |
            Out-File -FilePath ($file -replace '\.reg$', '.absent.txt') -Encoding utf8
        Write-Host "  backup: key absent, noted in $(($file -replace '\.reg$', '.absent.txt'))" -ForegroundColor DarkGray
    }
}

function Get-RegValue([string]$PsPath, [string]$Name) {
    try { return (Get-ItemProperty -Path $PsPath -Name $Name -ErrorAction Stop).$Name } catch { return $null }
}

function Set-RegDword {
    [CmdletBinding(SupportsShouldProcess)]
    param([string]$PsPath, [string]$Name, [int]$Value, [string]$BackupName, [string]$Label)
    $before = Get-RegValue $PsPath $Name
    if ($null -ne $before -and [int]$before -eq $Value) {
        Write-Host "[skip] $Label already $Value"
        Add-Result $Label $before $Value 'already set'
        return
    }
    if (-not $PSCmdlet.ShouldProcess($Label, "Set $PsPath\$Name = $Value")) { Add-Result $Label $before $Value 'WhatIf'; return }
    Backup-RegKey $PsPath $BackupName
    if (-not (Test-Path $PsPath)) { New-Item -Path $PsPath -Force | Out-Null }
    New-ItemProperty -Path $PsPath -Name $Name -PropertyType DWord -Value $Value -Force | Out-Null
    $after = Get-RegValue $PsPath $Name
    $shownBefore = $before; if ($null -eq $before) { $shownBefore = '(not set)' }
    Write-Host "[done] $Label : $shownBefore -> $after" -ForegroundColor Green
    Add-Result $Label $shownBefore $after 'changed'
}

# StartupApproved "disabled" marker used by Task Manager. Run values themselves are NOT touched.
$DisabledBytes = [byte[]](0x03,0,0,0,0,0,0,0,0,0,0,0)

function Get-StartupState($bytes) {
    if ($null -eq $bytes) { return 'enabled (no StartupApproved row)' }
    if (($bytes[0] % 2) -eq 0) { return 'enabled' } else { return 'disabled' }   # 02/06 = on, 03/07 = off
}

function Disable-StartupApproved {
    [CmdletBinding(SupportsShouldProcess)]
    param([string]$ApprovedKey, [string]$ValueName, [string]$BackupName)
    $label = "Startup: $ValueName"
    $before = Get-RegValue $ApprovedKey $ValueName
    $beforeState = Get-StartupState $before
    if ($beforeState -eq 'disabled') {
        Write-Host "[skip] $label already disabled"
        Add-Result $label $beforeState 'disabled' 'already set'
        return
    }
    if (-not $PSCmdlet.ShouldProcess($label, "Disable startup in $ApprovedKey")) { Add-Result $label $beforeState $beforeState 'WhatIf'; return }
    Backup-RegKey $ApprovedKey $BackupName
    if (-not (Test-Path $ApprovedKey)) { New-Item -Path $ApprovedKey -Force | Out-Null }
    New-ItemProperty -Path $ApprovedKey -Name $ValueName -PropertyType Binary -Value $DisabledBytes -Force | Out-Null
    $after = Get-StartupState (Get-RegValue $ApprovedKey $ValueName)
    Write-Host "[done] $label : $beforeState -> $after" -ForegroundColor Green
    Add-Result $label $beforeState $after 'changed'
}

# =====================================================================
# PHASE 4 - Startup apps
# Playbook: only Windows Security + recorder (Segra) + FanControl on. Discord, launchers,
# Edge auto-launch off. Done the Task Manager way (StartupApproved), Run values kept.
# UNDO (any item): Task Manager -> Startup apps -> right-click -> Enable, or import
#   changelog\reg-backups\startupapproved-run-hkcu-before.reg
# =====================================================================
Write-Host "`n=== Phase 4: startup apps ===" -ForegroundColor Cyan
$HkcuRun      = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$HkcuApproved = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'

$runNames = @()
if (Test-Path $HkcuRun) { $runNames = (Get-Item $HkcuRun).Property }
$targets = @($runNames | Where-Object { $StartupApps -contains $_ -or $_ -like 'MicrosoftEdgeAutoLaunch_*' })
foreach ($n in $StartupApps) {
    if ($targets -notcontains $n) { Write-Host "[info] HKCU Run has no '$n' value; nothing to disable."; Add-Result "Startup: $n" '(not present)' '(not present)' 'n/a' }
}
if (-not ($targets | Where-Object { $_ -like 'MicrosoftEdgeAutoLaunch_*' })) {
    Write-Host "[info] No MicrosoftEdgeAutoLaunch_* value in HKCU Run."
}
foreach ($t in $targets) { Disable-StartupApproved $HkcuApproved $t 'startupapproved-run-hkcu' }

# --- Left alone on purpose ---
Write-Host "[keep] SecurityHealth (Windows Security tray) stays ON (playbook)."
Write-Host "[note] OneDrive startup left as is. settings.md: Documents/Desktop/Pictures are in OneDrive and"
Write-Host "       game settings only back up while it runs. Decide later (Task Manager -> Startup apps)."
Write-Host "[note] OneDriveSetup is a one-time setup entry; Windows removes it after it runs. Left alone."

# --- OPTIONAL: Realtek audio service (HKLM Run) -----------------------
# Old PC had 'Realtek audio service' startup OFF. Controlled by $DisableRealtekStartup (default $false).
# UNDO: Task Manager -> Startup apps -> Realtek -> Enable, or import
#   changelog\reg-backups\startupapproved-run-hklm-before.reg (or -run32-hklm-)
if ($DisableRealtekStartup) {
    $hklmRun   = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'
    $hklmRun32 = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'
    if ($null -ne (Get-RegValue $hklmRun 'RtkAudUService')) {
        Disable-StartupApproved 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' 'RtkAudUService' 'startupapproved-run-hklm'
    } elseif ($null -ne (Get-RegValue $hklmRun32 'RtkAudUService')) {
        Disable-StartupApproved 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32' 'RtkAudUService' 'startupapproved-run32-hklm'
    } else {
        Write-Host "[info] RtkAudUService not found in HKLM Run / Run32."
    }
} else {
    Write-Host "[note] RtkAudUService (Realtek) left ON. The old PC had it off; pass -DisableRealtekStartup to match."
    Add-Result 'Startup: RtkAudUService' 'enabled' 'enabled' 'skipped (switch off)'
}

# --- Store StartupTask: MixedRealityLink PairingHelper ----------------
# Store-app startup tasks live under SystemAppData\<PackageFamilyName>\<TaskId>, value State:
#   0/1 = disabled (1 = by user), 2 = enabled. Set to 1 (same as Task Manager "Disable").
# UNDO: Task Manager -> Startup apps -> Enable, or import
#   changelog\reg-backups\startuptask-mixedrealitylink-before.reg
$SysAppData = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData'
$mrTasks = @()
if (Test-Path $SysAppData) {
    $mrTasks = @(Get-ChildItem $SysAppData -ErrorAction SilentlyContinue |
        Where-Object { $_.PSChildName -like '*MixedReality*' } |
        ForEach-Object { Get-ChildItem $_.PSPath -ErrorAction SilentlyContinue } |
        Where-Object { $_.PSChildName -like '*PairingHelper*' -and ($_.Property -contains 'State') })
}
if ($mrTasks.Count -eq 0) {
    Write-Host "[info] MixedRealityLink PairingHelper StartupTask key not found under SystemAppData; nothing to do."
    Add-Result 'StartupTask: MixedRealityLink PairingHelper' '(not found)' '(not found)' 'n/a'
}
foreach ($task in $mrTasks) {
    $taskPath = "HKCU:\" + ($task.Name -replace '^HKEY_CURRENT_USER\\', '')
    $label = "StartupTask: $($task.PSParentPath.Split('\')[-1])\$($task.PSChildName)"
    $before = Get-RegValue $taskPath 'State'
    if ($before -eq 0 -or $before -eq 1) {
        Write-Host "[skip] $label already disabled (State=$before)"
        Add-Result $label "State=$before" "State=$before" 'already set'
        continue
    }
    if (-not $PSCmdlet.ShouldProcess($label, 'Set StartupTask State=1 (disabled)')) { Add-Result $label "State=$before" "State=$before" 'WhatIf'; continue }
    Backup-RegKey $taskPath 'startuptask-mixedrealitylink'
    New-ItemProperty -Path $taskPath -Name 'State' -PropertyType DWord -Value 1 -Force | Out-Null
    $after = Get-RegValue $taskPath 'State'
    Write-Host "[done] $label : State=$before -> State=$after" -ForegroundColor Green
    Add-Result $label "State=$before" "State=$after" 'changed'
}

# =====================================================================
# PHASE 4 - Windows Search: Bing web results off
# Turned off to stop SearchApp crashing (see your settings notes).
# Takes effect after sign-out / sign-in (or restart of Explorer/SearchHost).
# UNDO: import changelog\reg-backups\search-hkcu-before.reg, or set both values back to 1
#   (or delete them: Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' BingSearchEnabled,CortanaConsent)
# =====================================================================
Write-Host "`n=== Phase 4: Windows Search ===" -ForegroundColor Cyan
$SearchKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'
Set-RegDword $SearchKey 'BingSearchEnabled' 0 'search-hkcu' 'Search: BingSearchEnabled'
Set-RegDword $SearchKey 'CortanaConsent'    0 'search-hkcu' 'Search: CortanaConsent'

# =====================================================================
# PHASE 4 - Edge Startup boost + background mode off (policy)
# Playbook Phase 4: "Edge Startup boost + background apps off".
# edge://policy will list these; Edge settings show "managed by your organization" for them.
# UNDO: import changelog\reg-backups\edge-policy-hklm-before.reg, or
#   Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' StartupBoostEnabled,BackgroundModeEnabled
#   (if the key was absent before, the .absent.txt note says so: Remove-Item the key)
# =====================================================================
Write-Host "`n=== Phase 4: Edge background ===" -ForegroundColor Cyan
$EdgePol = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
Set-RegDword $EdgePol 'StartupBoostEnabled'   0 'edge-policy-hklm' 'Edge policy: StartupBoostEnabled'
Set-RegDword $EdgePol 'BackgroundModeEnabled' 0 'edge-policy-hklm' 'Edge policy: BackgroundModeEnabled'

# =====================================================================
# PHASE 4 - OPTIONAL: Delivery Optimization -> local network only  ($DeliveryOptimizationLanOnly)
# DODownloadMode: 0 = HTTP only, 1 = LAN peers only, 3 = LAN + internet peers.
# UNDO: import changelog\reg-backups\deliveryoptimization-policy-before.reg, or
#   Remove-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' DODownloadMode
# =====================================================================
if ($DeliveryOptimizationLanOnly) {
    Write-Host "`n=== Phase 4: Delivery Optimization (optional, on) ===" -ForegroundColor Cyan
    Set-RegDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 1 'deliveryoptimization-policy' 'Delivery Optimization: DODownloadMode (1=LAN)'
} else {
    Write-Host "[skip] Delivery Optimization left as is (switch off)."
    Add-Result 'Delivery Optimization' '(unchanged)' '(unchanged)' 'skipped (switch off)'
}

# =====================================================================
# PHASE 5 - Game Mode on
# UNDO: Settings -> Gaming -> Game Mode -> Off, or import changelog\reg-backups\gamebar-hkcu-before.reg
# =====================================================================
Write-Host "`n=== Phase 5: gaming ===" -ForegroundColor Cyan
Set-RegDword 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1 'gamebar-hkcu' 'Game Mode: AutoGameModeEnabled'

# =====================================================================
# PHASE 5 - Game Bar captures stay off (Segra is the recorder)
# GameDVR_Enabled is already 0; this only re-asserts it and the matching per-user capture flag.
# UNDO: Settings -> Gaming -> Captures -> record what happened on, or import
#   changelog\reg-backups\gameconfigstore-hkcu-before.reg and gamedvr-hkcu-before.reg
# =====================================================================
Set-RegDword 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0 'gameconfigstore-hkcu' 'Game Bar captures: GameDVR_Enabled'
Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0 'gamedvr-hkcu' 'Game Bar captures: AppCaptureEnabled'

# =====================================================================
# PHASE 5 - Transparency effects off
# UNDO: Settings -> Personalization -> Colors -> Transparency effects On, or import
#   changelog\reg-backups\personalize-hkcu-before.reg (EnableTransparency=1)
# =====================================================================
Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' 0 'personalize-hkcu' 'Transparency effects: EnableTransparency'

# =====================================================================
# PHASE 5 - Power plan: High performance
# (The "AMD Ryzen High Performance" plan from the old PC does not ship with current AMD
#  chipset drivers on Windows 11; Windows' own High performance plan is the playbook fallback.)
# UNDO: powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e   (Balanced)
#   or Control Panel -> Power Options -> Balanced.
# =====================================================================
Write-Host "`n=== Phase 5: power plan ===" -ForegroundColor Cyan
$HighPerf = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$planBefore = (& powercfg.exe /getactivescheme) -join ' '
Write-Host "Before: $planBefore"
if ($planBefore -match $HighPerf) {
    Write-Host "[skip] High performance already active"
    Add-Result 'Power plan' $planBefore $planBefore 'already set'
} elseif ((& powercfg.exe /list) -join ' ' -match $HighPerf) {
    if ($PSCmdlet.ShouldProcess('Power plan', 'Activate High performance')) {
        & powercfg.exe /setactive $HighPerf
        $planAfter = (& powercfg.exe /getactivescheme) -join ' '
        Write-Host "After:  $planAfter" -ForegroundColor Green
        Add-Result 'Power plan' $planBefore $planAfter 'changed'
    } else { Add-Result 'Power plan' $planBefore $planBefore 'WhatIf' }
} else {
    Write-Warning "High performance plan $HighPerf not in powercfg /list; not changed."
    Add-Result 'Power plan' $planBefore $planBefore 'NOT FOUND'
}

# =====================================================================
# Summary
# =====================================================================
Write-Host "`n=== Before -> After summary ===" -ForegroundColor Cyan
$Summary | Format-Table -AutoSize -Wrap | Out-String -Width 220 | Write-Host
Write-Host "Backups: $BackupDir"
Write-Host "Log:     $LogFile"
Write-Host "Next: sign out and back in (Search/Bing, transparency), then check Task Manager -> Startup apps."
Write-Host "Not done here (manual, see playbook): Segra/FanControl startup ON, monitor Hz + G-SYNC,"
Write-Host "  NVIDIA Control Panel, Discord HW accel, Chrome background apps, games drive, 40 GB free."

Stop-Transcript | Out-Null
