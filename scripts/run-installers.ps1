# Built by Hari - MIT License
<#
.SYNOPSIS
  Opens downloaded installers one after another as the current user, only if their Authenticode signature is valid.
.DESCRIPTION
  Not admin. Supports -WhatIf. Each installer runs interactively; the script waits for it to finish (up to
  -TimeoutMin each). Progress goes to <LogDir>\run-installers-status.txt. Edit -Installers (name + path) for your PC.
  Undo: uninstall the app from Settings > Apps.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$InstallerRoot = (Join-Path $env:USERPROFILE 'Downloads\Installers'),
    [string]$LogDir = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog'),
    # each entry: @{ n = 'display name'; f = 'path relative to InstallerRoot (or absolute)' }
    [hashtable[]]$Installers = @(
        @{ n = 'Segra';                     f = 'Apps\Segra\Segra-win-Setup.exe' }
        @{ n = 'Medal';                     f = 'Apps\Medal\Medal-Web-Setup.exe' }
        @{ n = 'Overwolf';                  f = 'Apps\Overwolf\OverwolfSetup.exe' }
        @{ n = 'Battle.net';                f = 'Games\Battle.net-Setup.exe' }
        @{ n = 'VALORANT / Riot Client';    f = 'Games\RiotClient\Install VALORANT (NA).exe' }
    ),
    [int]$TimeoutMin = 30
)
New-Item -ItemType Directory -Force -Path $LogDir -WhatIf:$false | Out-Null
$status = Join-Path $LogDir 'run-installers-status.txt'
Set-Content -Encoding utf8 -Path $status -Value "started $(Get-Date -Format o)" -WhatIf:$false
foreach ($i in $Installers) {
    $path = if ([System.IO.Path]::IsPathRooted($i.f)) { $i.f } else { Join-Path $InstallerRoot $i.f }
    if (-not (Test-Path -LiteralPath $path)) { Add-Content -Path $status -Value "MISSING $($i.n)" -WhatIf:$false; Write-Host "MISSING $($i.n)"; continue }
    if ((Get-AuthenticodeSignature -LiteralPath $path).Status -ne 'Valid') { Add-Content -Path $status -Value "BADSIG $($i.n)" -WhatIf:$false; Write-Warning "BADSIG $($i.n)"; continue }
    if (-not $PSCmdlet.ShouldProcess($path, "Run installer '$($i.n)'")) { continue }
    Add-Content -Path $status -Value "RUNNING $($i.n) $(Get-Date -Format o)" -WhatIf:$false
    $p = Start-Process -FilePath $path -PassThru
    $deadline = (Get-Date).AddMinutes($TimeoutMin)
    [void]$p.WaitForExit($TimeoutMin * 60000)
    Start-Sleep -Seconds 5
    # web installers hand off to a child process; wait for their setup windows to close too
    $title = [regex]::Escape($i.n.Split(' ')[0])
    while ((Get-Date) -lt $deadline -and (Get-Process | Where-Object { $_.MainWindowTitle -match $title -and $_.ProcessName -match 'setup|install|update|Squirrel' })) { Start-Sleep -Seconds 5 }
    $code = if ($p.HasExited) { $p.ExitCode } else { 'timeout' }
    Add-Content -Path $status -Value "DONE $($i.n) exit $code $(Get-Date -Format o)" -WhatIf:$false
}
Add-Content -Path $status -Value "ALL DONE $(Get-Date -Format o)" -WhatIf:$false
