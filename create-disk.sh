#!/usr/bin/env bash
# Creates the VM disk image for rust-chatbot

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VM_NAME="rust-chatbot"
DISK_SIZE="${DISK_SIZE:-50G}"
DISK_PATH="${DISK_PATH:-$HOME/vms/$VM_NAME.qcow2}"

mkdir -p "$(dirname "$DISK_PATH")"

if [ -f "$DISK_PATH" ]; then
    echo "Disk already exists at $DISK_PATH"
    exit 0
fi

echo "Creating disk image at $DISK_PATH ($DISK_SIZE)..."
qemu-img create -f qcow2 "$DISK_PATH" "$DISK_SIZE"

echo "Done. Next: ./launch.sh --download-iso"