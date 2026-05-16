# KVM/QEMU rust-chatbot Setup

Run rust-chatbot inside an isolated Ubuntu Desktop VM, using **host's pre-built binaries** via 9p filesystem share. No git clone needed inside VM.

## Prerequisites

- QEMU/KVM installed (`qemu-kvm`, `libvirt-daemon-system`)
- User in `kvm` and `libvirt` groups: `sudo usermod -aG kvm,libvirt $USER`
- Reboot required after adding groups

## Setup

```bash
# 1. Create VM disk image
./create-disk.sh

# 2. Download Ubuntu Desktop ISO (auto-downloaded if missing)
./download-iso.sh

# 3. Launch VM and install Ubuntu Desktop
./launch.sh
# Follow Ubuntu install steps inside the VM.
# IMPORTANT: Set hostname to "rust-chatbot-vm" so mount tag matches.
# When prompted for disk partition, use whole disk (30GB+).

# 4. After install, boot from disk. Inside the VM:
sudo apt install spice-vdagent  # for clipboard/mouse
# Add to /etc/fstab for persistent mount:
# host /host 9p  trans=virtio,ro  0  0
mkdir -p /host
mount /host
# Verify: ls /host/target/release/rcc

# 5. From host: start the VM
./launch.sh
```

## Auto-run via systemd (on host)

```bash
sudo cp rust-chatbot.service /etc/systemd/system/
sudo cp rust-chatbot.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now rust-chatbot.timer
```

## Architecture

```
Host (QEMU/KVM)
├── /home/m/git/rust-chatbot/  (9p share, readonly)
│   └── target/release/rcc     ← your pre-built binary
│
└── VM (Ubuntu Desktop)
    └── /host/                  ← mounts host's rust-chatbot
        └── run.sh             ← calls /host/.../rcc codex
```

## Workflow

```bash
# On host: build your binaries normally
cd ~/git/rust-chatbot
cargo build --release

# VM automatically uses host binaries via /host mount
# No rebuild needed inside VM

# Check service status
systemctl status rust-chatbot.service

# View logs
journalctl -u rust-chatbot.service -f
```

## VM Management

```bash
# Start VM
./launch.sh

# Stop VM (from virsh or virt-manager)
virsh destroy rust-chatbot

# Attach via SPICE (port 5930)
spicy -h localhost -p 5930
```

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DISK_PATH` | `~/vms/rust-chatbot.qcow2` | VM disk image |
| `RAM` | `8G` | VM RAM |
| `CPUS` | `4` | VM CPU cores |
| `SPICE_PORT` | `5930` | SPICE display port |
| `HOST_RUST_CHATBOT` | `~/git/rust-chatbot` | Host repo path |