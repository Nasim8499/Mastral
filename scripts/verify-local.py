#!/usr/bin/env python3
"""Verify a local Ollama server and its OpenAI-compatible API using stdlib only."""

import argparse
import json
import sys
import urllib.error
import urllib.request

DEFAULT_BASE = "http://127.0.0.1:11434"


def get_json(url, timeout):
    request = urllib.request.Request(url, headers={"Accept": "application/json"})
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return json.loads(response.read().decode("utf-8"))


def post_json(url, payload, timeout):
    body = json.dumps(payload).encode("utf-8")
    request = urllib.request.Request(
        url,
        data=body,
        headers={"Content-Type": "application/json", "Accept": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(request, timeout=timeout) as response:
        return json.loads(response.read().decode("utf-8"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base-url", default=DEFAULT_BASE,
                        help="Ollama server origin (default: %(default)s)")
    parser.add_argument("--timeout", type=int, default=20)
    parser.add_argument("--chat", action="store_true",
                        help="also send a harmless one-line local generation test")
    args = parser.parse_args()
    base = args.base_url.rstrip("/")

    try:
        tags = get_json(base + "/api/tags", args.timeout)
        models = tags.get("models", [])
        print("PASS: Ollama server reachable")
        if models:
            print("Installed models:")
            for item in models:
                print(" - " + str(item.get("name", item.get("model", "unknown"))))
        else:
            print("WARN: no installed models found; pull one before generation")

        api_models = get_json(base + "/v1/models", args.timeout)
        data = api_models.get("data", [])
        print("PASS: OpenAI-compatible /v1/models endpoint reachable")
        if not data:
            print("WARN: API returned no model IDs")
            return 2

        model_id = data[0].get("id")
        print("API model ID: " + str(model_id))
        if args.chat:
            result = post_json(
                base + "/v1/chat/completions",
                {
                    "model": model_id,
                    "messages": [{"role": "user", "content": "Reply with exactly: Mastral local test passed"}],
                    "stream": False,
                },
                max(args.timeout, 120),
            )
            answer = result.get("choices", [{}])[0].get("message", {}).get("content", "")
            if not answer:
                print("FAIL: chat endpoint returned no message")
                return 1
            print("PASS: local chat generation completed")
            print("Response: " + str(answer).strip()[:300])
        else:
            print("Tip: rerun with --chat to test actual text generation.")
        return 0

    except urllib.error.HTTPError as exc:
        print("FAIL: HTTP " + str(exc.code) + " from local server", file=sys.stderr)
        try:
            print(exc.read().decode("utf-8", errors="replace")[:500], file=sys.stderr)
        except Exception:
            pass
        return 1
    except (urllib.error.URLError, TimeoutError, OSError, ValueError) as exc:
        print("FAIL: cannot verify local Ollama service: " + str(exc), file=sys.stderr)
        print("Start Ollama, then retry: python scripts/verify-local.py", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
