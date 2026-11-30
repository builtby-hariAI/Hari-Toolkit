# Phase 2 step 1: restore point "Before drivers", then the AMD chipset installer. Run as admin.
$log = Join-Path $env:USERPROFILE ("Developer - Hari\changelog\{0:yyyy-MM-dd_HHmm}_phase2-chipset.log" -f (Get-Date))
Start-Transcript -Path $log | Out-Null
$k = 'HKLM:\Software\Microsoft\Windows NT\CurrentVersion\SystemRestore'
$before = @(Get-ComputerRestorePoint).Count
New-ItemProperty -Path $k -Name SystemRestorePointCreationFrequency -Value 0 -PropertyType DWord -Force | Out-Null
Checkpoint-Computer -Description 'Before drivers (Phase 2)' -RestorePointType MODIFY_SETTINGS -WarningVariable w
Remove-ItemProperty -Path $k -Name SystemRestorePointCreationFrequency
Get-ComputerRestorePoint | Format-Table SequenceNumber, CreationTime, Description -AutoSize
if (@(Get-ComputerRestorePoint).Count -le $before) {
    Write-Host 'RESTORE POINT NOT CREATED - stopping before any driver install.' -ForegroundColor Red
    Stop-Transcript | Out-Null; return
}
Write-Host 'Restore point created. Starting AMD chipset installer...' -ForegroundColor Green
$exe = Join-Path $env:USERPROFILE 'Downloads\Installers\Drivers\amd_chipset_software_8.09.28.1124.exe'
$sig = Get-AuthenticodeSignature $exe
Write-Host "Signature: $($sig.Status) / $($sig.SignerCertificate.Subject)"
if ($sig.Status -ne 'Valid') { Write-Host 'Bad signature - not running.' -ForegroundColor Red; Stop-Transcript | Out-Null; return }
$p = Start-Process $exe -PassThru -Wait
Write-Host "Installer exit code: $($p.ExitCode)"
Stop-Transcript | Out-Null
