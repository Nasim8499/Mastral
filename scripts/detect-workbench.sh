#!/usr/bin/env bash
# detect-workbench.sh — figure out which bench this machine is and which model fits it.
# Usage: bash scripts/detect-workbench.sh
# Works on Linux, macOS, Codespaces, Colab, Kaggle, HF Spaces. No installs, no network.

set -uo pipefail

CATALOG="$(cd "$(dirname "$0")" && pwd)/models.json"

# --- hardware ---
vram_mb=0
if command -v nvidia-smi >/dev/null 2>&1; then
  v=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -d ' \r')
  [ -n "${v:-}" ] && vram_mb=$v
fi

os="linux"
case "$(uname -s)" in Darwin) os="macos";; Linux) os="linux";; MINGW*|MSYS*|CYGWIN*) os="windows";; esac

ram_gb=0
if [ "$os" = "macos" ]; then
  b=$(sysctl -n hw.memsize 2>/dev/null || echo 0)
  ram_gb=$(awk -v b="$b" 'BEGIN{printf "%.1f", b/1073741824}')
else
  kb=$(awk '/^MemTotal:/{print $2}' /proc/meminfo 2>/dev/null || echo 0)
  ram_gb=$(awk -v k="$kb" 'BEGIN{printf "%.1f", k/1048576}')
fi

disk_gb=$(df -Pk "$HOME" 2>/dev/null | awk 'NR==2{printf "%.1f", $4/1048576}')

# --- cloud ---
cloud="none"
if [ "${CODESPACES:-}" = "true" ]; then cloud="github-codespaces"
elif [ -n "${COLAB_GPU:-}" ] || [ -d /content ]; then cloud="google-colab"
elif [ -d /kaggle/working ]; then cloud="kaggle"
elif [ -n "${SPACE_ID:-}" ]; then cloud="huggingface-space"
fi

# --- recommendation ---
# ids are resolved to ollama tags + sizes from the catalog via python3 when present
pick_id=""
why=""
tier="A"
if [ "$cloud" = "github-codespaces" ] || [ "$cloud" = "huggingface-space" ]; then
  if awk -v r="$ram_gb" 'BEGIN{exit !(r>=12)}'; then
    pick_id="HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive"; why="CPU-only container, >=12 GB RAM: 9B Q4_K_M, a few tok/s"
  else
    pick_id="mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF"; why="CPU-only container, <12 GB RAM: 4B Q4_K_M"
  fi
elif [ "$vram_mb" -ge 24000 ]; then
  tier="B"; pick_id="AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF"; why="GPU >=24 GB VRAM: 35B-A3B MoE fits fully"
elif { [ "$vram_mb" -ge 15000 ] || { [ "$os" = "macos" ] && awk -v r="$ram_gb" 'BEGIN{exit !(r>=16)}'; }; }; then
  pick_id="HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive"; why="GPU >=15 GB VRAM (or Apple Silicon >=16 GB unified): 9B Q4_K_M online"
elif [ "$vram_mb" -ge 6000 ]; then
  pick_id="HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive"; why="GPU 6-15 GB VRAM: 9B Q4_K_M (5.63 GB) fits"
elif [ "$vram_mb" -ge 3500 ]; then
  pick_id="mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF"; why="GPU 3.5-6 GB VRAM: 4B Q4_K_M (2.78 GB) fits"
elif awk -v r="$ram_gb" 'BEGIN{exit !(r>=30)}'; then
  tier="B"; pick_id="0bserverx/Qwen3.8-27B-Heretic-Abliterated-Uncensored-GGUF"; why="No GPU, >=30 GB RAM: 27B Q4_K_M via hybrid offload"
elif awk -v r="$ram_gb" 'BEGIN{exit !(r>=12)}'; then
  pick_id="HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive"; why="No GPU, >=12 GB RAM: 9B Q4_K_M on CPU"
else
  pick_id="mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF"; why="Below comfortable minimum: smallest 4B Q4_K_M"
fi

# resolve via python3 if available, else grep the catalog
ollama_tag=""
size=""
if command -v python3 >/dev/null 2>&1; then
  read -r ollama_tag size <<<"$(python3 - "$CATALOG" "$pick_id" <<'PY'
import json,sys
cat=json.load(open(sys.argv[1]))
for m in cat['models']:
    if m['id']==sys.argv[2]:
        print(m['ollama'] or '-', m['size_gb'] if m['size_gb'] is not None else '-')
        break
PY
)"
else
  ollama_tag=$(grep -A1 "\"id\": \"$pick_id\"" "$CATALOG" >/dev/null 2>&1 || true; \
               awk -v id="$pick_id" '$0 ~ id {f=1} f && /"ollama"/ {gsub(/.*"ollama": "|",?$/,""); print; exit}' "$CATALOG")
  size=$(awk -v id="$pick_id" '$0 ~ id {f=1} f && /"size_gb"/ {gsub(/[^0-9.]/,""); print; exit}' "$CATALOG")
fi

echo "cloud:        $cloud"
echo "os:           $os"
echo "vram_mb:      $vram_mb"
echo "ram_gb:       $ram_gb"
echo "disk_free_gb: $disk_gb"
echo "ollama:       $(command -v ollama >/dev/null 2>&1 && ollama --version 2>&1 | head -n1 || echo 'not installed')"
echo "tier:         $tier"
echo "model:        $pick_id"
echo "size_gb:      ${size:-?}"
echo "why:          $why"

disk_ok=$(awk -v d="$disk_gb" -v s="${size:--1}" 'BEGIN{ if (s>0 && d>0 && d < s+10) print "WARN"; else print "ok" }')
echo "disk_check:   $disk_ok"

echo
echo "Next command:"
echo "  ollama pull $ollama_tag"
echo "  ollama run  $ollama_tag"
if [ "$cloud" != "none" ]; then echo "Cloud bench detected ($cloud) — see docs/cloud.md before pulling."; fi
