# KVM/QEMU rust-chatbot Setup

Run rust-chatbot inside an isolated Ubuntu Desktop VM using **Packer** for fully-automated image builds, with **virt-manager** for VM management.

## Prerequisites

- QEMU/KVM + libvirt installed (`qemu-kvm`, `libvirt-daemon-system`, `virt-manager`)
- Packer (`brew install packer` or [hashicorp.com](https://developer.hashicorp.com/packer/install))
- User in `kvm` and `libvirt` groups: `sudo usermod -aG kvm,libvirt $USER`
- Reboot required after adding groups

## Setup

```bash
# 1. Download Ubuntu Server cloud image (~557MB), convert to qcow2, resize to 50G
cd ~/git/kvm-qemu-chatbot
./create-disk.sh

# 2. Build VM image with Packer (installs Ubuntu Desktop + configures everything)
packer init ubuntu-desktop.pkr.hcl
packer build -var "ssh_user=m" -var "ssh_pass=ubuntu" ubuntu-desktop.pkr.hcl

# 3. Define VM in virt-manager
./define-vm.sh

# 4. Open virt-manager → double-click "rust-chatbot" → Start
virt-manager
```

## Packer + QEMU (Best Practices)

**HCL2 format** — `.pkr.hcl` files, not JSON.

```hcl
source "qemu" "vm" {
  iso_url      = "/path/to/disk.qcow2"  # disk image, not ISO
  iso_checksum = "none"                  # required but can be "none" for local files
  disk_image   = true                    # tells Packer iso_url is a disk, not ISO
  format       = "qcow2"
  communicator = "ssh"                   # required for provisioners
  ssh_username = "ubuntu"
  ssh_password = "ubuntu"
  ssh_timeout  = "60m"
  boot_wait    = "60s"                   # wait for cloud-init to bring up SSH
  boot_command = []                      # empty for cloud images that auto-boot
}
```

**Key points:**
- `iso_checksum` is always required — use `"none"` for local files
- `disk_image = true` when `iso_url` points to a qcow2/raw image (not an ISO)
- `boot_wait = "60s"` for cloud images (they boot themselves, no boot_command needed)
- SSH communicator is required for provisioners to run
- `output_directory` must not exist before running `packer build`

## Architecture

```
Host (QEMU/KVM)
├── /home/m/git/rust-chatbot/  (9p share, readonly)
│   └── target/release/rcc     ← pre-built binary
│
└── VM (Ubuntu Desktop, built by Packer)
    └── /host/                 ← mounts host's rust-chatbot
        └── run.sh             ← calls /host/.../rcc codex
```

## Workflow

```bash
# On host: build your binaries normally
cd ~/git/rust-chatbot
cargo build --release

# VM uses host binaries via /host mount — no rebuild needed inside VM

# Check VM status
virsh list --all
virsh start rust-chatbot
virsh shutdown rust-chatbot   # graceful
virsh destroy rust-chatbot    # force stop
```

## File Overview

| File | Purpose |
|------|---------|
| `create-disk.sh` | Download Ubuntu cloud img, convert to qcow2, resize |
| `ubuntu-desktop.pkr.hcl` | Packer HCL2 build config |
| `define-vm.sh` | Register VM with virt-manager via virsh |
| `setup-vm.sh` | Post-install script (run inside VM) |
| `run.sh` | Launch rust-chatbot inside VM |
| `rust-chatbot.service` | systemd unit (host) |
| `rust-chatbot.timer` | systemd timer (5-min auto-run) |

## Troubleshooting

**Packer fails with "output directory already exists"**
```bash
rm -rf /home/m/vms
```

**Packer can't SSH into VM**
- Check `boot_wait` — cloud images take 30-60s to bring up SSH
- Verify `ssh_timeout` is long enough (60m)
- Try `ssh -p 2222 ubuntu@localhost` from host

**VM won't boot**
- Ensure KVM acceleration: `ls /dev/kvm` — if missing, check VT-x/AMD-V in BIOS
- Try: `qemu-system-x86_64 -enable-kvm -m 8G -hda ~/vms/rust-chatbot.qcow2`

**No SPICE display**
- Connect with: `remote-viewer spice://localhost:5930`
- Or: `virt-manager` → open VM → View → Console → SPICE