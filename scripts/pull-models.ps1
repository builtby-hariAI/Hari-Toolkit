# Built by Hari - MIT License
<#
.SYNOPSIS
  Pulls a few small chat models through Ollama and writes a status file for a tracker.
.DESCRIPTION
  Not admin. Supports -WhatIf. Downloads several GB into Ollama's model folder.
  Undo: ollama rm <model>.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$OllamaPath = (Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'),
    [string]$StatusFile = (Join-Path $env:USERPROFILE 'Developer - Hari\changelog\install-models-status.json'),
    [string[]]$Models = @(
        'huihui_ai/qwen3-abliterated:1.7b', 'huihui_ai/qwen2.5-coder-abliterate:1.5b', 'huihui_ai/qwen3-abliterated:0.6b',
        'huihui_ai/qwen2.5-abliterate:1.5b', 'huihui_ai/qwen2.5-coder-abliterate:0.5b', 'huihui_ai/qwen2.5-abliterate:0.5b',
        'huihui_ai/gemma3-abliterated:1b', 'huihui_ai/llama3.2-abliterate:1b', 'huihui_ai/deepseek-r1-abliterated:1.5b'
    )
)
if (-not (Test-Path -LiteralPath $OllamaPath)) { Write-Warning "ollama.exe not found at $OllamaPath (use -OllamaPath)."; return }
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $StatusFile) -WhatIf:$false | Out-Null
$items = foreach ($m in $Models) { [pscustomobject]@{ key = "model:$m"; name = "Pull model $($m -replace 'huihui_ai/','')"; status = 'queued'; started = $null; ended = $null; detail = '' } }
function Save-Status { $items | ConvertTo-Json -Depth 3 | Set-Content -Encoding utf8 -Path $StatusFile -WhatIf:$false }
Save-Status
foreach ($it in $items) {
    $m = $it.key.Substring(6)
    if (-not $PSCmdlet.ShouldProcess($m, 'ollama pull')) { $it.status = 'skipped'; continue }
    $it.status = 'running'; $it.started = (Get-Date).ToUniversalTime().ToString('o'); $it.detail = 'Downloading'; Save-Status
    & $OllamaPath pull $m *> $null
    $it.ended = (Get-Date).ToUniversalTime().ToString('o')
    if ($LASTEXITCODE -eq 0) { $it.status = 'done'; $it.detail = 'Pulled' } else { $it.status = 'failed'; $it.detail = 'Not on Ollama or download failed' }
    Save-Status
}
& $OllamaPath list
