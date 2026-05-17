#!/usr/bin/env bash
# Download Ubuntu Server cloud image, convert to qcow2, resize

set -euo pipefail

VM_NAME="rust-chatbot"
DISK_PATH="${DISK_PATH:-$HOME/vms/$VM_NAME.qcow2}"
CLOUD_IMG="${HOME}/.cache/ubuntu-24.04-server-cloudimg-amd64.img"
CLOUD_IMG_URL="https://cloud-images.ubuntu.com/releases/24.04/release-20240605.1/ubuntu-24.04-server-cloudimg-amd64.img"

mkdir -p "$(dirname "$DISK_PATH")"

if [ -f "$DISK_PATH" ]; then
    echo "Disk already exists at $DISK_PATH"
    read -p "Delete and recreate? [y/N] " -r
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Aborted."
        exit 0
    fi
    rm -f "$DISK_PATH"
fi

# Download cloud image if missing
if [ ! -f "$CLOUD_IMG" ]; then
    echo "Downloading Ubuntu Server cloud image (~556MB)..."
    mkdir -p "$(dirname "$CLOUD_IMG")"
    curl -L -# -o "${CLOUD_IMG}.tmp" "$CLOUD_IMG_URL"
    mv "${CLOUD_IMG}.tmp" "$CLOUD_IMG"
else
    echo "Cloud image already cached at $CLOUD_IMG"
fi

echo "Converting to qcow2 and resizing to 50G..."
qemu-img convert -O qcow2 "$CLOUD_IMG" "$DISK_PATH"
qemu-img resize "$DISK_PATH" 50G

echo "Done: $DISK_PATH"
echo ""
echo "Next: cd ~/git/kvm-qemu-chatbot && ./define-vm.sh && virt-manager"
echo ""
echo "Inside VM after boot (auto-installs ubuntu-desktop on first run):"
echo '  curl -sL https://raw.githubusercontent.com/mjgil/kvm-qemu-chatbot/main/setup-vm.sh | bash'</