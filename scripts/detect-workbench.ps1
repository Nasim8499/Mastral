# detect-workbench.ps1 — figure out which bench this machine is and which model fits it.
# Usage: pwsh -File scripts\detect-workbench.ps1
# Prints: JSON-ready summary + a one-line recommendation + the exact pull command.
# No admin rights, no installs, no network.

$ErrorActionPreference = 'Continue'

function Get-VramMb {
  if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
    try {
      $v = (& nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>$null | Select-Object -First 1)
      if ($v) { return [int]$v.Trim() }
    } catch { }
  }
  if ($IsMacOS) { return 0 }  # unified memory: handled by RAM below
  try {
    $c = Get-CimInstance Win32_VideoController | Sort-Object AdapterRAM -Descending | Select-Object -First 1
    if ($c -and $c.AdapterRAM) { return [int]($c.AdapterRAM / 1MB) }
  } catch { }
  return 0
}

function Get-RamGb {
  if ($IsLinux -and (Test-Path /proc/meminfo)) {
    $kb = (Select-String -Path /proc/meminfo -Pattern '^MemTotal:\s+(\d+)').Matches[0].Groups[1].Value
    return [math]::Round([int]$kb / 1MB, 1)
  }
  if ($IsMacOS) {
    $b = (& sysctl -n hw.memsize 2>$null)
    if ($b) { return [math]::Round([double]$b / 1GB, 1) }
  }
  try {
    $cs = Get-CimInstance Win32_ComputerSystem
    return [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
  } catch { return 0 }
}

function Get-DiskFreeGb {
  if ($IsLinux -or $IsMacOS) {
    if (Test-Path /proc/meminfo -and -not $IsMacOS) {
      $f = (df -Pk $HOME 2>$null | Select-Object -Last 1) -split '\s+'
      if ($f.Count -ge 4) { return [math]::Round([double]$f[3] / 1MB, 1) }
    }
  }
  try {
    $d = Get-PSDrive -Name ([IO.Path]::GetPathRoot($HOME).TrimEnd('\', ':')) -ErrorAction SilentlyContinue
    if ($d) { return [math]::Round($d.Free / 1GB, 1) }
  } catch { }
  return 0
}

# --- cloud detection -------------------------------------------------------
$cloud = 'none'
if ($env:CODESPACES -eq 'true') { $cloud = 'github-codespaces' }
elseif ($env:COLAB_GPU -or (Test-Path /content 2>$null)) { $cloud = 'google-colab' }
elseif (Test-Path /kaggle/working 2>$null) { $cloud = 'kaggle' }
elseif ($env:SPACE_ID) { $cloud = 'huggingface-space' }

$vram = Get-VramMb
$ram = Get-RamGb
$disk = Get-DiskFreeGb

# --- pick a model ----------------------------------------------------------
$catalog = Get-Content -Raw (Join-Path $PSScriptRoot 'models.json') | ConvertFrom-Json
function Pick([string]$id) { $catalog.models | Where-Object { $_.id -eq $id } }
$m9 = Pick 'HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive'
$m4 = Pick 'mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF'
$m27 = Pick '0bserverx/Qwen3.8-27B-Heretic-Abliterated-Uncensored-GGUF'
$m35 = Pick 'AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF'

$tier = ''; $model = $null; $why = ''
if ($cloud -eq 'github-codespaces' -or $cloud -eq 'huggingface-space') {
  if ($ram -ge 12) { $tier = 'A'; $model = $m9; $why = 'CPU-only container, >=12 GB RAM: 9B Q4_K_M runs a few tok/s' }
  else { $tier = 'A'; $model = $m4; $why = 'CPU-only container, <12 GB RAM: 4B Q4_K_M is the only comfortable fit' }
}
elseif ($vram -ge 24000) { $tier = 'B'; $model = $m35; $why = "GPU has $([math]::Round($vram/1024,1)) GB VRAM: MoE 35B-A3B fits fully" }
elseif ($vram -ge 15000) { $tier = 'A'; $model = $m9; $why = "GPU has $([math]::Round($vram/1024,1)) GB VRAM: 9B Q4_K_M runs fully on GPU" }
elseif ($vram -ge 6000) { $tier = 'A'; $model = $m9; $why = "GPU has $([math]::Round($vram/1024,1)) GB VRAM: 9B Q4_K_M (5.63 GB) fits" }
elseif ($vram -ge 3500) { $tier = 'A'; $model = $m4; $why = "GPU has $([math]::Round($vram/1024,1)) GB VRAM: 4B Q4_K_M (2.78 GB) fits" }
elseif ($ram -ge 30) { $tier = 'B'; $model = $m27; $why = "No usable GPU, $ram GB RAM: 27B Q4_K_M via hybrid offload, ~2-4 tok/s" }
elseif ($ram -ge 12) { $tier = 'A'; $model = $m9; $why = "No GPU, $ram GB RAM: 9B Q4_K_M on CPU, slow but works" }
elseif ($ram -ge 7) { $tier = 'A'; $model = $m4; $why = "No GPU, $ram GB RAM: 4B Q4_K_M on CPU" }
else { $tier = 'A'; $model = $m4; $why = "Below minimum for a comfortable run; 4B is the smallest option" }

$verdict = if (($model.size_gb -as [double]) -and $disk -gt 0 -and $disk -lt ($model.size_gb + 10)) {
  'WARN: low disk — free space below model size + 10 GB'
} else { 'ok' }

[pscustomobject]@{
  cloud          = $cloud
  os             = if ($IsWindows) { 'windows' } elseif ($IsLinux) { 'linux' } elseif ($IsMacOS) { 'macos' } else { 'unknown' }
  vram_mb        = $vram
  ram_gb         = $ram
  disk_free_gb   = $disk
  ollama         = if (Get-Command ollama -ErrorAction SilentlyContinue) { (& ollama --version 2>$null) } else { 'not installed' }
  recommended    = if ($model) { $model.id } else { $null }
  tier           = $tier
  size_gb        = if ($model) { $model.size_gb } else { $null }
  num_ctx_hint   = if ($model) { $model.num_ctx_hint } else { $null }
  why            = $why
  disk_check     = $verdict
  pull           = if ($model) { "ollama pull $($model.ollama)" } else { $null }
  run            = if ($model) { "ollama run $($model.ollama)" } else { $null }
} | Format-List

if ($model) {
  Write-Host "`nNext commands:" -ForegroundColor Cyan
  Write-Host "  ollama pull $($model.ollama)" -ForegroundColor Green
  Write-Host "  ollama run  $($model.ollama)" -ForegroundColor Green
  if ($cloud -ne 'none') { Write-Host "Cloud bench detected ($cloud) — see docs\cloud.md before pulling." -ForegroundColor Yellow }
}
