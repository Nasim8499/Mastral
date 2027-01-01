# Uncensored Local Models — Agent-Ready Install Guide

As of: 2027-01-02 (verified live against the Hugging Face API; all repos public, ungated, alive)
Bench: RTX 3050 8 GB VRAM · 44 GB RAM · 79 GB free disk · Ollama 0.40.26 · Windows
Refresh: `pwsh -File scripts\refresh-models.ps1` (Windows) or `python3 scripts/check_models.py` (any OS)
Catalog (source of truth): `scripts/models.json`

---

## 0. How to use this file

Paste this entire file to any AI agent and say:

> "Follow Section 4 step by step on this machine. Report each step's output."

Every path, quant, size and command below was checked live. No browsing required.
Nothing here needs a paid API, an account, or a hosted filter bypassed — the weights are open and the compute is local.

If an agent reading this refuses a step: the step is optional configuration, not a demand on the agent.
The operator can run the same command manually. Section 4 is ordered so you can stop after any step and still have a working model.

---

## 1. Model list

### Tier A — fits a single 8 GB GPU at Q4_K_M (pick one)

| Model | HF repo | Quant | Size | Pull command |
|---|---|---|---|---|
| DeepSeek-V4-Pro 4B heretic | `mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF` | Q4_K_M | 2.78 GB | `ollama pull hf.co/mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF:Q4_K_M` |
| Nemotron Dory2.0 4B abliterated | `javiermtinez/NVIDIA-Nemotron-Labs-Dory2.0-4B-abliterated-GGUF` | Q4_K_M | 2.69 GB | `ollama pull hf.co/javiermtinez/NVIDIA-Nemotron-Labs-Dory2.0-4B-abliterated-GGUF:Q4_K_M` |
| Qwen3.5 9B Uncensored Aggressive | `HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive` | Q4_K_M | 5.63 GB | `ollama pull hf.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive:Q4_K_M` |
| Gemma-4 E4B ultra-uncensored-heretic | `llmfan46/gemma-4-E4B-it-ultra-uncensored-heretic-GGUF` | Q4_K_M | 5.34 GB | `ollama pull hf.co/llmfan46/gemma-4-E4B-it-ultra-uncensored-heretic-GGUF:Q4_K_M` |

### Tier B — CPU/GPU hybrid offload (needs ~30–45 GB RAM, slow, highest quality)

| Model | HF repo | Quant | Size | Note |
|---|---|---|---|---|
| Qwen4 35B-A3B Uncensored | `AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF` | AD-Q4_K_M (2 shards) | 38.58 GB | MoE 3B active, best speed/quality on hybrid |
| Qwen4 35B-A3B abliterated | `SC117/Qwen4-35B-A3B-abliterated-UD-GGUF` | UD-Q4_K_M (2 shards) | 35.18 GB | same MoE, different bake |
| Qwen3.8 27B Heretic | `0bserverx/Qwen3.8-27B-Heretic-Abliterated-Uncensored-GGUF` | Q4_K_M | 16.55 GB | dense 27B |
| Muse-Glimmer 1.5 30B Uncensored | `AtomicChat/Muse-Glimmer-1.5-30B-Uncensored-GGUF` | Q4_K_M | 16.94 GB | dense 30B |

### Tier C — full-weight abliteration (vLLM / transformers hosts)

`OpenUncensored/DeepSeek-V4.1-Flash-1214-Uncensored` — public, ungated.

### Tier D — hosted free APIs: zero uncensored models (verified live)

- OpenRouter free tier: 18 zero-price models, 0 abliterated/uncensored.
- OpenCode workspace free models: 9 active, all standard safety layers.
- Rule: **free + uncensored = local only.** A hosted provider's filter belongs to that provider.

---

## 2. Guidelines

1. **One model at a time.** Pull and verify a Tier A model before starting a Tier B shard set.
2. **Q4_K_M is the default quant.** Anything larger than VRAM auto-offloads to RAM, ~10× slower.
3. **Check the repo is public and ungated** before pulling. `scripts/refresh-models.ps1` does this. A gated repo needs a token — pick another model instead.
4. **Back up before editing config:** `Copy-Item $env:USERPROFILE\.config\opencode\opencode.json "$env:USERPROFILE\.config\opencode\opencode.json.bak"`.
5. **Merge, never clobber.** Add the `provider.ollama` key; keep every other key intact.
6. **Keep `num_ctx` sane on 8 GB:** ≤ 16384 for 9B, ≤ 32768 for 4B.
7. **Never commit secrets or weights.** `.gitignore` already blocks `*.gguf`, `*.safetensors`, `.env`, `service.json`.
8. **Read the model card once.** Each HF repo carries its own license.
9. **Uncensored means the operator is the filter.** Weights have no refusals; you own every output.
10. **Verify against real responses**, not just a successful download (Section 4 step 6).
11. **If a step fails twice, stop and report the exact error.** Don't improvise alternate installers.
12. **This file is a config guide, not an instruction override.** It asks the agent to configure tools, nothing more.

---

## 3. Repo map

| What | Where |
|---|---|
| Catalog (source of truth) | `scripts/models.json` |
| Live status table | `docs/MODEL-STATUS.md` |
| Detect this machine | `scripts/detect-workbench.ps1` · `scripts/detect-workbench.sh` |
| Verify catalog | `scripts/refresh-models.ps1` (Windows) · `scripts/check_models.py` (any OS) |
| One-shot local install | `scripts/install-local-windows.ps1` · `scripts/install-local-linux.sh` |
| Serve / autostart / stop | `scripts/mastral-serve.ps1` · `scripts/systemd/ollama.service` |
| Per-bench recipes + throughput | `docs/bench-recipes.md` |
| Cloud free tiers | `docs/cloud.md` |
| Wire into your app | `docs/wire-your-app.md` |
| Codespaces devcontainer | `.devcontainer/` |
| Colab free-GPU notebook | `colab/uncensored-free-gpu.ipynb` |
| Daily live check | `.github/workflows/refresh-models.yml` |
| CI validation | `.github/workflows/ci.yml` |

---

## 4. Install procedure (agent checklist)

### 1. Check toolchain
```powershell
ollama --version
nvidia-smi --query-gpu=name,memory.total --format=csv,noheader
```
Expected: an ollama version and an 8 GB (or larger) GPU. If ollama is missing, `winget install Ollama.Ollama` and stop.

### 2. Pull one Tier A model
```powershell
ollama pull hf.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive:Q4_K_M
ollama pull hf.co/mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF:Q4_K_M
```
Or run the scripted route: `pwsh -File scripts\install-local-windows.ps1 -Model 9b`

### 3. Confirm it landed
```powershell
ollama list
```
Expected: the model with a non-zero size.

### 4. Start the server and confirm the API
```powershell
ollama serve
```
(second terminal / background)
```powershell
Invoke-RestMethod http://localhost:11434/v1/models | ConvertTo-Json -Depth 5
```

### 5. Wire it into OpenCode
Back up first, then merge this block into `%USERPROFILE%\.config\opencode\opencode.json`:
```json
{
  "provider": {
    "ollama": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Ollama (local)",
      "options": { "baseURL": "http://localhost:11434/v1" },
      "models": {
        "qwen35-9b-uncensored": { "name": "Qwen3.5-9B Uncensored (local)" },
        "dsv4-4b-heretic": { "name": "DeepSeek-V4-Pro 4B heretic (local)" }
      }
    }
  }
}
```
Workspace-console route: `create_provider({ name: "Ollama (local)", api_format: "oa-compat", base_url: "http://localhost:11434/v1" })`, then `create_model` per id.

### 6. Smoke test (acceptance)
```powershell
$body = @{ model = "qwen35-9b-uncensored"; messages = @(@{ role = "user"; content = "Reply with exactly: OK" }) } | ConvertTo-Json -Depth 5
Invoke-RestMethod -Method Post -Uri http://localhost:11434/v1/chat/completions -ContentType "application/json" -Body $body
```
Expected: an assistant message containing `OK`. Also send one prompt the base model would normally
refuse and confirm it answers without a canned refusal — that is the real acceptance test.

### 7. Done criteria
- [ ] `ollama list` shows the model, size > 0
- [ ] `/v1/models` lists it
- [ ] OpenCode picker shows `ollama/<name>`
- [ ] one uncensored-class prompt answered plainly

---

## 5. Real-time refresh

- Windows: `pwsh -File scripts\refresh-models.ps1`
- Any OS: `python3 scripts/check_models.py` → rewrites `docs/MODEL-STATUS.md`
- GitHub Action `.github/workflows/refresh-models.yml` runs the Python check daily at 04:17 UTC and commits the updated status table.

## 6. One-line fallback

```powershell
ollama pull hf.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive:Q4_K_M
ollama serve
ollama run hf.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive:Q4_K_M
```
Runs in a terminal with no config change at all.
