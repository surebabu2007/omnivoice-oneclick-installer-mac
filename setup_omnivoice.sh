#!/bin/bash

# =============================================================================
# OmniVoice - First Time Setup Script for macOS (Apple Silicon)
# =============================================================================
# - Installs Python 3.10.14 via pyenv (if not already installed)
# - Creates isolated virtual environment
# - Installs PyTorch (MPS/Apple Silicon optimized)
# - Installs OmniVoice
# - Downloads model (reuses cache if already downloaded)
# - Launches local web UI (localhost only, not exposed to internet)
# =============================================================================

set -e  # Exit on any error

# ── Colors for output ─────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# ── Config ────────────────────────────────────────────────────────────────────
PYTHON_VERSION="3.10.14"
VENV_DIR="omnivoice-env"
MODEL_ID="k2-fsa/OmniVoice"
PORT=8000
HOST="127.0.0.1"  # localhost only — not exposed to internet

# ── Helpers ───────────────────────────────────────────────────────────────────
print_step() { echo -e "\n${BLUE}${BOLD}▶ $1${NC}"; }
print_ok()   { echo -e "${GREEN}✅ $1${NC}"; }
print_warn() { echo -e "${YELLOW}⚠️  $1${NC}"; }
print_err()  { echo -e "${RED}❌ $1${NC}"; }
print_info() { echo -e "   ${YELLOW}$1${NC}"; }

echo ""
echo -e "${CYAN}${BOLD}╔══════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}${BOLD}║                                                  ║${NC}"
echo -e "${CYAN}${BOLD}║    ███████╗██╗   ██╗██████╗  █████╗ ██╗          ║${NC}"
echo -e "${CYAN}${BOLD}║    ██╔════╝██║   ██║██╔══██╗██╔══██╗██║          ║${NC}"
echo -e "${CYAN}${BOLD}║    ███████╗██║   ██║██████╔╝███████║██║          ║${NC}"
echo -e "${CYAN}${BOLD}║    ╚════██║██║   ██║██╔══██╗██╔══██║██║          ║${NC}"
echo -e "${CYAN}${BOLD}║    ███████║╚██████╔╝██║  ██║██║  ██║██║          ║${NC}"
echo -e "${CYAN}${BOLD}║    ╚══════╝ ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝          ║${NC}"
echo -e "${CYAN}${BOLD}║                                                  ║${NC}"
echo -e "${CYAN}${BOLD}║       OmniVoice Setup — macOS Apple Silicon      ║${NC}"
echo -e "${CYAN}${BOLD}║       ▶  youtube.com/@suraiverse                 ║${NC}"
echo -e "${CYAN}${BOLD}║                                                  ║${NC}"
echo -e "${CYAN}${BOLD}╚══════════════════════════════════════════════════╝${NC}"
echo ""

# ── Check: Execute permission (self-fix) ──────────────────────────────────────
if [ ! -x "$0" ]; then
    print_warn "Script is not executable. Fixing permissions automatically..."
    chmod +x "$0"
    print_ok "Permissions fixed. Re-run with:  ./$(basename "$0")"
    exit 0
fi

# ── Check: Apple Silicon ──────────────────────────────────────────────────────
print_step "Checking system..."
ARCH=$(uname -m)
if [ "$ARCH" != "arm64" ]; then
    print_warn "This script is optimized for Apple Silicon (arm64). Detected: $ARCH"
    print_warn "Intel Mac may work but is not officially supported by this script."
    read -p "   Continue anyway? (y/n): " confirm
    [[ "$confirm" != "y" ]] && echo "Aborted." && exit 1
else
    print_ok "Apple Silicon detected ($ARCH)"
fi

# ── Check: Homebrew ───────────────────────────────────────────────────────────
print_step "Checking Homebrew..."
if ! command -v brew &>/dev/null; then
    print_warn "Homebrew not found. Installing..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zshrc
    eval "$(/opt/homebrew/bin/brew shellenv)"
    print_ok "Homebrew installed"
else
    print_ok "Homebrew found: $(brew --version | head -1)"
fi

# ── Check: pyenv ──────────────────────────────────────────────────────────────
print_step "Checking pyenv..."
if ! command -v pyenv &>/dev/null; then
    print_warn "pyenv not found. Installing..."
    brew install pyenv

    {
        echo 'export PYENV_ROOT="$HOME/.pyenv"'
        echo 'export PATH="$PYENV_ROOT/bin:$PATH"'
        echo 'eval "$(pyenv init -)"'
    } >> ~/.zshrc

    export PYENV_ROOT="$HOME/.pyenv"
    export PATH="$PYENV_ROOT/bin:$PATH"
    eval "$(pyenv init -)"
    print_ok "pyenv installed"
else
    export PYENV_ROOT="$HOME/.pyenv"
    export PATH="$PYENV_ROOT/bin:$PATH"
    eval "$(pyenv init -)"
    print_ok "pyenv found: $(pyenv --version)"
fi

# ── Check: Python 3.10.14 ─────────────────────────────────────────────────────
print_step "Checking Python $PYTHON_VERSION..."
if pyenv versions | grep -q "$PYTHON_VERSION"; then
    print_ok "Python $PYTHON_VERSION already installed"
else
    print_info "Installing Python $PYTHON_VERSION (this may take 2-3 minutes)..."
    pyenv install "$PYTHON_VERSION"
    print_ok "Python $PYTHON_VERSION installed"
fi

# Set local python version for this project
pyenv local "$PYTHON_VERSION"
PYTHON_BIN="$(pyenv root)/versions/$PYTHON_VERSION/bin/python3"
print_ok "Using Python: $($PYTHON_BIN --version)"

# ── Virtual Environment ───────────────────────────────────────────────────────
print_step "Setting up virtual environment..."
if [ -d "$VENV_DIR" ]; then
    print_ok "Virtual environment already exists, reusing it"
else
    $PYTHON_BIN -m venv "$VENV_DIR"
    print_ok "Virtual environment created: $VENV_DIR"
fi

# Activate venv
source "$VENV_DIR/bin/activate"
print_ok "Virtual environment activated: $(python3 --version)"

# Upgrade pip silently
pip install --upgrade pip --quiet
print_ok "pip upgraded: $(pip --version | awk '{print $2}')"

# ── PyTorch (Apple Silicon / MPS) ─────────────────────────────────────────────
print_step "Checking PyTorch..."
if python3 -c "import torch" &>/dev/null; then
    TORCH_VER=$(python3 -c "import torch; print(torch.__version__)")
    MPS=$(python3 -c "import torch; print(torch.backends.mps.is_available())")
    print_ok "PyTorch already installed: $TORCH_VER (MPS: $MPS)"
    if [ "$MPS" != "True" ]; then
        print_warn "MPS not available — performance may be slower (CPU mode)"
    fi
else
    print_info "Installing PyTorch for Apple Silicon..."
    pip install torch torchaudio --quiet
    MPS=$(python3 -c "import torch; print(torch.backends.mps.is_available())")
    print_ok "PyTorch installed (MPS available: $MPS)"
fi

# ── NumPy ─────────────────────────────────────────────────────────────────────
print_step "Checking NumPy..."
if python3 -c "import numpy" &>/dev/null; then
    print_ok "NumPy already installed: $(python3 -c 'import numpy; print(numpy.__version__)')"
else
    pip install numpy --quiet
    print_ok "NumPy installed"
fi

# ── OmniVoice ─────────────────────────────────────────────────────────────────
print_step "Checking OmniVoice..."
if python3 -c "import omnivoice" &>/dev/null; then
    print_ok "OmniVoice already installed"
else
    print_info "Installing OmniVoice (this may take 3-5 minutes)..."
    pip install omnivoice --quiet
    print_ok "OmniVoice installed"
fi

# ── Model Cache Check ─────────────────────────────────────────────────────────
print_step "Checking model cache..."
HF_CACHE_DIR="${HF_HOME:-$HOME/.cache/huggingface}/hub"
MODEL_CACHE_NAME="models--k2-fsa--OmniVoice"

if [ -d "$HF_CACHE_DIR/$MODEL_CACHE_NAME" ]; then
    SIZE=$(du -sh "$HF_CACHE_DIR/$MODEL_CACHE_NAME" 2>/dev/null | cut -f1)
    print_ok "Model already cached ($SIZE) — no download needed"
else
    print_warn "Model not cached yet"
    print_info "It will be downloaded automatically when the UI first loads"
    print_info "Estimated size: ~3-5 GB — keep this terminal open during download"
fi

# ── Port Check ────────────────────────────────────────────────────────────────
print_step "Checking port $PORT availability..."
if lsof -iTCP:$PORT -sTCP:LISTEN &>/dev/null; then
    EXISTING_PID=$(lsof -iTCP:$PORT -sTCP:LISTEN -t)
    EXISTING_CMD=$(ps -p "$EXISTING_PID" -o comm= 2>/dev/null || echo "unknown")
    print_warn "Port $PORT is in use by process: $EXISTING_CMD (PID $EXISTING_PID)"
    print_info "OmniVoice takes priority — killing existing process..."
    kill -9 "$EXISTING_PID" 2>/dev/null
    sleep 1
    if lsof -iTCP:$PORT -sTCP:LISTEN &>/dev/null; then
        print_err "Could not free port $PORT. Try running: sudo kill -9 $EXISTING_PID"
        exit 1
    fi
    print_ok "Existing process killed. Port $PORT is now free."
else
    print_ok "Port $PORT is available"
fi

# ── Summary ───────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}╔════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║           Setup Complete! 🎉            ║${NC}"
echo -e "${BOLD}╚════════════════════════════════════════╝${NC}"
echo ""
echo -e "  ${GREEN}Python:${NC}     $(python3 --version)"
echo -e "  ${GREEN}PyTorch:${NC}    $(python3 -c 'import torch; print(torch.__version__)')"
echo -e "  ${GREEN}MPS (GPU):${NC}  $(python3 -c 'import torch; print(torch.backends.mps.is_available())')"
echo -e "  ${GREEN}Model:${NC}      $MODEL_ID"
echo -e "  ${GREEN}Access:${NC}     http://localhost:$PORT  (local only)"
echo -e "  ${CYAN}Tutorial:${NC}   https://www.youtube.com/@suraiverse"
echo ""
echo -e "  ${YELLOW}Note: First launch downloads the model if not cached.${NC}"
echo -e "  ${YELLOW}Keep this terminal open while using OmniVoice.${NC}"
echo ""

# ── Launch ────────────────────────────────────────────────────────────────────
print_step "Launching OmniVoice Web UI..."
echo -e "  Open your browser at: ${BOLD}http://localhost:$PORT${NC}"
echo -e "  Press ${BOLD}Ctrl+C${NC} to stop the server"
echo ""

# HOST=127.0.0.1 ensures localhost only — not accessible from other devices on network
omnivoice-demo --ip "$HOST" --port "$PORT"
