# Wire the uncensored model into your app

Ollama exposes an OpenAI-compatible endpoint at `http://localhost:11434/v1`, so anything that
already talks to OpenAI can point at it with **two env vars** and no code change.

## Env

```bash
MASTRAL_BASE_URL=http://localhost:11434/v1
MASTRAL_MODEL=llama       # placeholder, see the next section — Ollama accepts the tag
# exact tag after pull:
#   hf.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive:Q4_K_M
#   hf.co/mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF:Q4_K_M
MASTRAL_API_KEY=ollama    # any non-empty string; Ollama ignores it
```

## Node / TS (fetch, no SDK)

```ts
const BASE = process.env.MASTRAL_BASE_URL ?? "http://localhost:11434/v1";
const MODEL = process.env.MASTRAL_MODEL ?? "hf.co/mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF:Q4_K_M";

export async function chat(messages: { role: "system" | "user" | "assistant"; content: string; }[]) {
  const res = await fetch(`${BASE}/chat/completions`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${process.env.MASTRAL_API_KEY ?? "ollama"}`,
    },
    body: JSON.stringify({ model: MODEL, messages, temperature: 0.7, stream: false }),
  });
  if (!res.ok) throw new Error(`local model ${res.status}: ${await res.text()}`);
  const data = await res.json();
  return data.choices[0].message.content as string;
}
```

## OpenAI SDK drop-in

```ts
import OpenAI from "openai";

export const local = new OpenAI({
  baseURL: process.env.MASTRAL_BASE_URL ?? "http://localhost:11434/v1",
  apiKey: process.env.MASTRAL_API_KEY ?? "ollama",
});
```

## Browser (CORS)

Ollama only accepts browser origins it knows. For an app on `http://localhost:3000` or any
other origin, start the server with:

```powershell
$env:OLLAMA_ORIGINS = "http://localhost:3000,https://your-app.example"
ollama serve
```

or `OLLAMA_ORIGINS=*` for a throwaway dev session. Do not ship `*` to production.

## Context size on 8 GB

Ollama's default `num_ctx` is 4096. Raise it per request (the OpenAI field is `num_ctx` via
Ollama's own API, or set it in the Modelfile):

```
ollama run hf.co/HauhauCS/Qwen3.5-9B-Uncensored-HauhauCS-Aggressive:Q4_K_M
>>> /set parameter num_ctx 16384
```

Rule of thumb on the 8 GB card: ≤ 16384 for 9B Q4_K_M, ≤ 32768 for 4B Q4_K_M.

## Smoke test from any shell

```powershell
$body = @{ model = "hf.co/mradermacher/DeepSeek-V4-Pro-Qwen3.5-4B-UNCENSORED-heretic-GGUF:Q4_K_M";
           messages = @(@{ role = "user"; content = "Reply with exactly: OK" }) } | ConvertTo-Json -Depth 5
Invoke-RestMethod -Method Post -Uri http://localhost:11434/v1/chat/completions `
  -ContentType "application/json" -Body $body
```

## OpenCode / opencode.json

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
