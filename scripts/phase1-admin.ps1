# Built by Hari - MIT License
#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Phase 1 admin script for a new PC. Run in an ADMIN PowerShell. Supports -WhatIf / -Confirm.
.DESCRIPTION
  1. System Protection on the system drive + a restore point.
  2. Time service on + clock sync; time zone only if you pass -TimeZoneId.
  3. Pin Windows feature updates only if you pass -TargetReleaseVersion (for example 25H2).
  4. Initialize + format a blank (RAW) second disk only if you pass -DiskNamePattern (asks first).
  5. Read-only checks (Secure Boot, restore points, boot time).
  Nothing here deletes data. The old Windows Update policy key is exported to <LogDir>\reg-backups first and the
  previous time zone is printed so you can undo it.
  Undo: Set-TimeZone -Id '<previous>'; import the saved .reg (or delete the 3 policy values);
  disk formatting cannot be undone.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$LogDir = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog'),
    [string]$TimeZoneId,
    [string[]]$TimeServers = @('time.windows.com', 'time.nist.gov'),
    [string]$TargetReleaseVersion,
    [string]$ProductVersion = 'Windows 11',
    [string]$DiskNamePattern,
    [ValidatePattern('^[A-Za-z]$')][string]$DriveLetter = 'G',
    [string]$DriveLabel = 'Games',
    [ValidateRange(1, 100)][int]$ShadowStoragePercent = 5
)
$ErrorActionPreference = 'Continue'
$reg = Join-Path $LogDir 'reg-backups'
New-Item -ItemType Directory -Force -Path $reg -WhatIf:$false | Out-Null
Start-Transcript -Path (Join-Path $LogDir ("{0:yyyy-MM-dd_HHmm}_phase1-admin.log" -f (Get-Date))) | Out-Null
function Write-Step($t) { Write-Host "`n=== $t ===" -ForegroundColor Cyan }
$sysDrive = $env:SystemDrive

try {
    # --- 1. Restore point ---
    Write-Step '1. System Protection + restore point'
    if ($PSCmdlet.ShouldProcess($sysDrive, 'Enable System Protection and create a restore point')) {
        try {
            Enable-ComputerRestore -Drive "$sysDrive\" -ErrorAction Stop
            vssadmin resize shadowstorage /for=$sysDrive /on=$sysDrive /maxsize=$ShadowStoragePercent% | Out-Null
            Checkpoint-Computer -Description 'Before drivers (Phase 1)' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningVariable rpWarn
            if ($rpWarn) { Write-Host 'Restore point NOT created (see warning above).' -ForegroundColor Yellow } else { Write-Host 'Restore point created.' }
        } catch { Write-Host "Restore point step: $($_.Exception.Message)" -ForegroundColor Yellow }
    }
    Get-ComputerRestorePoint | Format-Table SequenceNumber, CreationTime, Description -AutoSize

    # --- 2. Time zone + clock ---
    Write-Step '2. Time zone and clock'
    $oldTz = (Get-TimeZone).Id
    Write-Host "Before: $oldTz  $(Get-Date)"
    if ($TimeZoneId) {
        if ($PSCmdlet.ShouldProcess($TimeZoneId, "Set time zone (was '$oldTz')")) {
            Set-TimeZone -Id $TimeZoneId
            Write-Host "Undo: Set-TimeZone -Id '$oldTz'"
        }
    }
    if ($PSCmdlet.ShouldProcess('W32Time', 'Set to Automatic, start, sync clock')) {
        Set-Service W32Time -StartupType Automatic
        Start-Service W32Time
        $peers = ($TimeServers | ForEach-Object { "$_,0x9" }) -join ' '
        w32tm /config /manualpeerlist:"$peers" /syncfromflags:manual /update
        Start-Sleep -Seconds 3
        w32tm /resync /force
        w32tm /query /status
    }
    Write-Host "After: $((Get-TimeZone).Id)  $(Get-Date)"

    # --- 3. Pin feature updates ---
    Write-Step '3. Pin feature updates'
    if (-not $TargetReleaseVersion) {
        Write-Host 'Skipped (no -TargetReleaseVersion given).'
    } else {
        $wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
        if ($PSCmdlet.ShouldProcess($wu, "Pin to $ProductVersion $TargetReleaseVersion")) {
            if (Test-Path $wu) { reg export 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' (Join-Path $reg 'WindowsUpdate-policy-before.reg') /y | Out-Null }
            else { Write-Host 'Policy key did not exist before (undo = delete the 3 values below).' }
            New-Item -Path $wu -Force | Out-Null
            New-ItemProperty -Path $wu -Name ProductVersion -Value $ProductVersion -PropertyType String -Force | Out-Null
            New-ItemProperty -Path $wu -Name TargetReleaseVersion -Value 1 -PropertyType DWord -Force | Out-Null
            New-ItemProperty -Path $wu -Name TargetReleaseVersionInfo -Value $TargetReleaseVersion -PropertyType String -Force | Out-Null
            Get-ItemProperty $wu | Select-Object ProductVersion, TargetReleaseVersion, TargetReleaseVersionInfo | Format-List
        }
    }

    # --- 4. Blank second disk ---
    Write-Step '4. Set up a blank disk'
    if (-not $DiskNamePattern) {
        Write-Host 'Skipped (no -DiskNamePattern given). Nothing was changed.'
    } else {
        $disk = @(Get-Disk | Where-Object { $_.FriendlyName -like $DiskNamePattern -and $_.PartitionStyle -eq 'RAW' })
        if ($disk.Count -ne 1) {
            Write-Host "Skipped: expected exactly one blank (RAW) disk matching '$DiskNamePattern', found $($disk.Count). Nothing was changed." -ForegroundColor Yellow
            Get-Disk | Format-Table Number, FriendlyName, PartitionStyle, Size -AutoSize
        } elseif (Get-Volume -DriveLetter $DriveLetter -ErrorAction SilentlyContinue) {
            Write-Host "Skipped: letter ${DriveLetter}: is already in use." -ForegroundColor Yellow
        } elseif ($PSCmdlet.ShouldProcess("Disk $($disk[0].Number) $($disk[0].FriendlyName)", "Initialize GPT and format NTFS as ${DriveLetter}: '$DriveLabel'")) {
            Initialize-Disk -Number $disk[0].Number -PartitionStyle GPT
            New-Partition -DiskNumber $disk[0].Number -UseMaximumSize -DriveLetter $DriveLetter |
                Format-Volume -FileSystem NTFS -NewFileSystemLabel $DriveLabel -Confirm:$false
            Get-Volume -DriveLetter $DriveLetter | Format-Table DriveLetter, FileSystemLabel, FileSystem, @{n='SizeGB';e={[math]::Round($_.Size/1GB,1)}} -AutoSize
        }
    }

    # --- 5. Read-only admin checks ---
    Write-Step '5. Admin-only baseline checks (read-only)'
    try { Write-Host "Secure Boot: $(Confirm-SecureBootUEFI)" } catch { Write-Host "Secure Boot: $($_.Exception.Message)" }
    try {
        Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-Diagnostics-Performance/Operational'; Id=100} -MaxEvents 5 -ErrorAction Stop |
            ForEach-Object { 'Boot: {0:N1} s on {1}' -f ($_.Properties[5].Value / 1000), $_.TimeCreated }
    } catch { Write-Host 'Boot time: no records yet' }
    Write-Host "Provisioned Store apps: $(@(Get-AppxProvisionedPackage -Online).Count)"
    Write-Host "`nDone. Log saved in $LogDir. You can close this window." -ForegroundColor Green
} finally {
    Stop-Transcript | Out-Null
}
