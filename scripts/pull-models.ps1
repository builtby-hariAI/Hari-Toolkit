# Pulls the small abliterated models through the running Ollama server; writes a status file for the tracker.
$ollama = Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'
$file   = Join-Path $env:USERPROFILE 'Developer\Developer - Hari\Changelog\install-models-status.json'
$models = 'huihui_ai/qwen3-abliterated:1.7b','huihui_ai/qwen2.5-coder-abliterate:1.5b','huihui_ai/qwen3-abliterated:0.6b','huihui_ai/qwen2.5-abliterate:1.5b',
          'huihui_ai/qwen2.5-coder-abliterate:0.5b','huihui_ai/qwen2.5-abliterate:0.5b','huihui_ai/gemma3-abliterated:1b','huihui_ai/llama3.2-abliterate:1b','huihui_ai/deepseek-r1-abliterated:1.5b'
$items = foreach ($m in $models) { [pscustomobject]@{ key="model:$m"; name="Pull model $($m -replace 'huihui_ai/','')"; status='queued'; started=$null; ended=$null; detail='' } }
function Save { $items | ConvertTo-Json -Depth 3 | Set-Content -Encoding utf8 $file }
Save
foreach ($it in $items) {
  $m = $it.key.Substring(6)
  $it.status='running'; $it.started=(Get-Date).ToUniversalTime().ToString('o'); $it.detail='Downloading'; Save
  & $ollama pull $m *> $null
  $it.ended=(Get-Date).ToUniversalTime().ToString('o')
  if ($LASTEXITCODE -eq 0) { $it.status='done'; $it.detail='Pulled' } else { $it.status='failed'; $it.detail='Not on Ollama or download failed' }
  Save
}
& $ollama list
