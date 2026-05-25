#!/usr/bin/env bash
# Boot the built image directly under QEMU and verify that SSH comes up.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/script-common.sh"

VM_NAME="rust-chatbot-verify"
OUTPUT_DIR="${OUTPUT_DIR:-$HOME/vms-packer}"
DISK_PATH="${DISK_PATH:-$OUTPUT_DIR/packer-ubuntu-server}"
SSH_USER="${SSH_USER:-ubuntu}"
SSH_PASS="${SSH_PASS:-ubuntu}"
RAM="${RAM:-4096}"
CPUS="${CPUS:-4}"
SSH_PORT="${SSH_PORT:-2229}"
TIMEOUT_SECONDS="${TIMEOUT_SECONDS:-300}"
QEMU_PID=""
usage() {
    cat <<EOF
Usage: ./verify.sh

Environment overrides:
  DISK_PATH         Built image to verify
  SSH_USER          Guest SSH username
  SSH_PASS          Guest SSH password
  SSH_PORT          Host forwarded SSH port
  TIMEOUT_SECONDS   Max wait for SSH readiness
  HOST_RUST_CHATBOT Host repo path exported to the guest as /host
EOF
}

cleanup() {
    # shellcheck disable=SC2317
    if [ -n "$QEMU_PID" ] && kill -0 "$QEMU_PID" 2>/dev/null; then
        kill "$QEMU_PID" 2>/dev/null || true
        wait "$QEMU_PID" 2>/dev/null || true
    fi
}

trap cleanup EXIT

case "${1:-}" in
    -h|--help)
        usage
        exit 0
        ;;
    "")
        ;;
    *)
        echo "Unknown argument: $1" >&2
        usage >&2
        exit 1
        ;;
esac

if ! HOST_RUST_CHATBOT="$(resolve_host_rust_chatbot "$SCRIPT_DIR")"; then
    echo "Host rust-chatbot checkout not found." >&2
    echo "Set HOST_RUST_CHATBOT to the repository you want to expose to the guest." >&2
    exit 1
fi

if [ ! -f "$DISK_PATH" ]; then
    echo "Disk image not found: $DISK_PATH" >&2
    exit 1
fi

if [ ! -d "$HOST_RUST_CHATBOT" ]; then
    echo "Host repo path not found: $HOST_RUST_CHATBOT" >&2
    exit 1
fi

QEMU_CMD=(qemu-system-x86_64)
if [ -w /dev/kvm ] && [ -c /dev/kvm ]; then
    QEMU_CMD+=(-enable-kvm -cpu host)
fi

"${QEMU_CMD[@]}" \
    -name "$VM_NAME" \
    -m "$RAM" \
    -smp "$CPUS" \
    -machine type=pc \
    -drive "file=$DISK_PATH,if=virtio,format=qcow2" \
    -netdev "user,id=net0,hostfwd=tcp::${SSH_PORT}-:22" \
    -device virtio-net-pci,netdev=net0 \
    -fsdev "local,id=hostfs,security_model=mapped-file,readonly=on,path=${HOST_RUST_CHATBOT}" \
    -device virtio-9p-pci,fsdev=hostfs,mount_tag=host \
    -nographic \
    >/tmp/${VM_NAME}.log 2>&1 &

QEMU_PID=$!
echo "Started QEMU verifier with PID $QEMU_PID"
echo "Waiting up to ${TIMEOUT_SECONDS}s for SSH on 127.0.0.1:${SSH_PORT}..."

deadline=$((SECONDS + TIMEOUT_SECONDS))
while [ "$SECONDS" -lt "$deadline" ]; do
    if sshpass -p "$SSH_PASS" ssh \
        -o ConnectTimeout=5 \
        -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile=/dev/null \
        -p "$SSH_PORT" \
        "$SSH_USER@127.0.0.1" \
        'echo ok; uname -a; systemctl is-system-running || true' \
        >/tmp/${VM_NAME}.ssh 2>&1; then
        echo "Verification succeeded."
        cat /tmp/${VM_NAME}.ssh
        exit 0
    fi
    sleep 5
done

echo "Verification failed: SSH did not become ready within ${TIMEOUT_SECONDS}s." >&2
echo "--- QEMU log ---" >&2
tail -n 80 /tmp/${VM_NAME}.log >&2 || true
exit 1
