# Turn startup OFF (StartupApproved = disabled; Run values kept) for launchers/apps per the playbook. Runs as the PC owner's own account.
$hari = Join-Path $env:USERPROFILE 'Developer\Developer - Hari'
$out  = Join-Path $hari 'Changelog\startup-off.txt'
$run  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$appr = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
$stamp = Get-Date -Format 'yyyyMMdd_HHmm'
reg export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run' (Join-Path $hari "Changelog\Reg-Backups\startupapproved-run-before-$stamp.reg") /y | Out-Null
reg export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Run' (Join-Path $hari "Changelog\Reg-Backups\hkcu-run-before-$stamp.reg") /y | Out-Null
if (-not (Test-Path $appr)) { New-Item -Path $appr -Force | Out-Null }
$off = [byte[]](3,0,0,0,0,0,0,0,0,0,0,0)
$r = @()
$vals = (Get-ItemProperty $run).PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' }
foreach ($v in $vals) {
  if ($v.Name -match 'GHUB|LGHUB|Logitech|Medal|Overwolf|Battle\.?net|Riot|Epic') {
    New-ItemProperty -Path $appr -Name $v.Name -Value $off -PropertyType Binary -Force | Out-Null
    $r += "OFF: $($v.Name)"
  }
}
$r += 'DONE'
$r | Set-Content -Encoding utf8 $out
