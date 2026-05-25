# kvm-qemu-chatbot

Run `rust-chatbot` inside an isolated Ubuntu Desktop VM built with Packer and launched with libvirt or raw QEMU.

## What This Repository Does

- Builds a reusable Ubuntu qcow2 image with Desktop, SSH, and SPICE support.
- Defines a libvirt VM that mounts a host `rust-chatbot` checkout read-only at `/host`.
- Runs the guest-side launcher against the host-built `rcc` binary.
- Provides CI-safe validation for the shell scripts and Packer template.

Implementation details live in [ARCHITECTURE.md](ARCHITECTURE.md).

## Prerequisites

- Linux host with QEMU/KVM and libvirt
- Packer
- `qemu-img`
- `sshpass`
- A `rust-chatbot` checkout available either:
  - as a sibling repository next to this one, or
  - via `HOST_RUST_CHATBOT`

## Quick Start

```bash
./build.sh
./define-vm.sh
```

Open the VM with your preferred libvirt UI or `virsh`, then start the guest-side launcher from a checkout inside the VM:

```bash
./run.sh
```

## Configuration

The scripts intentionally avoid hardcoded workstation-specific repository paths.

- `HOST_RUST_CHATBOT`: host checkout exposed to the guest as `/host`
- `DISK_PATH`: qcow2 location used by `build.sh`, `launch.sh`, and `define-vm.sh`
- `OUTPUT_DIR`: Packer output directory
- `SSH_USER` and `SSH_PASS`: guest credentials used during build and verification
- `RUST_CHATBOT_REPO_URL`: optional repository URL for `setup-vm.sh` if you want the guest to clone `rust-chatbot`

If `HOST_RUST_CHATBOT` is unset, the scripts look for a sibling `../rust-chatbot` checkout automatically.

## Repository Layout

- `build.sh`: prepares the base cloud image, validates the Packer template, and builds the VM image
- `define-vm.sh`: registers the built image with libvirt
- `verify.sh`: boots the built image under QEMU and waits for SSH readiness
- `run.sh`: launches `rcc codex` from the `/host` mount inside the guest
- `setup-vm.sh`: optional first-boot helper for configuring a guest manually
- `script-common.sh`: shared host-path resolution for the shell entrypoints
- `.github/workflows/ci.yml`: CI validation workflow

## CI Validation

CI runs repository-safe checks only:

- bash syntax validation
- `shellcheck`
- executable-bit enforcement for `*.sh`
- README and architecture doc scans for workstation-specific absolute paths
- `packer init` and `packer validate` against a temporary qcow2 image

The workflow does not perform a full VM build or boot, because hosted CI runners do not provide the KVM environment this repository targets.

## Security Notes

- The default guest SSH password is intended for disposable local VMs. Override `SSH_PASS` for anything persistent.
- The host `rust-chatbot` checkout is mounted read-only into the guest.
- Review local changes before publishing built images or cloud-init data derived from your environment.

## License

This repository is licensed under the BSD Zero Clause License. See [LICENSE](LICENSE).
