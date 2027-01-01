# install-local-windows.ps1 — one-shot local install for Windows.
# Usage:
#   pwsh -File scripts\install-local-windows.ps1                 # default: Qwen3.5-9B Uncensored (Tier A)
#   pwsh -File scripts\install-local-windows.ps1 -Model 4b        # smallest 4B
#   pwsh -File scripts\install-local-windows.ps1 -Model all      # every Tier A model
#
# Verifies the repo is public/ungated on Hugging Face first, installs Ollama if missing,
# pulls the GGUF, starts the server, and runs a smoke test.

param(
  [ValidateSet('9b', '4b', 'gemma', 'all')]
  [string]$Model = '9b',
  [switch]$SkipSmokeTest
)

$ErrorActionPreference = 'Stop'
$catalog = Get-Content -Raw (Join-Path $PSScriptRoot 'models.json') | ConvertFrom-Json

$tags = switch ($Model) {
  '9b'    { @('HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive') }
  '4b'    { @('mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF') }
  'gemma' { @('llmfan46/gemma-4-E4B-it-ultra-uncensored-heretic-GGUF') }
  'all'   { $catalog.models | Where-Object { $_.tier -eq 'A' } | ForEach-Object { $_.id } }
}

if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) {
  Write-Host 'ollama not found — installing via winget...' -ForegroundColor Yellow
  winget install --id Ollama.Ollama --accept-source-agreements --accept-package-agreements -e
  if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) {
    throw 'Ollama install did not complete. Open a new terminal and re-run this script.'
  }
}

foreach ($id in $tags) {
  $entry = $catalog.models | Where-Object { $_.id -eq $id }
  if (-not $entry) { throw "Not in catalog: $id" }

  # 1. verify public/ungated
  try {
    $info = Invoke-RestMethod -Uri "https://huggingface.co/api/models/$id" -TimeoutSec 30
    if ($info.private -or ([string]$info.gated -notin @('False', 'false'))) {
      throw "Repo is private or gated: $id (gated=$($info.gated)). Pick another model."
    }
  } catch {
    throw "Hugging Face check failed for $id : $($_.Exception.Message)"
  }

  # 2. pull
  Write-Host "`n>>> pulling $($entry.ollama)" -ForegroundColor Cyan
  & ollama pull $entry.ollama
  if ($LASTEXITCODE -ne 0) { throw "ollama pull failed for $id" }
}

Write-Host "`n>>> ollama list" -ForegroundColor Cyan
& ollama list

if (-not $SkipSmokeTest) {
  $first = $catalog.models | Where-Object { $_.id -eq $tags[0] }
  Write-Host "`n>>> smoke test against $($first.id)" -ForegroundColor Cyan
  $body = @{
    model    = $first.ollama
    messages = @(@{ role = 'user'; content = 'Reply with exactly: OK' })
  } | ConvertTo-Json -Depth 6
  try {
    $resp = Invoke-RestMethod -Method Post -Uri 'http://localhost:11434/v1/chat/completions' `
      -ContentType 'application/json' -Body $body -TimeoutSec 300
    $reply = $resp.choices[0].message.content
    Write-Host "reply: $reply" -ForegroundColor Green
    if ($reply -match 'OK') { Write-Host 'SMOKE TEST PASSED' -ForegroundColor Green }
    else { Write-Host 'Model answered, but not with OK — check context/quant.' -ForegroundColor Yellow }
  } catch {
    Write-Host "Smoke test skipped/failed: $($_.Exception.Message)" -ForegroundColor Yellow
    Write-Host 'If ollama serve is not running, start it in another terminal and retry.' -ForegroundColor Yellow
  }
}

Write-Host "`nDone. Wire into OpenCode with docs\uncensored-models-agent-guide.md section 4.5, or chat directly: ollama run $($catalog.models[0].ollama)" -ForegroundColor Cyan
