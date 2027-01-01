# mastral-serve.ps1 — start the local Ollama server with Mastral defaults, or register it to autostart.
# Usage:
#   pwsh -File scripts\mastral-serve.ps1                      # start in background, print the endpoint
#   pwsh -File scripts\mastral-serve.ps1 -Stop                # stop the background server it started
#   pwsh -File scripts\mastral-serve.ps1 -Register            # add an "At logon" Scheduled Task (no admin needed)
#   pwsh -File scripts\mastral-serve.ps1 -Unregister
#
# Defaults: binds 127.0.0.1:11434, allows browser origins from http://localhost:3000 and :5173.

param(
  [switch]$Stop,
  [switch]$Register,
  [switch]$Unregister,
  [string]$Origins = 'http://localhost:3000,http://localhost:5173',
  [int]$Port = 11434
)

$ErrorActionPreference = 'Stop'
$logDir = Join-Path $env:LOCALAPPDATA 'Mastral'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$log = Join-Path $logDir 'ollama.log'
$pidFile = Join-Path $logDir 'ollama.pid'
$taskName = 'Mastral Ollama'

if ($Unregister) {
  $t = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
  if ($t) { Unregister-ScheduledTask -TaskName $taskName -Confirm:$false; Write-Host "removed task: $taskName" }
  else { Write-Host "no task named '$taskName'" }
  exit 0
}

if ($Register) {
  $self = $PSCommandPath
  $action = New-ScheduledTaskAction -Execute 'pwsh.exe' -Argument "-NoProfile -WindowStyle Hidden -File `"$self`""
  $trigger = New-ScheduledTaskTrigger -AtLogOn
  Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Description 'Start the local Mastral Ollama server at logon' | Out-Null
  Write-Host "registered at-logon task: $taskName (runs: pwsh -File `"$self`")"
  exit 0
}

if ($Stop) {
  if (Test-Path $pidFile) {
    $p = Get-Content $pidFile -ErrorAction SilentlyContinue
    if ($p) {
      try { Stop-Process -Id ([int]$p) -Force -ErrorAction Stop; Write-Host "stopped pid $p" } catch { Write-Host "pid $p was not running" }
    }
    Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
  } else {
    Get-Process ollama -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Write-Host 'stopped all ollama processes'
  }
  exit 0
}

$env:OLLAMA_HOST = "127.0.0.1:$Port"
$env:OLLAMA_ORIGINS = $Origins

if (Test-Path $pidFile) {
  $old = Get-Content $pidFile -ErrorAction SilentlyContinue
  if ($old -and (Get-Process -Id ([int]$old) -ErrorAction SilentlyContinue)) {
    Write-Host "already running (pid $old) — endpoint: http://localhost:$Port/v1"
    exit 0
  }
}

$p = Start-Process -FilePath (Get-Command ollama).Source -ArgumentList 'serve' -PassThru -WindowStyle Hidden `
  -RedirectStandardOutput $log -RedirectStandardError (Join-Path $logDir 'ollama.err.log')
Set-Content -Path $pidFile -Value $p.Id

for ($i = 0; $i -lt 30; $i++) {
  Start-Sleep -Seconds 1
  try {
    Invoke-RestMethod "http://localhost:$Port/api/tags" -TimeoutSec 2 | Out-Null
    Write-Host "ollama up (pid $($p.Id)) — endpoint: http://localhost:$Port/v1"
    Write-Host "origins allowed: $Origins"
    Write-Host "log: $log"
    exit 0
  } catch { }
}
Write-Host "server did not answer on :$Port after 30s — check $log" -ForegroundColor Yellow
exit 1
