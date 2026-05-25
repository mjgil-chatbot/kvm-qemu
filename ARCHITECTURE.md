# Architecture

## Overview

This repository manages a VM wrapper around `rust-chatbot`. The host is responsible for building `rust-chatbot`; the guest is responsible for running it in an isolated Ubuntu Desktop environment.

## Components

- `build.sh`
  - Downloads or reuses the Ubuntu cloud image.
  - Converts the image to qcow2.
  - Runs `packer init`, `packer validate`, and `packer build`.
- `ubuntu-desktop.pkr.hcl`
  - Boots the cloud image with the QEMU Packer plugin.
  - Installs Ubuntu Desktop, SPICE agent, SSH, and guest support packages.
  - Configures a persistent `/host` 9p mount inside the image.
- `define-vm.sh`
  - Creates a libvirt domain definition around the built image.
  - Exposes a host `rust-chatbot` checkout to the guest as `/host`.
- `launch.sh`
  - Starts the VM directly with QEMU for manual ISO-based flows.
- `verify.sh`
  - Boots the built image directly under QEMU.
  - Waits for forwarded SSH to confirm the image is usable after a build.
- `run.sh`
  - Resolves the host-provided `rcc` binary from `/host`.
  - Executes `rcc codex` inside the guest.
- `setup-vm.sh`
  - Optional in-guest bootstrap helper for manual setups.
  - Can clone `rust-chatbot` only when `RUST_CHATBOT_REPO_URL` is provided explicitly.
- `script-common.sh`
  - Shared host-path discovery used by `define-vm.sh`, `launch.sh`, and `verify.sh`.
  - Prefers `HOST_RUST_CHATBOT` and falls back to a sibling `../rust-chatbot` checkout.

## Runtime Data Flow

1. `build.sh` creates a reusable qcow2 base image.
2. `define-vm.sh` or `launch.sh` starts a VM from that image.
3. The VM mounts the host `rust-chatbot` checkout at `/host`.
4. `run.sh` executes the host-built `rcc` binary from the shared mount.

## Release-Oriented Constraints

- Host repository paths are resolved dynamically rather than hardcoded to a specific workstation layout.
- Guest cloning of `rust-chatbot` is opt-in to avoid embedding maintainer-specific repository URLs.
- CI validates shell and Packer configuration without requiring nested virtualization.

## CI Coverage

The release validation flow lives in `ci/check.sh` and is intended to stay lightweight:

- shell syntax checks for every `*.sh`
- `shellcheck` across the repository shell scripts
- executable-bit enforcement for shell entrypoints
- documentation scan for workstation-specific absolute paths
- `packer validate` against a temporary qcow2 image
