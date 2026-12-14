#!/usr/bin/env python3
"""Interactive/one-shot walkthrough powered by Kilo Gateway (default: kilo-auto/free)."""

from __future__ import annotations

import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_URL = "https://api.kilo.ai/api/gateway/chat/completions"
DEFAULT_MODEL = "kilo-auto/free"


def _usage() -> None:
    print(
        """Usage: ./bootstrap.sh ai [OPTIONS] [QUESTION...]

Walk through fakechroot-termux-debootstrap using Kilo Gateway (stdlib urllib, no API key needed for free models).

Options:
  -m, --model <id>   Model ID (default: kilo-auto/free; or $KILO_MODEL)
  -u, --url <url>    Gateway URL (default: https://api.kilo.ai/api/gateway/chat/completions; or $KILO_API_URL)
  -h, --help         Show this help and exit

Examples:
  ./bootstrap.sh ai                                          # interactive walkthrough
  ./bootstrap.sh ai "how do I download debian arm64 gawk?"   # one-shot answer
  ./bootstrap.sh ai -m z-ai/glm-5.3:free "compare engines"   # use another free model
"""
    )


def _load_context() -> str:
    parts: list[str] = []
    for rel in ("AGENTS.md", "README.md"):
        p = REPO_ROOT / rel
        if p.exists():
            parts.append(f"=== {rel} ===\n{p.read_text(encoding='utf-8')}")
    return "\n\n".join(parts)


def _ask(url: str, model: str, messages: list[dict[str, str]]) -> tuple[str, str]:
    headers = {
        "Content-Type": "application/json",
        "User-Agent": "fakechroot-termux-debootstrap/1.0",
    }
    api_key = os.environ.get("KILO_API_KEY", "").strip()
    if api_key:
        headers["Authorization"] = f"Bearer {api_key}"

    req = urllib.request.Request(
        url,
        data=json.dumps({"model": model, "messages": messages}).encode("utf-8"),
        headers=headers,
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=45) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    routed = str(data.get("model") or model)
    content = data["choices"][0]["message"]["content"]
    return routed, content


def main(argv: list[str]) -> int:
    model = os.environ.get("KILO_MODEL", DEFAULT_MODEL)
    url = os.environ.get("KILO_API_URL", DEFAULT_URL)
    question_parts: list[str] = []

    i = 0
    while i < len(argv):
        arg = argv[i]
        if arg in ("-h", "--help"):
            _usage()
            return 0
        if arg in ("-m", "--model"):
            if i + 1 >= len(argv):
                print(f"Missing value for {arg}", file=sys.stderr)
                return 2
            model = argv[i + 1]
            i += 2
            continue
        if arg in ("-u", "--url"):
            if i + 1 >= len(argv):
                print(f"Missing value for {arg}", file=sys.stderr)
                return 2
            url = argv[i + 1]
            i += 2
            continue
        if arg == "--":
            question_parts.extend(argv[i + 1 :])
            break
        question_parts.append(arg)
        i += 1

    context = _load_context()
    system_prompt = (
        "You are the interactive walkthrough guide for the fakechroot-termux-debootstrap repo on Termux (Android aarch64). "
        "Be concise, practical, and give exact runnable commands from the repo docs below. "
        "Nothing is hardcoded to `sid` or `debian-dynamic`: help the user choose their engine (`fakechroot` vs `proot`), "
        "Debian suite (`sid`, `trixie`, `bookworm`, `testing`, etc.), target/container name (`--name` / `target`), "
        "and arch/mirror, then produce the exact `./bootstrap.sh`, `./enter.sh`, or `./bin/lightflow start` command.\n\n"
        f"{context}"
    )
    messages: list[dict[str, str]] = [{"role": "system", "content": system_prompt}]

    if question_parts:
        messages.append({"role": "user", "content": " ".join(question_parts)})
        try:
            routed, reply = _ask(url, model, messages)
        except urllib.error.URLError as exc:
            print(f"Kilo gateway request failed: {exc}", file=sys.stderr)
            return 1
        print(f"[{model} -> {routed}]\n{reply}")
        return 0

    # Interactive walkthrough mode
    print(f"Kilo AI walkthrough ({model}). Type 'exit' or Ctrl-D to quit.\n")
    messages.append(
        {
            "role": "user",
            "content": (
                "Start a short interactive walkthrough: ask me which engine (`fakechroot` or `proot`), "
                "which Debian suite (`sid`, `trixie`, `bookworm`, etc.), and what target/container name I want to use."
            ),
        }
    )
    try:
        routed, reply = _ask(url, model, messages)
    except urllib.error.URLError as exc:
        print(f"Kilo gateway request failed: {exc}", file=sys.stderr)
        return 1
    messages.append({"role": "assistant", "content": reply})
    print(f"[{model} -> {routed}]\n{reply}\n")

    while True:
        try:
            user_in = input("you> ").strip()
        except (EOFError, KeyboardInterrupt):
            print()
            return 0
        if not user_in:
            continue
        if user_in.lower() in ("exit", "quit", "q"):
            return 0
        messages.append({"role": "user", "content": user_in})
        try:
            routed, reply = _ask(url, model, messages)
        except urllib.error.URLError as exc:
            print(f"Error: {exc}", file=sys.stderr)
            messages.pop()
            continue
        messages.append({"role": "assistant", "content": reply})
        print(f"\n[{routed}]\n{reply}\n")


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
