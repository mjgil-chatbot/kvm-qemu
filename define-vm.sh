#!/usr/bin/env bash
# Define the VM in virt-manager via virsh (for Ubuntu cloud image)
# Works with both Ubuntu Server (manual desktop install) and pre-built desktop images

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/script-common.sh"

VM_NAME="rust-chatbot"
OUTPUT_DIR="${OUTPUT_DIR:-$HOME/vms-packer}"
PACKER_DISK="${OUTPUT_DIR}/packer-ubuntu-server"
BUILD_SENTINEL="${OUTPUT_DIR}/.build-complete"
DISK_PATH="${DISK_PATH:-$PACKER_DISK}"
RAM="${RAM:-8G}"
CPUS="${CPUS:-4}"
SPICE_PORT="${SPICE_PORT:-5930}"

if ! HOST_RUST_CHATBOT="$(resolve_host_rust_chatbot "$SCRIPT_DIR")"; then
    echo "Host rust-chatbot checkout not found." >&2
    echo "Set HOST_RUST_CHATBOT to the repository you want to expose to the guest." >&2
    exit 1
fi

if [ ! -f "$DISK_PATH" ]; then
    echo "Disk image not found: $DISK_PATH" >&2
    echo "Run ./build.sh first, or set DISK_PATH explicitly." >&2
    exit 1
fi

if [ "$DISK_PATH" = "$PACKER_DISK" ] && [ ! -f "$BUILD_SENTINEL" ]; then
    echo "Packer output exists but is not marked complete: $DISK_PATH" >&2
    echo "Re-run ./build.sh to completion before defining the VM." >&2
    exit 1
fi

LIBVIRT_XML=$(mktemp)
cat > "$LIBVIRT_XML" << EOF
<domain type='kvm'>
  <name>$VM_NAME</name>
  <memory unit='MiB'>$(( ${RAM%%G} * 1024 ))</memory>
  <vcpu>$CPUS</vcpu>
  <os>
    <type arch='x86_64'>hvm</type>
    <boot dev='hd'/>
  </os>
  <features>
    <acpi/>
    <apic/>
  </features>
  <cpu mode='host-passthrough'/>
  <devices>
    <disk type='file' device='disk'>
      <driver name='qemu' type='qcow2'/>
      <source file='$DISK_PATH'/>
      <target dev='vda' bus='virtio'/>
    </disk>
    <filesystem type='mount' accessmode='passthrough'>
      <source dir='$HOST_RUST_CHATBOT'/>
      <target dir='host'/>
    </filesystem>
    <graphics type='spice' port='$SPICE_PORT' autoport='no'>
      <listen type='address' address='localhost'/>
    </graphics>
    <channel type='spicevmc'>
      <target type='virtio' name='com.redhat.spice.0'/>
    </channel>
    <sound model='ich9'>
      <codec type='duplex'/>
    </sound>
    <input type='tablet' bus='usb'/>
    <serial type='pty'>
      <target port='0'/>
    </serial>
    <console type='pty'>
      <target type='serial' port='0'/>
    </console>
    <video>
      <model type='virtio' heads='1' primary='yes'/>
    </video>
    <interface type='user'>
      <model type='virtio'/>
    </interface>
  </devices>
</domain>
EOF

if virsh dominfo "$VM_NAME" >/dev/null 2>&1; then
    virsh undefine "$VM_NAME"
fi

virsh define "$LIBVIRT_XML"
rm -f "$LIBVIRT_XML"
echo "VM '$VM_NAME' defined in $(virsh uri)."
echo "If virt-manager still does not show it, open the 'QEMU/KVM - system' connection."
