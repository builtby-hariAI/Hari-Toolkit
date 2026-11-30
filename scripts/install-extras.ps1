# Installs the extra apps Hari picked (runs as the PC owner's own account). Official winget source only; no agreements auto-accepted.
$out = Join-Path $env:USERPROFILE 'Developer\Developer - Hari\Changelog\install-extras.txt'
'started' | Set-Content -Encoding utf8 $out
foreach ($id in 'voidtools.Everything','AntibodySoftware.WizTree','OpenWhisperSystems.Signal','Obsidian.Obsidian') {
  $r = winget install --id $id -e --source winget --silent --disable-interactivity 2>&1 | Out-String
  $ok = ($LASTEXITCODE -eq 0) -or ($r -match 'Successfully installed|already installed')
  Add-Content -Encoding utf8 $out ("{0} | {1} | exit {2} | {3}" -f $id, $(if($ok){'OK'}else{'FAILED'}), $LASTEXITCODE, (($r -split "`n" | Where-Object { $_ -match 'install|agree|error|found' } | Select-Object -Last 1) -replace '\s+',' '))
}
Add-Content -Encoding utf8 $out 'DONE'
