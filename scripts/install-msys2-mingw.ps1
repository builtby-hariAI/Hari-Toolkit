# Built by Hari - MIT License
#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Installs MSYS2 and the UCRT64 gcc/g++/gdb/make toolchain, and adds it to the system PATH.
.DESCRIPTION
  Admin. Supports -WhatIf. The installer must have a valid Authenticode signature.
  The old machine PATH is saved to <LogDir>\path-before-msys2-<time>.txt.
  Undo: Settings > Apps > MSYS2 > Uninstall, then remove <Root>\ucrt64\bin from the system PATH
  (the saved file has the previous value).
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)][string]$Installer,
    [string]$Root = 'C:\msys64',
    [string]$LogDir = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog')
)
New-Item -ItemType Directory -Force -Path $LogDir -WhatIf:$false | Out-Null
$stamp = '{0:yyyy-MM-dd_HHmm}' -f (Get-Date)
Start-Transcript -Path (Join-Path $LogDir "${stamp}_msys2.log") | Out-Null
try {
    if (-not (Test-Path -LiteralPath $Installer)) { Write-Warning "Installer not found: $Installer"; return }
    $sig = Get-AuthenticodeSignature -LiteralPath $Installer
    Write-Host "Installer: $Installer | signature $($sig.Status) $($sig.SignerCertificate.Subject)"
    if ($sig.Status -ne 'Valid') { Write-Warning 'Bad signature, stopping.'; return }
    $bash = Join-Path $Root 'usr\bin\bash.exe'
    if (-not (Test-Path -LiteralPath $bash)) {
        if ($PSCmdlet.ShouldProcess($Root, 'Install MSYS2')) {
            Write-Host "Installing MSYS2 to $Root ..." -ForegroundColor Cyan
            & $Installer in --confirm-command --accept-messages --root ($Root -replace '\\', '/')
        }
    }
    if (-not (Test-Path -LiteralPath $bash)) { Write-Warning 'MSYS2 is not installed; nothing more to do.'; return }
    if ($PSCmdlet.ShouldProcess($Root, 'pacman update + install gcc, g++, gdb, make')) {
        Write-Host 'Updating MSYS2 core (pass 1 and 2) ...' -ForegroundColor Cyan
        & $bash -lc 'pacman -Syuu --noconfirm'
        & $bash -lc 'pacman -Syuu --noconfirm'
        Write-Host 'Installing gcc, g++, gdb, make (UCRT64) ...' -ForegroundColor Cyan
        & $bash -lc 'pacman -S --needed --noconfirm mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-gdb mingw-w64-ucrt-x86_64-make'
    }
    $bin = Join-Path $Root 'ucrt64\bin'
    $path = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    if (($path.Split(';') | ForEach-Object { $_.TrimEnd('\') }) -notcontains $bin) {
        if ($PSCmdlet.ShouldProcess('Machine PATH', "Append $bin")) {
            Set-Content -Path (Join-Path $LogDir "path-before-msys2-$stamp.txt") -Value $path -Encoding utf8
            [Environment]::SetEnvironmentVariable('Path', "$path;$bin", 'Machine')
            Write-Host "Added $bin to system PATH (old value saved in $LogDir)"
        }
    }
    foreach ($t in 'gcc', 'g++', 'gdb') {
        $exe = Join-Path $bin "$t.exe"
        if (Test-Path -LiteralPath $exe) { & $exe --version | Select-Object -First 1 }
    }
    Write-Host 'Done. You can close this window.' -ForegroundColor Green
} finally {
    Stop-Transcript | Out-Null
}
