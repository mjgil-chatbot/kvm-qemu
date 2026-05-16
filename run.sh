#!/usr/bin/env bash
# run.sh - Run rust-chatbot in the VM using host's pre-built binaries via shared mount
# Auto-run via systemd timer

set -euo pipefail

REPO_ROOT="${REPO_ROOT:-$HOME/git/rust-chatbot}"
RCC_BIN="$(rust_chatbot_release_dir "$REPO_ROOT")/rcc"
SPICE_PORT="${SPICE_PORT:-5930}"

source "$REPO_ROOT/scripts/common.sh"

# Check if binaries exist on shared mount
if [ ! -x "/host/git/rust-chatbot/target/release/rcc" ]; then
    echo "Error: rcc not found on shared mount at /host/git/rust-chatbot/target/release/rcc"
    echo "Make sure launch.sh was started with --shared-mount"
    exit 1
fi

# Run rcc codex using host binaries
echo "[$(date)] Starting rust-chatbot (rcc codex)..."
exec /host/git/rust-chatbot/target/release/rcc codex