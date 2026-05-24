#!/usr/bin/env bash
# Run inside VM after first boot to set up Ubuntu Desktop + rust-chatbot

set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
VM_USER="${VM_USER:-ubuntu}"
VM_GIT_DIR="/home/$VM_USER/git"
VM_KVM_DIR="$VM_GIT_DIR/kvm-qemu-chatbot"
HOST_RUST_CHATBOT="/host"

echo "[$(date)] Starting VM setup..."

# Wait for network
echo "Waiting for network..."
for i in {1..30}; do
    ping -c1 8.8.8.8 &>/dev/null && break
    sleep 5
done

# Install desktop + tools
echo "Installing packages..."
apt-get update -y
apt-get install -y \
    ubuntu-desktop \
    spice-vdagent \
    openssh-server \
    qemu-guest-agent \
    git \
    build-essential \
    curl \
    wget

# Set up user
echo "Configuring user $VM_USER..."
usermod -aG sudo,kvm,libvirt "$VM_USER" 2>/dev/null || true

# Mount 9p share
echo "Setting up /host mount..."
mkdir -p /host
if ! grep -q "/host" /etc/fstab 2>/dev/null; then
    echo "host /host 9p trans=virtio,ro  0  0" >> /etc/fstab
fi
mount /host || mount -t 9p trans=virtio,ro /dev /host 2>/dev/null || true

# Clone rust-chatbot if not present
if [ ! -d "$VM_GIT_DIR/rust-chatbot" ]; then
    mkdir -p "$VM_GIT_DIR"
    git clone https://github.com/mjgil/rust-chatbot.git "$VM_GIT_DIR/rust-chatbot"
fi

# Link kvm-qemu-chatbot repo if available
if [ -d "$VM_KVM_DIR" ] || [ -d "$HOST_RUST_CHATBOT/kvm-qemu-chatbot" ]; then
    ln -sf "$HOST_RUST_CHATBOT/kvm-qemu-chatbot" "$VM_KVM_DIR" 2>/dev/null || true
    ln -sf "$VM_KVM_DIR/run.sh" "$VM_GIT_DIR/rust-chatbot/run.sh" 2>/dev/null || true
fi

# Enable SSH
systemctl enable ssh

echo "[$(date)] VM setup complete."
echo "You can now run: cd $VM_GIT_DIR/rust-chatbot && ./run.sh"