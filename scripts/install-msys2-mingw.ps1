# Installs MSYS2 to C:\msys64 and the UCRT64 gcc/g++/gdb toolchain, adds it to the system PATH. Run as admin.
param([string]$Installer)
$log = Join-Path $env:USERPROFILE ("Developer - Hari\changelog\{0:yyyy-MM-dd_HHmm}_msys2.log" -f (Get-Date))
Start-Transcript -Path $log | Out-Null
$sig = Get-AuthenticodeSignature $Installer
Write-Host "Installer: $Installer | signature $($sig.Status) $($sig.SignerCertificate.Subject)"
if ($sig.Status -ne 'Valid') { Write-Host 'Bad signature, stopping.' -ForegroundColor Red; Stop-Transcript | Out-Null; return }
if (-not (Test-Path 'C:\msys64\usr\bin\bash.exe')) {
    Write-Host 'Installing MSYS2 to C:\msys64 ...' -ForegroundColor Cyan
    & $Installer in --confirm-command --accept-messages --root C:/msys64
}
$bash = 'C:\msys64\usr\bin\bash.exe'
Write-Host 'Updating MSYS2 core (pass 1 and 2) ...' -ForegroundColor Cyan
& $bash -lc 'pacman -Syuu --noconfirm'
& $bash -lc 'pacman -Syuu --noconfirm'
Write-Host 'Installing gcc, g++, gdb, make (UCRT64) ...' -ForegroundColor Cyan
& $bash -lc 'pacman -S --needed --noconfirm mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-gdb mingw-w64-ucrt-x86_64-make'
$bin = 'C:\msys64\ucrt64\bin'
$path = [Environment]::GetEnvironmentVariable('Path', 'Machine')
if ($path.Split(';') -notcontains $bin) { [Environment]::SetEnvironmentVariable('Path', "$path;$bin", 'Machine'); Write-Host "Added $bin to system PATH" }
& "$bin\gcc.exe" --version | Select-Object -First 1
& "$bin\g++.exe" --version | Select-Object -First 1
& "$bin\gdb.exe" --version | Select-Object -First 1
Write-Host 'Done. You can close this window.' -ForegroundColor Green
Stop-Transcript | Out-Null
# Undo: Settings > Apps > MSYS2 > Uninstall, then remove C:\msys64\ucrt64\bin from the system PATH.
