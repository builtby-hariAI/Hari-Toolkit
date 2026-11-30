# Built by Hari - MIT License
#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Installs pending Windows updates EXCEPT drivers (optional driver updates are skipped).
.DESCRIPTION
  Admin. Supports -WhatIf (lists what would be installed). Updates that need a licence agreement are
  skipped unless you pass -AcceptEulas. Does not reboot. Undo: Settings > Windows Update > Update history >
  Uninstall updates (not every update can be removed).
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string]$LogDir = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog'),
    [switch]$AcceptEulas
)
New-Item -ItemType Directory -Force -Path $LogDir -WhatIf:$false | Out-Null
Start-Transcript -Path (Join-Path $LogDir ("{0:yyyy-MM-dd_HHmm}_windows-update.log" -f (Get-Date))) | Out-Null
try {
    $session = New-Object -ComObject Microsoft.Update.Session
    $result  = $session.CreateUpdateSearcher().Search("IsInstalled=0 and IsHidden=0 and Type='Software'")
    $toGet   = New-Object -ComObject Microsoft.Update.UpdateColl
    foreach ($u in $result.Updates) {
        if (-not $u.EulaAccepted) {
            if (-not $AcceptEulas) { Write-Host "Skipped (needs licence acceptance, use -AcceptEulas): $($u.Title)"; continue }
            if ($PSCmdlet.ShouldProcess($u.Title, 'Accept licence agreement')) { $u.AcceptEula() }
        }
        Write-Host "Queued: $($u.Title)"
        [void]$toGet.Add($u)
    }
    if ($toGet.Count -eq 0) { Write-Host 'Nothing to install.'; return }
    if (-not $PSCmdlet.ShouldProcess("$($toGet.Count) update(s)", 'Download and install')) { return }
    Write-Host "`nDownloading $($toGet.Count) update(s)..." -ForegroundColor Cyan
    $dl = $session.CreateUpdateDownloader(); $dl.Updates = $toGet; $d = $dl.Download()
    Write-Host "Download result code: $($d.ResultCode) (2 = succeeded)"
    Write-Host "`nInstalling..." -ForegroundColor Cyan
    $inst = $session.CreateUpdateInstaller(); $inst.Updates = $toGet; $r = $inst.Install()
    for ($i = 0; $i -lt $toGet.Count; $i++) { Write-Host ('  rc={0}  {1}' -f $r.GetUpdateResult($i).ResultCode, $toGet.Item($i).Title) }
    Write-Host "`nOverall result: $($r.ResultCode) (2 = succeeded, 3 = succeeded with errors). Reboot required: $($r.RebootRequired)" -ForegroundColor Green
} finally {
    Stop-Transcript | Out-Null
}
