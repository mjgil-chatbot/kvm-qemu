#!/usr/bin/env bash
# Downloads Ubuntu Desktop ISO if not present

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ISO_DIR="$SCRIPT_DIR/isos"
ISO_URL="https://releases.ubuntu.com/24.04/ubuntu-24.04-desktop-amd64.iso"
ISO_PATH="${ISO_PATH:-$ISO_DIR/ubuntu-24.04-desktop-amd64.iso}"

mkdir -p "$ISO_DIR"

if [ -f "$ISO_PATH" ]; then
    echo "ISO already exists at $ISO_PATH"
    exit 0
fi

echo "Downloading Ubuntu Desktop ISO to $ISO_PATH..."
curl -L -# -o "$ISO_PATH.part" "$ISO_URL" && mv "$ISO_PATH.part" "$ISO_PATH"
echo "Done."