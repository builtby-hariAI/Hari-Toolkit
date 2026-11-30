# Admin: (1) reinstall FanControl with its UI so its service gets installed, (2) rebuild the Windows Search index.
$hari = Join-Path $env:USERPROFILE 'Developer\Developer - Hari'
Start-Transcript -Path (Join-Path $hari ("Changelog\{0:yyyy-MM-dd_HHmm}_fix-fancontrol-search.log" -f (Get-Date))) | Out-Null

Write-Host '=== 1. FanControl ===' -ForegroundColor Cyan
Get-Process FanControl -ErrorAction SilentlyContinue | Stop-Process -Force
$inst = Get-ChildItem (Join-Path $env:USERPROFILE 'Downloads\Installers\Apps\winget\Rem0o.FanControl') -Filter 'FanControl*.exe' | Select-Object -First 1
$sig = Get-AuthenticodeSignature $inst.FullName
Write-Host "Installer: $($inst.Name) signature $($sig.Status)"
if ($sig.Status -eq 'Valid') {
  Write-Host 'Click through the FanControl installer (defaults are fine)...'
  $p = Start-Process $inst.FullName -PassThru -Wait
  Write-Host "Installer exit: $($p.ExitCode)"
}
Get-Service *FanControl* -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "Service $($_.Name): $($_.Status) / $($_.StartType)" }

Write-Host "`n=== 2. Rebuild Windows Search index ===" -ForegroundColor Cyan
Stop-Service WSearch -Force
$data = 'C:\ProgramData\Microsoft\Search\Data\Applications\Windows'
Get-ChildItem $data -Filter 'Windows*.edb' -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "Removing index file $($_.Name) ($([math]::Round($_.Length/1MB)) MB, rebuilt automatically)"; Remove-Item $_.FullName -Force }
Get-ChildItem $data -Filter '*.db' -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item $_.FullName -Force }
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows Search' -Name SetupCompletedSuccessfully -Value 0 -Type DWord
Set-Service WSearch -StartupType AutomaticDelayedStart
Start-Service WSearch
Write-Host "WSearch: $((Get-Service WSearch).Status) - index is rebuilding in the background"

Write-Host "`nDone." -ForegroundColor Green
Stop-Transcript | Out-Null
