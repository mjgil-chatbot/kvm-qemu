#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

mapfile -t shell_files < <(find . -maxdepth 2 -type f -name '*.sh' | sort)

if [ "${#shell_files[@]}" -eq 0 ]; then
    echo "No shell files found."
    exit 1
fi

echo "Checking shell syntax..."
for file in "${shell_files[@]}"; do
    bash -n "$file"
done

echo "Checking shell script permissions..."
for file in "${shell_files[@]}"; do
    if [ ! -x "$file" ]; then
        echo "Expected executable bit on $file" >&2
        exit 1
    fi
done

echo "Running shellcheck..."
shellcheck "${shell_files[@]}"

echo "Scanning release docs for workstation-specific absolute paths..."
if rg -n '/home/|~/' README.md ARCHITECTURE.md; then
    echo "Found workstation-specific path content in release docs." >&2
    exit 1
fi

echo "Validating Packer template..."
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

disk_path="$tmpdir/test-base.qcow2"
output_dir="$tmpdir/packer-output"
qemu-img create -f qcow2 "$disk_path" 1G >/dev/null

packer init ubuntu-desktop.pkr.hcl >/dev/null
packer validate \
    -var "disk_path=$disk_path" \
    -var "disk_checksum=none" \
    -var "output_dir=$output_dir" \
    -var "ssh_user=ubuntu" \
    -var "ssh_pass=ubuntu" \
    -var "accelerator=tcg" \
    -var "headless=true" \
    ubuntu-desktop.pkr.hcl >/dev/null

echo "CI checks passed."
