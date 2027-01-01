# Cloud free tiers — workbench-wise

All numbers verified 2027-01-02 against each provider's own docs/pricing pages. Free-tier
quotas change; re-check the linked page before relying on a number.

## The matrix

| Bench | GPU | RAM | Disk | Free quota | Holds | Verdict |
|---|---|---|---|---|---|---|
| **Local — RTX 3050 8 GB** | 8 GB VRAM | 44 GB | 79 GB free | unlimited | Tier A all, Tier B via offload | best daily driver |
| **GitHub Codespaces** | none (CPU) | 8 GB (2-core) / 16 GB (4-core) | 32 GB | 120 core-hours + 15 GB-month storage / month for personal accounts | 4B (2-core), 9B (4-core) | works, slow, zero cost |
| **Google Colab** | T4 16 GB | ~13 GB | ~78 GB | free T4, ephemeral sessions | Tier A all + 27B/30B *do not fit 16 GB* — stay Tier A | best free GPU |
| **Kaggle Notebooks** | T4 ×2 or P100 16 GB | ~30 GB | 20 GB `/kaggle/working` | ~30 GPU-hours/week, phone-verified account | Tier A, one 27B at Q4 | good for batch |
| **HF Spaces (free)** | none (CPU basic) | 16 GB | 50 GB | free CPU basic, public space | 4B–9B GGUF via llama.cpp | demo, not production |

There is no free GPU on Codespaces and no free GPU on HF Spaces. Colab and Kaggle are the
two places free GPU inference actually exists.

## 1. GitHub Codespaces (this repo ships a devcontainer)

`.devcontainer/devcontainer.json` is already here. Steps:

1. Push this repo, open it on GitHub.
2. **Code → Codespaces → Create codespace on main** (or `+` to pick a machine).
3. Pick a machine: **4-core / 16 GB** if you want the 9B; **2-core / 8 GB** is enough for the 4B.
4. First boot runs `.devcontainer/post-create.sh`: installs Ollama, starts it, pulls the 4B model
   (`MASTRAL_MODEL` env var overrides it).
5. Port **11434** is forwarded automatically. From the Codespaces terminal:

```bash
curl http://localhost:11434/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"hf.co/mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF:Q4_K_M","messages":[{"role":"user","content":"hello"}]}'
```

Budget: a 2-core machine burns 2 core-hours per wall hour → ~60 h/month; a 4-core machine
→ ~30 h/month. Stop the codespace when idle — idle auto-stop at 30 min via settings.

To change model in Codespaces:
```bash
MASTRAL_MODEL="hf.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive:Q4_K_M" bash .devcontainer/post-create.sh
```

No GPU here: expect a few tokens per second on the 4B. Fine for config work, painful for long chats.

## 2. Google Colab (free T4 — the real free GPU)

Open `colab/uncensored-free-gpu.ipynb` → upload to Colab → **Runtime → Change runtime type → T4 GPU** → Run all.

The notebook installs Ollama, pulls the 9B model (~5.6 GB, ~2 min on Colab's pipe), runs a
smoke test, and offers an optional `cloudflared` quick-tunnel cell if you want your local app
to reach the model. The tunnel URL is public while that cell runs — treat it as a temp dev
endpoint, kill the cell when finished.

Caveats: sessions are ephemeral (weights re-download each session), the GPU is reclaimed after
a few hours of idle time, and Colab's terms prohibit using it for anything other than
interactive work — do not build a 24/7 API on it.

## 3. Kaggle Notebooks

Same recipe as Colab (plain bash cells: `curl -fsSL https://ollama.com/install.sh | sh`,
`ollama serve &`, `ollama pull ...`). Needs a phone-verified Kaggle account for GPU access.
Use it when you want ~30 GPU-hours/week and long, stable sessions instead of Colab's behaviour.

## 4. HF Spaces (free CPU)

A `Dockerfile` space running `ghcr.io/ggerganov/llama.cpp:server` mounting a GGUF works on the
free CPU basic tier for a 4B model, but the space is public and the floor is 3 public repos —
zero cost, zero privacy. Do not put a model you care about privately there.

## 5. Hosted free APIs — zero uncensored models

Verified live: OpenRouter's 18 zero-price models and this OpenCode workspace's 9 free models
contain **no** abliterated/uncensored variants. `free` + `uncensored` = local weights only.

## 6. Which model on which bench

| Model | Local 8 GB | Codespaces 2c/8G | Codespaces 4c/16G | Colab T4 16G |
|---|---|---|---|---|
| 4B heretic / Dory 4B Q4_K_M | ✅ fast | ✅ ~2–5 tok/s | ✅ ~5–10 tok/s | ✅ fast |
| Qwen3.5 9B Uncensored Q4_K_M | ✅ default | ⚠️ tight (5.6 GB) | ✅ ~3–6 tok/s | ✅ fast |
| Gemma-4 E4B heretic Q4_K_M | ✅ | ⚠️ tight | ✅ | ✅ |
| Qwen3.8 27B Heretic Q4_K_M (16.5 GB) | ⚠️ offload, ~2–4 tok/s | ❌ | ❌ | ⚠️ does not fit 16 GB — offload only |
| Muse-Glimmer 30B Q4_K_M (16.9 GB) | ⚠️ offload | ❌ | ❌ | ⚠️ offload only |
| Qwen4 35B-A3B uncensored (36–39 GB) | ⚠️ MoE offload | ❌ | ❌ | ❌ |
