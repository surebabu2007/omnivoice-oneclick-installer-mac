# OmniVoice — One-Click Setup for macOS Apple Silicon

A single script that installs and launches [OmniVoice](https://huggingface.co/k2-fsa/OmniVoice) locally on your Mac — no manual Python setup, no Docker, no fuss.

> Optimized for **Apple Silicon (M1 / M2 / M3 / M4)**. Intel Mac may work but is not officially supported.

---

## What the script does

1. Checks for Apple Silicon
2. Installs **Homebrew** (if missing)
3. Installs **pyenv** and **Python 3.10.14** (if missing)
4. Creates an isolated **virtual environment**
5. Installs **PyTorch** (MPS / Apple Silicon optimized)
6. Installs **OmniVoice**
7. Checks model cache — downloads model on first launch (~3–5 GB)
8. Launches the **local web UI** at `http://localhost:8001`

All steps are **idempotent** — re-running the script skips anything already installed.

---

## Quick Start

```bash
# 1. Clone the repo
git clone https://github.com/YOUR_USERNAME/YOUR_REPO.git
cd YOUR_REPO

# 2. Run the setup script
./setup_omnivoice.sh
```

That's it. The script handles everything automatically.

---

## Requirements

- macOS with Apple Silicon (M1 / M2 / M3 / M4)
- Internet connection (for first-time installs and model download)
- ~5–8 GB free disk space (model + dependencies)

---

## First Run vs Subsequent Runs

| | First Run | Subsequent Runs |
|---|---|---|
| Dependencies | Installed | Skipped (already present) |
| Model download | ~3–5 GB | Skipped (uses cache) |
| Launch time | 5–15 min | ~10 seconds |

---

## Access

The web UI runs at:

```
http://localhost:8001
```

It is **localhost only** — not exposed to your local network or the internet.

---

## Stopping the Server

Press `Ctrl+C` in the terminal where the script is running.

---

## Troubleshooting

**Permission denied when running the script?**
```bash
chmod +x setup_omnivoice.sh && ./setup_omnivoice.sh
```

**Port 8001 already in use?**
The script automatically tries port `8002`. If both are busy, free up a port and re-run.

**Slow first launch?**
The model (~3–5 GB) downloads on first use. Keep the terminal open and wait — subsequent launches are fast.

---

## License

MIT
