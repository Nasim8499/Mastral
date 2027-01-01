# Free-First Setup (Mastral)

This guide keeps the default path at **$0 in software/API fees**. It does not promise free, unlimited, or always-on compute: your electricity, internet, hardware, and any provider limits still apply.

## Recommended path

1. **Use your own computer first.** This is the most predictable no-subscription option.
2. Detect hardware before downloading a model:
   - Windows PowerShell: `pwsh -File scripts/detect-workbench.ps1`
   - Linux/macOS: `bash scripts/detect-workbench.sh`
3. Follow the detected recommendation. Do not select a model only because its file size appears to fit; runtime memory also depends on context length and other processes.
4. Install Ollama and a model:
   - Windows example: `pwsh -File scripts/install-local-windows.ps1 -Model 4b`
   - Linux/macOS example: `bash scripts/install-local-linux.sh`
   - The Linux/macOS installer defaults to the repository's 9B option; use `MODELS=4b bash scripts/install-local-linux.sh` for the smaller option.
5. Verify the local service:
   - `python scripts/verify-local.py`
   - Optional generation test: `python scripts/verify-local.py --chat`
6. Local OpenAI-compatible endpoint: `http://127.0.0.1:11434/v1`.

## Connect an app

Use these settings in a trusted app running on the same computer:

- Base URL: `http://127.0.0.1:11434/v1`
- API key: `ollama` (Ollama normally ignores this placeholder)
- Model: copy an exact model ID from `python scripts/verify-local.py` output or `ollama list`.

Do not expose port 11434 directly to the public internet. For remote access, use a properly authenticated private network/tunnel and understand its security implications. Never put private client documents into a public demo or an untrusted hosted notebook.

## If your computer cannot run a model

- Open the repository's Colab notebook: [uncensored-free-gpu.ipynb](../colab/uncensored-free-gpu.ipynb).
- Run it only in your own signed-in Colab session and check the runtime GPU before downloading weights.
- Free GPU availability, session duration, quotas, and model compatibility can change. Treat Colab as a temporary test environment, not production hosting.
- GitHub Codespaces is useful for CPU-only development and tests, but it is not a dependable GPU inference host and its free quota is limited.

## Cost and reliability facts

- Ollama and this repository's scripts are free/open-source software; model weights have separate licenses.
- Free hosted compute is limited and may disconnect, throttle, or become unavailable.
- A local model has no per-token API bill, but it uses your own hardware, power, memory, and storage.
- No model is guaranteed to be accurate, current, or suitable for immigration/legal decisions. Verify visa requirements against official government and embassy sources. Do not use generated answers as final eligibility or legal determinations.

## Troubleshooting

- If the service is not running, start Ollama and retry the verification script.
- If no model is listed, run the installer or pull a model recommended by the hardware detector.
- If generation fails from memory pressure, close other GPU-heavy apps, reduce context length, or choose a smaller quantized model.
- If an app cannot connect, confirm it runs on the same computer and uses the exact local base URL above. A browser app hosted on another device cannot reach your computer's `127.0.0.1`.

## What this setup does not provide

It does not deploy a permanent public API, bypass provider quotas, guarantee model safety/accuracy, or make a local model accessible to every user on the internet. Those require additional infrastructure and security controls.
