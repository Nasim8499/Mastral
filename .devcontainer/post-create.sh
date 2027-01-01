#!/usr/bin/env bash
# Codespaces / devcontainer first-run: install Ollama and pull one Tier A model.
# Codespaces machines have no GPU — CPU inference only. Default here is the 4B model,
# which is the only Tier A size that is usable on a 2-core/8 GB machine.
set -euo pipefail

MODEL_TAG="${MASTRAL_MODEL:-hf.co/mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF:Q4_K_M}"

echo "==> installing ollama (if missing)"
if ! command -v ollama >/dev/null 2>&1; then
  curl -fsSL https://ollama.com/install.sh | sh
fi
ollama --version || true

echo "==> starting ollama server in background"
if ! curl -fsS http://localhost:11434/api/tags >/dev/null 2>&1; then
  nohup ollama serve >/tmp/ollama.log 2>&1 &
  for _ in $(seq 1 30); do sleep 1; curl -fsS http://localhost:11434/api/tags >/dev/null 2>&1 && break; done
fi

echo "==> pulling $MODEL_TAG"
ollama pull "$MODEL_TAG" || echo "pull failed — check disk (32 GB minimum) and network"

echo "==> available models"
ollama list || true

cat <<'EOF'

Model ready.
  curl http://localhost:11434/v1/chat/completions \
    -H 'Content-Type: application/json' \
    -d '{"model":"'"$MODEL_TAG"'","messages":[{"role":"user","content":"hello"}]}'

Or:  ollama run $MODEL_TAG

CPU-only: expect a few tokens/sec on the 4B model. For GPU speed use the Colab notebook (colab/).
EOF
