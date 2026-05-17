#!/usr/bin/env bash
# Build script using Packer with cloud-init autoinstall
# Uses Ubuntu Server cloud image + provisions desktop on top

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VM_NAME="rust-chatbot"
DISK_PATH="${DISK_PATH:-$HOME/vms/$VM_NAME.qcow2}"
OUTPUT_DIR="${OUTPUT_DIR:-$HOME/vms-packer}"
OUTPUT_DISK="${OUTPUT_DISK:-$OUTPUT_DIR/packer-ubuntu-server}"
BUILD_SENTINEL="${BUILD_SENTINEL:-$OUTPUT_DIR/.build-complete}"
CLOUD_IMG="${HOME}/.cache/ubuntu-24.04-server-cloudimg-amd64.img"
CLOUD_IMG_URL="https://cloud-images.ubuntu.com/releases/24.04/release-20240605.1/ubuntu-24.04-server-cloudimg-amd64.img"
CLOUD_IMG_SHA256="${CLOUD_IMG_SHA256:-473db8a545d75017ee86708b38228b89b784289de2dc2dd6bdd2be39df7a792d}"
PACKER_FILE="${PACKER_FILE:-$SCRIPT_DIR/ubuntu-desktop.pkr.hcl}"
SSH_USER="${SSH_USER:-ubuntu}"
SSH_PASS="${SSH_PASS:-ubuntu}"
RAM="${RAM:-4096}"
HEADLESS="${HEADLESS:-true}"
REBUILD=0

usage() {
    cat <<EOF
Usage: ./build.sh [--rebuild]

Options:
  --rebuild   Recreate the base qcow2 from the cached Ubuntu cloud image.
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --rebuild)
            REBUILD=1
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
    shift
done

if [ -w /dev/kvm ] && [ -c /dev/kvm ]; then
    ACCELERATOR="${ACCELERATOR:-kvm}"
else
    ACCELERATOR="${ACCELERATOR:-tcg}"
fi

mkdir -p "$(dirname "$DISK_PATH")"
mkdir -p "$(dirname "$CLOUD_IMG")"

if [ ! -f "$CLOUD_IMG" ]; then
    echo "Downloading Ubuntu Server cloud image..."
    curl -L -# -o "${CLOUD_IMG}.tmp" \
        "$CLOUD_IMG_URL"
    mv "${CLOUD_IMG}.tmp" "$CLOUD_IMG"
fi

echo "$CLOUD_IMG_SHA256  $CLOUD_IMG" | sha256sum -c -

if [ "$REBUILD" -eq 1 ] && [ -f "$DISK_PATH" ]; then
    echo "Rebuilding base disk: removing $DISK_PATH"
    rm -f "$DISK_PATH"
fi

echo "Preparing qcow2 base disk..."
if [ ! -f "$DISK_PATH" ]; then
    qemu-img convert -O qcow2 "$CLOUD_IMG" "$DISK_PATH"
    qemu-img resize "$DISK_PATH" 50G
fi

DISK_SHA256="$(sha256sum "$DISK_PATH" | awk '{print $1}')"
DISK_CHECKSUM="sha256:${DISK_SHA256}"

if [ -d "$OUTPUT_DIR" ]; then
    echo "Removing existing Packer output directory: $OUTPUT_DIR"
    rm -rf "$OUTPUT_DIR"
fi

echo "Validating Packer config..."
packer init "$PACKER_FILE"
packer validate \
    -var "ssh_user=$SSH_USER" \
    -var "ssh_pass=$SSH_PASS" \
    -var "disk_path=$DISK_PATH" \
    -var "disk_checksum=$DISK_CHECKSUM" \
    -var "output_dir=$OUTPUT_DIR" \
    -var "accelerator=$ACCELERATOR" \
    -var "ram=$RAM" \
    -var "headless=$HEADLESS" \
    "$PACKER_FILE"

echo "Building with Packer (this will take a while)..."
packer build \
    -var "ssh_user=$SSH_USER" \
    -var "ssh_pass=$SSH_PASS" \
    -var "disk_path=$DISK_PATH" \
    -var "disk_checksum=$DISK_CHECKSUM" \
    -var "output_dir=$OUTPUT_DIR" \
    -var "accelerator=$ACCELERATOR" \
    -var "ram=$RAM" \
    -var "headless=$HEADLESS" \
    "$PACKER_FILE"

if [ -f "$OUTPUT_DISK" ]; then
    touch "$BUILD_SENTINEL"
    echo "Done: $OUTPUT_DISK"
else
    echo "Build finished but expected output disk is missing: $OUTPUT_DISK" >&2
    exit 1
fi

echo "Next: cd ~/git/kvm-qemu-chatbot && ./define-vm.sh"
