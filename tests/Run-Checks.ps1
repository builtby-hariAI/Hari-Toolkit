# Built by Hari - MIT License
<#
.SYNOPSIS
  Static checks only (nothing in scripts\ is ever run): parse every .ps1, run PSScriptAnalyzer, compile the .py
  files, and confirm the licence header is the first line of every script.
.DESCRIPTION
  Exit code 0 = all good, 1 = something failed. If PSScriptAnalyzer cannot be installed the analyzer step is skipped
  with a note (use -RequireAnalyzer in CI to make that a failure).
#>
[CmdletBinding()]
param([switch]$RequireAnalyzer)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$failed = 0
$header = '# Built by Hari - MIT License'

Write-Host '== Parse + header ==' -ForegroundColor Cyan
foreach ($f in Get-ChildItem -Path $root -Recurse -Include *.ps1 -File | Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' }) {
    $tokens = $null; $errs = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errs)
    if ($errs.Count) { $failed++; $errs | ForEach-Object { Write-Host "FAIL parse $($f.Name):$($_.Extent.StartLineNumber) $($_.Message)" -ForegroundColor Red } }
    else { Write-Host "ok   parse $($f.Name)" }
    if ((Get-Content -LiteralPath $f.FullName -TotalCount 1) -ne $header) { $failed++; Write-Host "FAIL header $($f.Name)" -ForegroundColor Red }
}
foreach ($f in Get-ChildItem -Path (Join-Path $root 'scripts') -Include *.py, *.cmd -File -Recurse) {
    $first = Get-Content -LiteralPath $f.FullName -TotalCount 1
    if ($first -ne $header -and $first -ne 'REM Built by Hari - MIT License') { $failed++; Write-Host "FAIL header $($f.Name)" -ForegroundColor Red }
}

Write-Host "`n== PSScriptAnalyzer ==" -ForegroundColor Cyan
try {
    if (-not (Get-Module -ListAvailable -Name PSScriptAnalyzer)) {
        Install-Module PSScriptAnalyzer -Scope CurrentUser -Force -AllowClobber -ErrorAction Stop
    }
    Import-Module PSScriptAnalyzer -ErrorAction Stop
    $settings = Join-Path $root 'PSScriptAnalyzerSettings.psd1'
    $res = Invoke-ScriptAnalyzer -Path $root -Recurse -Settings $settings
    if ($res) { $res | Format-Table RuleName, Severity, ScriptName, Line, Message -AutoSize -Wrap | Out-String -Width 200 | Write-Host }
    $bad = @($res | Where-Object { $_.Severity -in 'Error', 'Warning' })
    if ($bad.Count) { $failed++; Write-Host "FAIL analyzer: $($bad.Count) warning/error finding(s)" -ForegroundColor Red } else { Write-Host 'ok   analyzer' }
} catch {
    if ($RequireAnalyzer) { $failed++; Write-Host "FAIL analyzer unavailable: $($_.Exception.Message)" -ForegroundColor Red }
    else { Write-Host "SKIP analyzer (could not install/load): $($_.Exception.Message)" -ForegroundColor Yellow }
}

Write-Host "`n== Python compile ==" -ForegroundColor Cyan
$py = Get-Command python, python3, py -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $py) { Write-Host 'SKIP python not found' -ForegroundColor Yellow }
else {
    foreach ($f in Get-ChildItem -Path $root -Recurse -Include *.py -File | Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' }) {
        & $py.Source -I -m py_compile $f.FullName
        if ($LASTEXITCODE -ne 0) { $failed++; Write-Host "FAIL py_compile $($f.Name)" -ForegroundColor Red } else { Write-Host "ok   py_compile $($f.Name)" }
    }
}

if ($failed) { Write-Host "`n$failed check(s) failed." -ForegroundColor Red; exit 1 }
Write-Host "`nAll checks passed." -ForegroundColor Green
exit 0
