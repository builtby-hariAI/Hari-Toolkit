# Built by Hari - MIT License
<#
.SYNOPSIS
  Installs a few extra apps with winget (official source only; no agreements are auto-accepted).
.DESCRIPTION
  Not admin. Supports -WhatIf. Undo: uninstall from Settings > Apps (or winget uninstall --id <id>).
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string[]]$Ids = @('voidtools.Everything', 'AntibodySoftware.WizTree', 'OpenWhisperSystems.Signal', 'Obsidian.Obsidian'),
    [string]$LogDir = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog')
)
New-Item -ItemType Directory -Force -Path $LogDir -WhatIf:$false | Out-Null
$out = Join-Path $LogDir 'install-extras.txt'
Set-Content -Encoding utf8 -Path $out -Value ('started {0:o}' -f (Get-Date)) -WhatIf:$false
foreach ($id in $Ids) {
    if (-not $PSCmdlet.ShouldProcess($id, 'winget install')) { continue }
    $r = winget install --id $id -e --source winget --silent --disable-interactivity 2>&1 | Out-String
    $code = $LASTEXITCODE
    $ok = ($code -eq 0) -or ($r -match 'Successfully installed|already installed')
    $note = (($r -split "`n" | Where-Object { $_ -match 'install|agree|error|found' } | Select-Object -Last 1) -replace '\s+', ' ')
    $line = '{0} | {1} | exit {2} | {3}' -f $id, $(if ($ok) { 'OK' } else { 'FAILED' }), $code, $note
    Write-Host $line
    Add-Content -Encoding utf8 -Path $out -Value $line
}
Add-Content -Encoding utf8 -Path $out -Value 'DONE' -WhatIf:$false
