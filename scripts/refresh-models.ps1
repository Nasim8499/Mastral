# refresh-models.ps1 — verify the catalog against Hugging Face, no Python needed.
# Usage:  pwsh -File scripts\refresh-models.ps1
# Reads :  scripts\models.json
# Prints:  one line per repo + a verdict. Exit 1 if any repo is dead/private/gated.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$catalogPath = Join-Path $PSScriptRoot 'models.json'
$catalog = Get-Content -Raw -Path $catalogPath | ConvertFrom-Json

Write-Host "as of: $(Get-Date -Format o)" -ForegroundColor Cyan
$bad = @()
foreach ($m in $catalog.models) {
  try {
    $info = Invoke-RestMethod -Uri "https://huggingface.co/api/models/$($m.id)" -TimeoutSec 30
    $gated = [string]$info.gated
    $ok = (-not $info.private) -and ($gated -eq 'False' -or $gated -eq 'false')
    $size = if ($null -ne $m.size_gb) { '{0,5:N2} GB' -f $m.size_gb } else { '       -' }
    Write-Host ("{0}  T{1}  {2,-64} {3}  dl={4,-9} likes={5,-6} {6}" -f `
        $(if ($ok) { 'ok     ' } else { 'BLOCKED' }), $m.tier, $m.id, $size, $info.downloads, $info.likes, ([datetime]$info.lastModified).ToString('yyyy-MM-dd'))
    if (-not $ok) { $bad += $m.id }
  } catch {
    Write-Host ("DEAD     T{1}  {2}  -> {3}" -f '', $m.tier, $m.id, $_.Exception.Message) -ForegroundColor Yellow
    $bad += $m.id
  }
}

Write-Host ''
if ($bad.Count -gt 0) {
  Write-Host "ATTENTION: $($bad.Count) repo(s) need replacing: $($bad -join ', ')" -ForegroundColor Yellow
  exit 1
}
Write-Host "All $($catalog.models.Count) repos are public, ungated and alive." -ForegroundColor Green
exit 0
