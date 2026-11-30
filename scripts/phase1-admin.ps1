# Phase 1 admin script (new PC playbook) - run in an ADMIN PowerShell.
# Each step logs to Developer - Hari\changelog\. Nothing here deletes data.
#   1. System Protection on C: + restore point "Before drivers"
#   2. Time zone -> Central Standard Time, time service on, clock synced
#   3. Pin Windows feature updates to 26H2 (monthly security updates still come)
#   4. Set up the blank P3 1 TB SATA SSD as G: "Games" (only if it is still blank)
#   5. Read-only checks that need admin (Secure Boot, restore points, boot time)

$ErrorActionPreference = 'Continue'
$root = Join-Path $env:USERPROFILE 'Developer - Hari'
$log  = Join-Path $root 'changelog'
$reg  = Join-Path $log 'reg-backups'
New-Item -ItemType Directory -Force $reg | Out-Null
Start-Transcript -Path (Join-Path $log ("{0:yyyy-MM-dd_HHmm}_phase1-admin.log" -f (Get-Date))) | Out-Null

function Write-Step($t) { Write-Host "`n=== $t ===" -ForegroundColor Cyan }

# --- 1. Restore point ---
Write-Step '1. System Protection + restore point'
try {
    Enable-ComputerRestore -Drive 'C:\' -ErrorAction Stop
    vssadmin resize shadowstorage /for=C: /on=C: /maxsize=5% | Out-Null
    Checkpoint-Computer -Description 'Before drivers (Phase 1)' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningVariable rpWarn
    if ($rpWarn) { Write-Host 'Restore point NOT created (see warning above).' -ForegroundColor Yellow } else { Write-Host 'Restore point created.' }
} catch { Write-Host "Restore point step: $($_.Exception.Message)" -ForegroundColor Yellow }
Get-ComputerRestorePoint | Format-Table SequenceNumber, CreationTime, Description -AutoSize

# --- 2. Time zone + clock ---
Write-Step '2. Time zone and clock'
Write-Host "Before: $((Get-TimeZone).Id)  $(Get-Date)"
Set-TimeZone -Id 'Central Standard Time'
Set-Service W32Time -StartupType Automatic
Start-Service W32Time
w32tm /config /manualpeerlist:"time.windows.com,0x9 time.nist.gov,0x9" /syncfromflags:manual /update
Start-Sleep -Seconds 3
w32tm /resync /force
Write-Host "After: $((Get-TimeZone).Id)  $(Get-Date)"
w32tm /query /status
# Undo: Set-TimeZone -Id 'Central America Standard Time'; Set-Service W32Time -StartupType Manual

# --- 3. Pin feature updates to 26H2 ---
Write-Step '3. Pin feature updates to Windows 11 26H2'
$wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
if (Test-Path $wu) { reg export 'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' (Join-Path $reg 'WindowsUpdate-policy-before.reg') /y | Out-Null }
else { Write-Host 'Policy key did not exist before (undo = delete the 3 values below).' }
New-Item -Path $wu -Force | Out-Null
New-ItemProperty -Path $wu -Name ProductVersion -Value 'Windows 11' -PropertyType String -Force | Out-Null
New-ItemProperty -Path $wu -Name TargetReleaseVersion -Value 1 -PropertyType DWord -Force | Out-Null
New-ItemProperty -Path $wu -Name TargetReleaseVersionInfo -Value '26H2' -PropertyType String -Force | Out-Null
Get-ItemProperty $wu | Select-Object ProductVersion, TargetReleaseVersion, TargetReleaseVersionInfo | Format-List

# --- 4. Games SSD -> G: ---
Write-Step '4. Set up the P3 1 TB SATA SSD as G: Games'
$disk = Get-Disk | Where-Object { $_.FriendlyName -like 'P3-1TB*' -and $_.PartitionStyle -eq 'RAW' }
if (@($disk).Count -ne 1) {
    Write-Host 'Skipped: no single blank (RAW) P3-1TB disk found. Nothing was changed.' -ForegroundColor Yellow
    Get-Disk | Format-Table Number, FriendlyName, PartitionStyle, Size -AutoSize
} elseif (Get-Volume -DriveLetter G -ErrorAction SilentlyContinue) {
    Write-Host 'Skipped: letter G: is already in use.' -ForegroundColor Yellow
} else {
    Initialize-Disk -Number $disk.Number -PartitionStyle GPT
    New-Partition -DiskNumber $disk.Number -UseMaximumSize -DriveLetter G |
        Format-Volume -FileSystem NTFS -NewFileSystemLabel 'Games' -Confirm:$false
    Get-Volume -DriveLetter G | Format-Table DriveLetter, FileSystemLabel, FileSystem, @{n='SizeGB';e={[math]::Round($_.Size/1GB,1)}} -AutoSize
}

# --- 5. Read-only admin checks ---
Write-Step '5. Admin-only baseline checks (read-only)'
try { Write-Host "Secure Boot: $(Confirm-SecureBootUEFI)" } catch { Write-Host "Secure Boot: $($_.Exception.Message)" }
try {
    Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-Diagnostics-Performance/Operational'; Id=100} -MaxEvents 5 -ErrorAction Stop |
        ForEach-Object { "Boot: {0:N1} s on {1}" -f ($_.Properties[5].Value / 1000), $_.TimeCreated }
} catch { Write-Host 'Boot time: no records yet' }
Write-Host "Provisioned Store apps: $(@(Get-AppxProvisionedPackage -Online).Count)"

Stop-Transcript | Out-Null
Write-Host "`nDone. Log saved in $log. You can close this window." -ForegroundColor Green
