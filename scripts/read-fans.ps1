# Read-only: list fan RPMs using FanControl's own LibreHardwareMonitor library (run with PowerShell 7 as admin).
$out = Join-Path $env:USERPROFILE 'Developer\Developer - Hari\Changelog\fans-now.txt'
try {
  Add-Type -Path 'C:\Program Files (x86)\FanControl\LibreHardwareMonitorLib.dll'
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
  $c.Close()
  $lines + 'DONE' | Set-Content -Encoding utf8 $out
} catch { "ERROR: $($_.Exception.Message)`nDONE" | Set-Content -Encoding utf8 $out }
