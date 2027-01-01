#!/usr/bin/env bash
# Runs on every container start: make sure the Ollama server is listening.
set -euo pipefail

if command -v ollama >/dev/null 2>&1; then
  if ! curl -fsS http://localhost:11434/api/tags >/dev/null 2>&1; then
    nohup ollama serve >/tmp/ollama.log 2>&1 &
    for _ in $(seq 1 20); do sleep 1; curl -fsS http://localhost:11434/api/tags >/dev/null 2>&1 && break; done
  fi
  curl -fsS http://localhost:11434/api/tags >/dev/null 2>&1 && echo "ollama server: up on :11434"
fi
