# Built by Hari - MIT License
<#
.SYNOPSIS
  Turns launchers off at startup (StartupApproved = disabled; the Run values stay, apps stay installed).
.DESCRIPTION
  Not admin (current user's HKCU only). Supports -WhatIf. Exports both registry keys to <LogDir>\reg-backups
  first. Undo: Task Manager > Startup apps > Enable, or `reg import` the saved startupapproved-run-before-*.reg.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$LogDir = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog'),
    # regex matched against HKCU Run value names
    [string]$Pattern = 'GHUB|LGHUB|Logitech|Medal|Overwolf|Battle\.?net|Riot|Epic'
)
$backups = Join-Path $LogDir 'reg-backups'
New-Item -ItemType Directory -Force -Path $backups -WhatIf:$false | Out-Null
$out   = Join-Path $LogDir 'startup-off.txt'
$run   = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$appr  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
$stamp = Get-Date -Format 'yyyyMMdd_HHmm'
if (-not (Test-Path $run)) { Write-Host 'No HKCU Run key; nothing to do.'; return }
$vals = @((Get-ItemProperty $run).PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' -and $_.Name -match $Pattern })
if ($vals.Count -eq 0) { Write-Host 'No matching startup entries.'; return }
if ($PSCmdlet.ShouldProcess('HKCU StartupApproved\Run', 'Export backups')) {
    reg export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' (Join-Path $backups "startupapproved-run-before-$stamp.reg") /y 2>$null | Out-Null
    reg export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Run' (Join-Path $backups "hkcu-run-before-$stamp.reg") /y | Out-Null
}
$off = [byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
$r = @()
foreach ($v in $vals) {
    if ($PSCmdlet.ShouldProcess($v.Name, 'Turn startup off')) {
        if (-not (Test-Path $appr)) { New-Item -Path $appr -Force | Out-Null }
        New-ItemProperty -Path $appr -Name $v.Name -Value $off -PropertyType Binary -Force | Out-Null
        $r += "OFF: $($v.Name)"
    }
}
$r += 'DONE'
$r | ForEach-Object { Write-Host $_ }
$r | Set-Content -Encoding utf8 -Path $out -WhatIf:$false
