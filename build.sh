#!/usr/bin/env bash
# Build script using Packer with cloud-init autoinstall
# Uses Ubuntu Server cloud image + provisions desktop on top

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VM_NAME="rust-chatbot"
DISK_PATH="${DISK_PATH:-$HOME/vms/$VM_NAME.qcow2}"
OUTPUT_DIR="${OUTPUT_DIR:-$HOME/vms-packer}"
OUTPUT_DISK="${OUTPUT_DISK:-$OUTPUT_DIR/packer-ubuntu-server}"
CLOUD_IMG="${HOME}/.cache/ubuntu-24.04-server-cloudimg-amd64.img"
PACKER_FILE="${PACKER_FILE:-$SCRIPT_DIR/ubuntu-desktop.pkr.hcl}"
SSH_USER="${SSH_USER:-ubuntu}"
SSH_PASS="${SSH_PASS:-ubuntu}"
RAM="${RAM:-4096}"
HEADLESS="${HEADLESS:-true}"

if [ -w /dev/kvm ] && [ -c /dev/kvm ]; then
    ACCELERATOR="${ACCELERATOR:-kvm}"
else
    ACCELERATOR="${ACCELERATOR:-tcg}"
fi

mkdir -p "$(dirname "$DISK_PATH")"

if [ ! -f "$CLOUD_IMG" ]; then
    echo "Downloading Ubuntu Server cloud image..."
    curl -L -# -o "${CLOUD_IMG}.tmp" \
        "https://cloud-images.ubuntu.com/releases/24.04/release-20240605.1/ubuntu-24.04-server-cloudimg-amd64.img"
    mv "${CLOUD_IMG}.tmp" "$CLOUD_IMG"
fi

echo "Converting cloud image to qcow2..."
if [ ! -f "$DISK_PATH" ]; then
    qemu-img convert -O qcow2 "$CLOUD_IMG" "$DISK_PATH"
    qemu-img resize "$DISK_PATH" 50G
fi

echo "Validating Packer config..."
packer init "$PACKER_FILE"
packer validate \
    -var "ssh_user=$SSH_USER" \
    -var "ssh_pass=$SSH_PASS" \
    -var "disk_path=$DISK_PATH" \
    -var "output_dir=$OUTPUT_DIR" \
    -var "accelerator=$ACCELERATOR" \
    -var "ram=$RAM" \
    -var "headless=$HEADLESS" \
    "$PACKER_FILE"

echo "Building with Packer (this will take a while)..."
if [ -d "$OUTPUT_DIR" ]; then
    echo "Removing existing Packer output directory: $OUTPUT_DIR"
    rm -rf "$OUTPUT_DIR"
fi

packer build \
    -var "ssh_user=$SSH_USER" \
    -var "ssh_pass=$SSH_PASS" \
    -var "disk_path=$DISK_PATH" \
    -var "output_dir=$OUTPUT_DIR" \
    -var "accelerator=$ACCELERATOR" \
    -var "ram=$RAM" \
    -var "headless=$HEADLESS" \
    "$PACKER_FILE"

if [ -f "$OUTPUT_DISK" ]; then
    echo "Done: $OUTPUT_DISK"
else
    echo "Build finished but expected output disk is missing: $OUTPUT_DISK" >&2
    exit 1
fi

echo "Next: cd ~/git/kvm-qemu-chatbot && ./define-vm.sh"
