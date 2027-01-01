# Mastral — uncensored local AI kit

[![refresh-models](https://github.com/Nasim8499/Mastral/actions/workflows/refresh-models.yml/badge.svg)](https://github.com/Nasim8499/Mastral/actions/workflows/refresh-models.yml)
[![ci](https://github.com/Nasim8499/Mastral/actions/workflows/ci.yml/badge.svg)](https://github.com/Nasim8499/Mastral/actions/workflows/ci.yml)

Run open-weight LLMs on your own hardware or a limited free cloud tier, and wire them
into an OpenAI-compatible app. The software path can be used without a paid API key; hardware,
electricity, internet, model licences, and hosted-provider quotas still apply.

**Start here if you want the $0 software/API route:** [`docs/FREE-START.md`](docs/FREE-START.md).

**Live status table:** [`docs/MODEL-STATUS.md`](docs/MODEL-STATUS.md) — refreshed daily by
[`.github/workflows/refresh-models.yml`](.github/workflows/refresh-models.yml).

## Quick start

### 0. Detect the bench first (no installs, no network)
```powershell
pwsh -File scripts\detect-workbench.ps1        # Windows
```
```bash
bash scripts/detect-workbench.sh               # Linux · macOS · Codespaces · Colab · Kaggle
```
Prints VRAM, RAM, disk, cloud bench, the tier that fits, and the exact pull command. Choose
an install size from this report rather than assuming every computer can run the 9B model.


### Local (Windows, RTX 3050 8 GB and up)
```powershell
pwsh -File scripts\install-local-windows.ps1 -Model 9b
```
Installs Ollama if missing, checks the HF repo is public/ungated, pulls
`Qwen3.5-9B-Uncensored` at `Q4_K_M` (5.63 GB), starts the server, runs a smoke test.

### Local (Linux / macOS)
```bash
bash scripts/install-local-linux.sh            # MODELS=9b (default) | 4b | gemma | all
```

### GitHub Codespaces (CPU only, free tier)
Open the repo → **Code → Codespaces → Create codespace**. `.devcontainer/` installs Ollama,
starts it, pulls the 4B model, forwards port `11434`.
Details and free-tier quotas: [`docs/cloud.md`](docs/cloud.md).

### Google Colab (free T4 16 GB GPU)
Upload [`colab/uncensored-free-gpu.ipynb`](colab/uncensored-free-gpu.ipynb) → **Runtime →
Change runtime type → T4 GPU** → Run all. Optional Cloudflare quick tunnel cell at the end.

### Use it from your app
OpenAI-compatible endpoint at `http://127.0.0.1:11434/v1`. Verify it with
`python scripts/verify-local.py` (add `--chat` to test generation). Do not expose port 11434
publicly without authentication and network security. Snippet + env vars + CORS notes: [`docs/wire-your-app.md`](docs/wire-your-app.md).

## Models

Full catalog with sizes and pull commands: [`docs/uncensored-models-agent-guide.md`](docs/uncensored-models-agent-guide.md)
Machine-readable: [`scripts/models.json`](scripts/models.json)

| Tier | Fits | Models |
|---|---|---|
| A | single 8 GB GPU at Q4_K_M | DeepSeek-V4-Pro 4B heretic · Nemotron Dory2.0 4B abliterated · Qwen3.5 9B Uncensored · Gemma-4 E4B heretic |
| B | 30–45 GB RAM hybrid offload | Qwen4 35B-A3B Uncensored · Qwen4 35B-A3B abliterated · Qwen3.8 27B Heretic · Muse-Glimmer 1.5 30B |
| C | vLLM / transformers host | DeepSeek-V4.1-Flash 1214 Uncensored (full weights) |
| D | hosted free APIs | none — zero uncensored models on free hosted tiers |

## Bench-wise

| Bench | GPU | Free | Holds | How |
|---|---|---|---|---|
| Local RTX 3050 | 8 GB | ✅ always | Tier A, Tier B via offload | `scripts/install-local-windows.ps1` |
| GitHub Codespaces | none (CPU) | 120 core-h / month | 4B (2-core), 9B (4-core) | `.devcontainer/` |
| Google Colab | T4 16 GB | free tier | Tier A | `colab/uncensored-free-gpu.ipynb` |
| Kaggle | T4 ×2 / P100 | ~30 GPU-h / week | Tier A, 27B at Q4 | same bash recipe |
| HF Spaces (free) | none (CPU) | 16 GB RAM, public | 4B–9B GGUF | llama.cpp server space |

Full matrix and quota math: [`docs/cloud.md`](docs/cloud.md). Per-machine recipes and throughput
numbers: [`docs/bench-recipes.md`](docs/bench-recipes.md).

## Repo map

```
docs/FREE-START.md                      free-first setup, realistic limits, and troubleshooting
docs/uncensored-models-agent-guide.md   paste-ready install guide for any agent
docs/bench-recipes.md                   per-bench recipes + throughput table
docs/cloud.md                           Codespaces / Colab / Kaggle / HF Spaces, free-tier math
docs/wire-your-app.md                   OpenAI-compatible client snippets, CORS, num_ctx
docs/MODEL-STATUS.md                    live status table (committed daily)
scripts/models.json                     catalog: source of truth
scripts/detect-workbench.ps1|.sh        hardware + cloud detection → which tier fits
scripts/check_models.py                 live check (any OS) → docs/MODEL-STATUS.md
scripts/verify-local.py                 verify local Ollama + OpenAI-compatible API
scripts/refresh-models.ps1              live check (Windows, no Python needed)
scripts/install-local-windows.ps1       one-shot local install (Windows)
scripts/install-local-linux.sh          one-shot local install (Linux)
scripts/mastral-serve.ps1               serve with defaults · autostart task · stop
scripts/systemd/ollama.service          Linux systemd unit with sane origins
.devcontainer/                          Codespaces setup: Ollama + model + port 11434
colab/uncensored-free-gpu.ipynb         free T4 GPU notebook
.github/workflows/refresh-models.yml    daily catalog verification
.github/workflows/ci.yml                JSON / YAML / bash / python / PowerShell validation
```

## Notes

- **Uncensored means you own the output.** These weights ship without refusal behaviour. That is
  the point — and the responsibility is the operator's.
- **No hosted filter is bypassed here.** Free hosted APIs are verified to have no uncensored
  models; the only free uncensored route is local or a self-run cloud instance.
- **Weights are never committed.** `.gitignore` blocks `*.gguf`, `*.safetensors`, `.env`, `service.json`.
- **Nothing here is affiliated with the model authors** — names and repos belong to their owners.
- **License:** code and docs MIT (see [`LICENSE`](LICENSE)); each model keeps its own license on Hugging Face.

Original scaffold: AI Studio ("Built with AI Studio").
