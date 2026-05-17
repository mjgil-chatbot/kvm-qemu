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

# 3. Define VM in virt-manager
./define-vm.sh
# Then open virt-manager to install Ubuntu

# 4. Launch virt-manager and install Ubuntu Desktop
virt-manager
# Double-click "rust-chatbot" → click "Begin Installation"
# Follow Ubuntu install steps.
# When prompted for disk partition, use whole disk (30GB+).

# 5. After install, boot from disk. Inside the VM:
sudo apt install spice-vdagent  # for clipboard/mouse
# Add to /etc/fstab for persistent mount:
# host /host 9p  trans=virtio,ro  0  0
mkdir -p /host
mount /host
# Verify: ls /host/target/release/rcc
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

**virt-manager (recommended GUI)**

```bash
virt-manager
```

1. Open `virt-manager`
2. File → Connect to a remote host:
   - Method: `SSH`
   - Hostname: `localhost` (or `qemu:///system` for local root)
   - Username: `m`
3. Your VM `rust-chatbot` will appear — double-click to open the SPICE console
4. To start: right-click → Run
5. To stop: right-click → Shut Down → Force Off

**virsh (CLI)**

```bash
virsh list --all
virsh start rust-chatbot
virsh destroy rust-chatbot   # force stop
virsh shutdown rust-chatbot   # graceful stop
virsh console rust-chatbot   # text console
```

**SPICE client**

```bash
spicy -h localhost -p 5930
# or
remote-viewer spice://localhost:5930
```

**QEMU monitor**

```bash
telnet localhost 44440
# then: quit to exit, info status for VM state
```

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DISK_PATH` | `~/vms/rust-chatbot.qcow2` | VM disk image |
| `RAM` | `8G` | VM RAM |
| `CPUS` | `4` | VM CPU cores |
| `SPICE_PORT` | `5930` | SPICE display port |
| `HOST_RUST_CHATBOT` | `~/git/rust-chatbot` | Host repo path |