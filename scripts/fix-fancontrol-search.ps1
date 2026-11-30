# Built by Hari - MIT License
#Requires -RunAsAdministrator
<#
.SYNOPSIS
  (1) Reinstall FanControl with its UI so its service gets installed, (2) rebuild the Windows Search index.
.DESCRIPTION
  Admin. Supports -WhatIf / -Confirm. Stops FanControl (if running), runs its signed installer, then
  stops Windows Search, deletes the index database files (Windows rebuilds them) and restarts the service.
  Undo: nothing to restore; the index rebuilds itself. Uninstall FanControl from Settings > Apps.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$InstallerDir = (Join-Path $env:USERPROFILE 'Downloads\Installers\Apps\winget\Rem0o.FanControl'),
    [string]$SearchDataDir = (Join-Path $env:ProgramData 'Microsoft\Search\Data\Applications\Windows'),
    [string]$LogDir = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog'),
    [switch]$SkipFanControl,
    [switch]$SkipSearchRebuild
)
New-Item -ItemType Directory -Force -Path $LogDir -WhatIf:$false | Out-Null
Start-Transcript -Path (Join-Path $LogDir ("{0:yyyy-MM-dd_HHmm}_fix-fancontrol-search.log" -f (Get-Date))) | Out-Null
try {
    if (-not $SkipFanControl) {
        Write-Host '=== 1. FanControl ===' -ForegroundColor Cyan
        $inst = Get-ChildItem -Path $InstallerDir -Filter 'FanControl*.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $inst) {
            Write-Warning "No FanControl*.exe found in $InstallerDir; skipping step 1."
        } else {
            $sig = Get-AuthenticodeSignature -LiteralPath $inst.FullName
            Write-Host "Installer: $($inst.Name) signature $($sig.Status)"
            if ($sig.Status -ne 'Valid') {
                Write-Warning 'Signature is not valid; not running the installer.'
            } elseif ($PSCmdlet.ShouldProcess($inst.FullName, 'Stop FanControl and run installer')) {
                Get-Process FanControl -ErrorAction SilentlyContinue | Stop-Process
                Write-Host 'Click through the FanControl installer (defaults are fine)...'
                $p = Start-Process -FilePath $inst.FullName -PassThru -Wait
                Write-Host "Installer exit: $($p.ExitCode)"
            }
        }
        Get-Service *FanControl* -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "Service $($_.Name): $($_.Status) / $($_.StartType)" }
    }

    if (-not $SkipSearchRebuild) {
        Write-Host "`n=== 2. Rebuild Windows Search index ===" -ForegroundColor Cyan
        if ($PSCmdlet.ShouldProcess('Windows Search index', 'Stop WSearch, delete index files (rebuilt automatically), restart')) {
            Stop-Service WSearch -Force
            Get-ChildItem -Path $SearchDataDir -Filter 'Windows*.edb' -ErrorAction SilentlyContinue | ForEach-Object {
                Write-Host "Removing index file $($_.Name) ($([math]::Round($_.Length/1MB)) MB, rebuilt automatically)"
                Remove-Item -LiteralPath $_.FullName -Force
            }
            Get-ChildItem -Path $SearchDataDir -Filter '*.db' -ErrorAction SilentlyContinue | Remove-Item -Force
            Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows Search' -Name SetupCompletedSuccessfully -Value 0 -Type DWord
            Set-Service WSearch -StartupType Automatic
            Start-Service WSearch
            Write-Host "WSearch: $((Get-Service WSearch).Status) - index is rebuilding in the background"
        }
    }
    Write-Host "`nDone." -ForegroundColor Green
} finally {
    Stop-Transcript | Out-Null
}
