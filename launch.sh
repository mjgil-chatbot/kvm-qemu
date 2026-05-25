#!/usr/bin/env bash
# Launches the rust-chatbot VM with Ubuntu Desktop

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/script-common.sh"

VM_NAME="rust-chatbot"
DISK_PATH="${DISK_PATH:-$HOME/vms/$VM_NAME.qcow2}"
ISO_PATH="${ISO_PATH:-$SCRIPT_DIR/isos/ubuntu-24.04-desktop-amd64.iso}"
RAM="${RAM:-8G}"
CPUS="${CPUS:-4}"
SPICE_PORT="${SPICE_PORT:-5930}"

if ! HOST_RUST_CHATBOT="$(resolve_host_rust_chatbot "$SCRIPT_DIR")"; then
    echo "Host rust-chatbot checkout not found." >&2
    echo "Set HOST_RUST_CHATBOT to the repository you want to expose to the guest." >&2
    exit 1
fi

if [ ! -f "$DISK_PATH" ]; then
    echo "Disk not found at $DISK_PATH. Run ./create-disk.sh first."
    exit 1
fi

if [ ! -f "$ISO_PATH" ]; then
    echo "ISO not found at $ISO_PATH. Run ./download-iso.sh first."
    exit 1
fi

# Build QEMU command with KVM acceleration if available
QEMU_CMD=(qemu-system-x86_64)
if [ -w /dev/kvm ] && [ -c /dev/kvm ]; then
    QEMU_CMD+=(-enable-kvm -cpu host)
else
    echo "Warning: KVM not available, running in software emulation (slow)"
fi

"${QEMU_CMD[@]}" \
    -name "$VM_NAME" \
    -m "$RAM" \
    -smp "$CPUS" \
    -hda "$DISK_PATH" \
    -cdrom "$ISO_PATH" \
    -boot d \
    -spice port="$SPICE_PORT",addr=localhost,disable-ticketing=on \
    -device virtio-serial \
    -chardev spicevmc,id=vdagent,name=vdagent \
    -device virtserialport,chardev=vdagent,name=com.redhat.spice.0 \
    -device ich9-intel-hda \
    -device hda-duplex \
    -netdev user,id=net0 \
    -device virtio-net-pci,netdev=net0 \
    -usb \
    -device usb-tablet \
    -fsdev local,id=host,security_model=mapped-file,readonly=on,path="$HOST_RUST_CHATBOT" \
    -device virtio-9p-pci,fsdev=host,mount_tag=host \
    -monitor telnet:127.0.0.1:44440,server,nowait
