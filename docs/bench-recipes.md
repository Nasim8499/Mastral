# Bench recipes — one page per machine

Pick your bench, run the commands, done. Every recipe is self-contained.
Model catalog: [`scripts/models.json`](../scripts/models.json) · live status: [`MODEL-STATUS.md`](MODEL-STATUS.md)

**First, always:**
```powershell
pwsh -File scripts\detect-workbench.ps1     # Windows
```
```bash
bash scripts/detect-workbench.sh            # Linux / macOS / Codespaces / Colab / Kaggle
```
It prints VRAM, RAM, disk, cloud bench, the tier that fits, and the exact pull command.

---

## 1. Windows + NVIDIA (this bench: RTX 3050 8 GB · 44 GB RAM)

```powershell
# one-shot: install ollama if missing, verify repo, pull, smoke test
pwsh -File scripts\install-local-windows.ps1 -Model 9b

# serve with sane defaults + browser origins, or register at logon
pwsh -File scripts\mastral-serve.ps1
pwsh -File scripts\mastral-serve.ps1 -Register     # at-logon Scheduled Task, no admin
pwsh -File scripts\mastral-serve.ps1 -Stop
```
- Endpoint: `http://localhost:11434/v1`
- `num_ctx`: ≤ 16384 for 9B Q4_K_M, ≤ 32768 for 4B Q4_K_M
- Expected: 9B Q4_K_M **~30–45 tok/s** (fully in 8 GB VRAM), 4B **~70–110 tok/s**
- Alternative GUI: LM Studio → load the same GGUF → enable local server on 1234 → point `MASTRAL_BASE_URL=http://localhost:1234/v1`

## 2. Linux + NVIDIA

```bash
bash scripts/install-local-linux.sh                 # default 9B; MODELS=4b|gemma|all
# systemd (user-level, no sudo):
mkdir -p ~/.config/systemd/user
cp scripts/systemd/ollama.service ~/.config/systemd/user/
systemctl --user daemon-reload && systemctl --user enable --now ollama
loginctl enable-linger "$USER"                      # keep it alive after logout
systemctl --user status ollama
```
- If installed system-wide (`/etc/systemd/system/`), set `User=your-user` and `ExecStart=/usr/local/bin/ollama serve` inside the unit.
- `OLLAMA_MODELS=%h/.ollama/models` keeps weights in your home; move it to a fast disk if you have one.

## 3. Linux / VPS, CPU only, no GPU

```bash
MODELS=4b bash scripts/install-local-linux.sh       # 4B Q4_K_M = 2.78 GB
ollama run hf.co/mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF:Q4_K_M --verbose
```
- Expect **~3–8 tok/s** on 4–8 modern vCPU. Keep `num_ctx` at 8192 to stay inside RAM.
- Do not put a 9B+ in a 4 GB container — it will OOM on context growth, not at load.

## 4. macOS / Apple Silicon

```bash
brew install ollama
ollama serve &
bash scripts/detect-workbench.sh
MODELS=9b bash scripts/install-local-linux.sh
```
- Apple Silicon uses unified memory as both VRAM and RAM: 16 GB machine → 9B Q4_K_M comfortably, 36 GB+ → 27B/30B Q4_K_M.
- LM Studio's MLX backend is usually faster than GGUF on Apple Silicon; set `MASTRAL_BASE_URL=http://localhost:1234/v1` and load the abliterated/heretic model there.

## 5. GitHub Codespaces (CPU, free tier)

1. Push the repo (already done) → **Code → Codespaces → Create codespace on main**.
2. Machine: **2-core / 8 GB** for the 4B, **4-core / 16 GB** for the 9B.
3. `.devcontainer/post-create.sh` runs on first boot: installs Ollama, starts it, pulls the 4B (`MASTRAL_MODEL` overrides).
4. Port **11434** is forwarded; test from the Codespaces terminal.

Quota math (personal account, free): 120 core-hours + 15 GB-month storage.
2-core ≈ 60 wall hours/month · 4-core ≈ 30 wall hours/month. Set idle auto-stop to 30 min.

```bash
# switch model inside the codespace
MASTRAL_MODEL="hf.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive:Q4_K_M" bash .devcontainer/post-create.sh
```

## 6. Google Colab (free T4 16 GB)

`colab/uncensored-free-gpu.ipynb` → **Runtime → Change runtime type → T4 GPU** → Run all.
Tier A fits comfortably. 27B/30B at Q4_K_M (16.5–16.9 GB) does **not** fit 16 GB — it will spill to RAM and crawl; keep those for the 8 GB local card's hybrid offload or a bigger GPU.
Last cell: optional `cloudflared` quick tunnel to reach the model from your app (public while running — kill the cell when done).

## 7. Kaggle Notebooks

Phone-verify the account, create a notebook, GPU on. Same bash steps as Colab:
```bash
!curl -fsSL https://ollama.com/install.sh | sh
!nohup ollama serve >/tmp/ollama.log 2>&1 &
!sleep 5 && ollama pull hf.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive:Q4_K_M
```
~30 GPU-hours/week; sessions are long-lived compared to Colab.

## 8. Hugging Face Spaces (free CPU basic)

Docker space with `ghcr.io/ggerganov/llama.cpp:server` serving a 4B GGUF, 2 vCPU / 16 GB / 50 GB.
Works; public by design. Ceiling: not for private or heavy use.

## 9. vLLM host (paid GPU rental — Tier C full weights)

```bash
pip install vllm
vllm serve OpenUncensored/DeepSeek-V4.1-Flash-1214-Uncensored \
  --max-model-len 16384 --gpu-memory-utilization 0.92 --port 8000
# endpoint: http://localhost:8000/v1
```
Needs 80 GB-class VRAM for the full-weight bake. This is the one bench that is not free.

---

## Throughput expectations (order of magnitude)

| Bench | 4B Q4_K_M | 9B Q4_K_M | 27B/30B Q4_K_M | 35B-A3B Q4_K_M |
|---|---|---|---|---|
| RTX 3050 8 GB | 70–110 tok/s | 30–45 tok/s | 2–4 tok/s (offload) | 5–9 tok/s (MoE offload) |
| Colab T4 16 GB | 60–90 tok/s | 25–40 tok/s | — (spill only) | — |
| Codespaces 4c/16G | 5–10 tok/s | 3–6 tok/s | — | — |
| Codespaces 2c/8G | 2–5 tok/s | tight | — | — |
| Linux VPS 4–8 vCPU | 3–8 tok/s | 1–3 tok/s | — | — |

Numbers assume Q4_K_M, `num_ctx` at the hint in the catalog, and no other GPU load. Measure your own:
`ollama run <tag> --verbose "hello"` prints `eval rate`.
