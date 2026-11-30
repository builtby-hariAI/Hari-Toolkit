# Built by Hari - MIT License
#Requires -Version 7.0
#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Read-only: list fan RPMs and key temperatures using FanControl's LibreHardwareMonitor library.
.DESCRIPTION
  Admin + PowerShell 7. Changes nothing except writing the report file (-OutFile). No -WhatIf needed.
#>
[CmdletBinding()]
param(
    [string]$FanControlDir = (Join-Path ${env:ProgramFiles(x86)} 'FanControl'),
    [string]$OutFile = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog\fans-now.txt')
)
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $OutFile) | Out-Null
$c = $null
try {
    Add-Type -Path (Join-Path $FanControlDir 'LibreHardwareMonitorLib.dll')
    $c = New-Object LibreHardwareMonitor.Hardware.Computer
    $c.IsMotherboardEnabled = $true; $c.IsGpuEnabled = $true; $c.IsCpuEnabled = $true
    $c.Open()
    $lines = @()
    foreach ($hw in $c.Hardware) {
        $hw.Update(); foreach ($sub in $hw.SubHardware) { $sub.Update() }
        $all = @($hw.Sensors) + @($hw.SubHardware | ForEach-Object { $_.Sensors })
        foreach ($s in $all) {
            if ($s.SensorType -eq 'Fan' -or ($s.SensorType -eq 'Temperature' -and $s.Name -match 'Tctl|CPU Package|GPU Core|System|Chipset')) {
                $lines += '{0} | {1} | {2} | {3}' -f $hw.Name, $s.SensorType, $s.Name, [math]::Round([double]$s.Value, 0)
            }
        }
    }
    $lines + 'DONE' | Set-Content -Encoding utf8 -Path $OutFile
    $lines | ForEach-Object { Write-Host $_ }
} catch {
    "ERROR: $($_.Exception.Message)`nDONE" | Set-Content -Encoding utf8 -Path $OutFile
    Write-Warning $_.Exception.Message
} finally {
    if ($c) { $c.Close() }
}
