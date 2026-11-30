# Opens the manual installers one after another as the current user (each waits for the previous to close).
$inst = Join-Path $env:USERPROFILE 'Downloads\Installers'
$status = Join-Path $env:USERPROFILE 'Developer\Developer - Hari\Changelog\run-installers-status.txt'
$list = @(
  @{ n = 'Segra';     f = "$inst\Apps\Segra\Segra-win-Setup.exe" },
  @{ n = 'Medal';     f = "$inst\Apps\Medal\Medal-Web-Setup.exe" },
  @{ n = 'Overwolf';  f = "$inst\Apps\Overwolf\OverwolfSetup.exe" },
  @{ n = 'Battle.net (choose G:\Battle.net)'; f = "$inst\Games\Battle.net-Setup.exe" },
  @{ n = 'VALORANT / Riot Client (NA)';       f = "$inst\Games\RiotClient\Install VALORANT (NA).exe" }
)
Set-Content -Encoding utf8 $status "started $(Get-Date -Format o)"
foreach ($i in $list) {
  if (-not (Test-Path -LiteralPath $i.f)) { Add-Content $status "MISSING $($i.n)"; continue }
  if ((Get-AuthenticodeSignature -LiteralPath $i.f).Status -ne 'Valid') { Add-Content $status "BADSIG $($i.n)"; continue }
  Add-Content $status "RUNNING $($i.n) $(Get-Date -Format o)"
  $p = Start-Process -FilePath $i.f -PassThru
  $p.WaitForExit()
  Start-Sleep -Seconds 5
  # web installers hand off to a child process; wait for their setup windows to close too
  while (Get-Process | Where-Object { $_.MainWindowTitle -match 'Segra|Medal|Overwolf|Battle\.net|Riot|VALORANT' -and $_.ProcessName -match 'setup|install|update|Squirrel' }) { Start-Sleep -Seconds 5 }
  Add-Content $status "DONE $($i.n) exit $($p.ExitCode) $(Get-Date -Format o)"
}
Add-Content $status "ALL DONE $(Get-Date -Format o)"
