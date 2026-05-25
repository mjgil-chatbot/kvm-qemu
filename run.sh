#!/usr/bin/env bash
# run.sh - Run rust-chatbot in the VM using host's pre-built binaries via shared mount
# Auto-run via systemd timer

set -euo pipefail

HOST_REPO_ROOT="${HOST_REPO_ROOT:-/host}"

if [ -f "$HOST_REPO_ROOT/scripts/common.sh" ]; then
    # shellcheck disable=SC1091
    source "$HOST_REPO_ROOT/scripts/common.sh"
    RCC_BIN="$(rust_chatbot_release_dir "$HOST_REPO_ROOT")/rcc"
else
    RCC_BIN="$HOST_REPO_ROOT/target/release/rcc"
fi

# Check if binaries exist on shared mount
if [ ! -x "$RCC_BIN" ]; then
    echo "Error: rcc not found on shared mount at $RCC_BIN"
    echo "Make sure the host rust-chatbot repo is mounted at $HOST_REPO_ROOT"
    exit 1
fi

# Run rcc codex using host binaries
echo "[$(date)] Starting rust-chatbot (rcc codex)..."
exec "$RCC_BIN" codex
