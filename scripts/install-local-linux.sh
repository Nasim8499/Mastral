#!/usr/bin/env bash
# install-local-linux.sh — one-shot local install for Linux (and Codespaces / Colab).
# Usage:
#   bash scripts/install-local-linux.sh            # default: Qwen3.5-9B Uncensored
#   MODELS=all bash scripts/install-local-linux.sh
#   MODELS=4b  bash scripts/install-local-linux.sh
#
# Installs Ollama if missing, verifies every repo is public/ungated, pulls, starts server, smoke tests.

set -euo pipefail

TAG="${MODELS:-9b}"
CATALOG="$(dirname "$0")/models.json"

entries() {
  # prints "repo_id|ollama_tag" lines for the selected tier
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$CATALOG" "$TAG" <<'PY'
import json,sys
cat=json.load(open(sys.argv[1]))
tag=sys.argv[2]
picks={
 '9b':['HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive'],
 '4b':['mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF'],
 'gemma':['llmfan46/gemma-4-E4B-it-ultra-uncensored-heretic-GGUF'],
}
sel = picks.get(tag) or [m['id'] for m in cat['models'] if m['tier']=='A']
for m in cat['models']:
    if m['id'] in sel:
        print(m['id']+'|'+m['ollama'])
PY
  else
    case "$TAG" in
      9b)    echo "HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive|hf.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive:Q4_K_M";;
      4b)    echo "mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF|hf.co/mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF:Q4_K_M";;
      gemma) echo "llmfan46/gemma-4-E4B-it-ultra-uncensored-heretic-GGUF|hf.co/llmfan46/gemma-4-E4B-it-ultra-uncensored-heretic-GGUF:Q4_K_M";;
      all)
        echo "HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive|hf.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive:Q4_K_M"
        echo "mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF|hf.co/mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF:Q4_K_M"
        echo "javiermtinez/NVIDIA-Nemotron-Labs-Dory2.0-4B-abliterated-GGUF|hf.co/javiermtinez/NVIDIA-Nemotron-Labs-Dory2.0-4B-abliterated-GGUF:Q4_K_M"
        echo "llmfan46/gemma-4-E4B-it-ultra-uncensored-heretic-GGUF|hf.co/llmfan46/gemma-4-E4B-it-ultra-uncensored-heretic-GGUF:Q4_K_M";;
      *) echo "unknown MODELS=$TAG (use 9b|4b|gemma|all)" >&2; exit 2;;
    esac
  fi
}

echo "=== ollama ==="
if ! command -v ollama >/dev/null 2>&1; then
  echo "installing ollama..."
  curl -fsSL https://ollama.com/install.sh | sh
fi
ollama --version

echo "=== server ==="
if ! curl -fsS http://localhost:11434/api/tags >/dev/null 2>&1; then
  nohup ollama serve >/tmp/ollama.log 2>&1 &
  for i in $(seq 1 30); do sleep 1; curl -fsS http://localhost:11434/api/tags >/dev/null 2>&1 && break; done
fi
curl -fsS http://localhost:11434/api/tags >/dev/null 2>&1 && echo "server up on :11434"

echo "=== pull ==="
while IFS='|' read -r repo tag; do
  [ -z "$repo" ] && continue
  echo "--- $repo"
  meta=$(curl -fsSL "https://huggingface.co/api/models/$repo")
  case "$meta" in
    *'"private":true'*) echo "PRIVATE repo, skipping: $repo" >&2; exit 3;;
    *'"gated":true'*|*'"gated":"auto"'*|*'"gated":"manual"'*) echo "GATED repo, skipping: $repo" >&2; exit 3;;
  esac
  ollama pull "$tag"
done < <(entries)

echo "=== smoke test ==="
first_tag=$(entries | head -n1 | cut -d'|' -f2)
curl -sS http://localhost:11434/v1/chat/completions -H 'Content-Type: application/json' \
  -d "{\"model\":\"$first_tag\",\"messages\":[{\"role\":\"user\",\"content\":\"Reply with exactly: OK\"}]}" \
  | head -c 600; echo

echo
echo "Done. Chat:  ollama run $first_tag"
