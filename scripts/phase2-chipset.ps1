# Built by Hari - MIT License
#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Creates a restore point "Before drivers", then runs a chipset (or other driver) installer.
.DESCRIPTION
  Admin. Supports -WhatIf. The installer's signature is checked first, then a restore point is created (Windows
  normally allows one per 24 hours; this script lifts that limit for the one call and puts the old setting back).
  Stops before running the installer if the restore point was not created.
  Undo: System Restore (rstrui.exe) to the "Before drivers (Phase 2)" point, or uninstall the driver package.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)][string]$Installer,
    [string]$LogDir = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog')
)
New-Item -ItemType Directory -Force -Path $LogDir -WhatIf:$false | Out-Null
Start-Transcript -Path (Join-Path $LogDir ("{0:yyyy-MM-dd_HHmm}_phase2-chipset.log" -f (Get-Date))) | Out-Null
try {
    if (-not (Test-Path -LiteralPath $Installer)) { Write-Warning "Installer not found: $Installer"; return }
    $sig = Get-AuthenticodeSignature -LiteralPath $Installer
    Write-Host "Signature: $($sig.Status) / $($sig.SignerCertificate.Subject)"
    if ($sig.Status -ne 'Valid') { Write-Warning 'Bad signature - not running.'; return }
    if (-not $PSCmdlet.ShouldProcess($Installer, 'Create restore point, then run installer')) { return }

    $k = 'HKLM:\Software\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $name = 'SystemRestorePointCreationFrequency'
    $oldFreq = (Get-ItemProperty -Path $k -Name $name -ErrorAction SilentlyContinue).$name
    $lastBefore = (@(Get-ComputerRestorePoint) | Measure-Object -Property SequenceNumber -Maximum).Maximum
    try {
        New-ItemProperty -Path $k -Name $name -Value 0 -PropertyType DWord -Force | Out-Null
        Checkpoint-Computer -Description 'Before drivers (Phase 2)' -RestorePointType MODIFY_SETTINGS -WarningVariable w
    } finally {
        if ($null -ne $oldFreq) { New-ItemProperty -Path $k -Name $name -Value $oldFreq -PropertyType DWord -Force | Out-Null }
        else { Remove-ItemProperty -Path $k -Name $name -ErrorAction SilentlyContinue }
    }
    Get-ComputerRestorePoint | Format-Table SequenceNumber, CreationTime, Description -AutoSize
    $lastAfter = (@(Get-ComputerRestorePoint) | Measure-Object -Property SequenceNumber -Maximum).Maximum
    if ($null -eq $lastAfter -or $lastAfter -eq $lastBefore) {
        Write-Warning 'RESTORE POINT NOT CREATED - stopping before any driver install.'
        return
    }
    Write-Host 'Restore point created. Starting installer...' -ForegroundColor Green
    $p = Start-Process -FilePath $Installer -PassThru -Wait
    Write-Host "Installer exit code: $($p.ExitCode)"
} finally {
    Stop-Transcript | Out-Null
}
