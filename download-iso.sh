#!/usr/bin/env bash
# Downloads Ubuntu Desktop ISO if not present

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ISO_DIR="$SCRIPT_DIR/isos"
ISO_URL="https://releases.ubuntu.com/24.04.4/ubuntu-24.04.4-desktop-amd64.iso"
ISO_PATH="${ISO_PATH:-$ISO_DIR/ubuntu-24.04-desktop-amd64.iso}"

mkdir -p "$ISO_DIR"

if [ -f "$ISO_PATH" ] && file "$ISO_PATH" | grep -q "ISO 9660"; then
    echo "ISO already exists at $ISO_PATH"
    exit 0
fi

echo "Downloading Ubuntu Desktop ISO to $ISO_PATH..."
rm -f "$ISO_PATH"
curl -L -# -o "$ISO_PATH" "$ISO_URL"

if file "$ISO_PATH" | grep -q "ISO 9660"; then
    echo "Done."
else
    echo "Error: Downloaded file is not a valid ISO:"
    file "$ISO_PATH"
    rm -f "$ISO_PATH"
    exit 1
fi