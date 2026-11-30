param([Parameter(Mandatory)][string]$Script, [string]$Name = 'Hari-CSDev-User', [int]$TimeoutMin = 40)
# One-shot scheduled task as the real interactive user (outside the MSIX sandbox)
$pw = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\pwsh.exe'
$act = New-ScheduledTaskAction -Execute $pw -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Script`""
$pr  = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
$set = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes $TimeoutMin) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Unregister-ScheduledTask -TaskName $Name -Confirm:$false -ErrorAction SilentlyContinue
Register-ScheduledTask -TaskName $Name -Action $act -Principal $pr -Settings $set | Out-Null
Start-ScheduledTask -TaskName $Name
Start-Sleep 3
$deadline = (Get-Date).AddMinutes($TimeoutMin)
while ((Get-ScheduledTask -TaskName $Name).State -eq 'Running' -and (Get-Date) -lt $deadline) { Start-Sleep 5 }
$info = Get-ScheduledTaskInfo -TaskName $Name
"task result: $($info.LastTaskResult)"
Unregister-ScheduledTask -TaskName $Name -Confirm:$false

