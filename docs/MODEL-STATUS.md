# Model status — live check

As of: `2027-01-02 18:21 UTC` (seeded by hand from `scripts/refresh-models.ps1`; the daily
GitHub Action rewrites this file from `scripts/check_models.py`).

Reference bench: RTX 3050 8GB · 44 GB RAM · 79 GB free disk · Ollama 0.40.26

| Status | Tier | Model | Repo | Q4_K_M | Downloads | Likes | Updated |
|---|---|---|---|---|---|---|---|
| ok | A | DeepSeek-V4-Pro 4B heretic | `mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF` | 2.78 GB | 1407409 | 877 | 2026-11-18 |
| ok | A | Nemotron Dory2.0 4B abliterated | `javiermtinez/NVIDIA-Nemotron-Labs-Dory2.0-4B-abliterated-GGUF` | 2.69 GB | 26225 | 58 | 2026-12-28 |
| ok | A | Qwen3.5 9B Uncensored (Aggressive) | `HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive` | 5.63 GB | 1264677 | 2854 | 2026-06-05 |
| ok | A | Gemma-4 E4B ultra-uncensored-heretic | `llmfan46/gemma-4-E4B-it-ultra-uncensored-heretic-GGUF` | 5.34 GB | 345840 | 464 | 2026-11-19 |
| ok | B | Qwen4 35B-A3B Uncensored | `AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF` | 38.58 GB | 22673218 | 5581 | 2026-12-30 |
| ok | B | Qwen4 35B-A3B abliterated (SC117) | `SC117/Qwen4-35B-A3B-abliterated-UD-GGUF` | 35.18 GB | 14189170 | 2387 | 2026-12-31 |
| ok | B | Qwen3.8 27B Heretic abliterated | `0bserverx/Qwen3.8-27B-Heretic-Abliterated-Uncensored-GGUF` | 16.55 GB | 6773262 | 1154 | 2026-12-31 |
| ok | B | Muse-Glimmer 1.5 30B Uncensored | `AtomicChat/Muse-Glimmer-1.5-30B-Uncensored-GGUF` | 16.94 GB | 5866419 | 1519 | 2026-12-30 |
| ok | C | DeepSeek-V4.1-Flash 1214 Uncensored (full weights) | `OpenUncensored/DeepSeek-V4.1-Flash-1214-Uncensored` | — | 14173 | 1217 | 2026-12-31 |

**9/9** repos are public, ungated and alive.

_Sizes are the Q4_K_M GGUF as listed on Hugging Face (decimal GB)._
