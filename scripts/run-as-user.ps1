# Built by Hari - MIT License
<#
.SYNOPSIS
  Runs a PowerShell script once as the interactive user through a one-shot scheduled task (outside an MSIX sandbox).
.DESCRIPTION
  Not admin (a task for your own account at limited run level). Supports -WhatIf. The task runs the script with
  -ExecutionPolicy Bypass, so only point it at scripts you have read. The task is removed afterwards; if it is
  still running at the timeout it is stopped. Any existing task with the same -Name is replaced.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$Script,
    [string]$Name = 'Hari-Toolkit-RunAsUser',
    [int]$TimeoutMin = 40,
    [string]$PowerShellPath
)
if (-not (Test-Path -LiteralPath $Script)) { Write-Warning "Script not found: $Script"; return }
$Script = (Resolve-Path -LiteralPath $Script).Path
if (-not $PowerShellPath) {
    $cmd = Get-Command pwsh.exe, powershell.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $cmd) { Write-Warning 'No pwsh.exe or powershell.exe found; pass -PowerShellPath.'; return }
    $PowerShellPath = $cmd.Source
}
if (-not $PSCmdlet.ShouldProcess($Script, "Run once as $env:USERDOMAIN\$env:USERNAME via scheduled task '$Name'")) { return }
$act = New-ScheduledTaskAction -Execute $PowerShellPath -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Script`""
$pr  = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
$set = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes $TimeoutMin) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Unregister-ScheduledTask -TaskName $Name -Confirm:$false -ErrorAction SilentlyContinue
try {
    Register-ScheduledTask -TaskName $Name -Action $act -Principal $pr -Settings $set | Out-Null
    Start-ScheduledTask -TaskName $Name
    Start-Sleep -Seconds 3
    $deadline = (Get-Date).AddMinutes($TimeoutMin)
    while ((Get-ScheduledTask -TaskName $Name).State -eq 'Running' -and (Get-Date) -lt $deadline) { Start-Sleep -Seconds 5 }
    if ((Get-ScheduledTask -TaskName $Name).State -eq 'Running') { Write-Warning 'Timeout reached; stopping the task.'; Stop-ScheduledTask -TaskName $Name }
    $info = Get-ScheduledTaskInfo -TaskName $Name
    "task result: $($info.LastTaskResult)"
} finally {
    Unregister-ScheduledTask -TaskName $Name -Confirm:$false -ErrorAction SilentlyContinue
}
