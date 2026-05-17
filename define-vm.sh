#!/usr/bin/env bash
# Define the VM in virt-manager via virsh (run once)

set -euo pipefail

VM_NAME="rust-chatbot"
DISK_PATH="${DISK_PATH:-$HOME/vms/$VM_NAME.qcow2}"
ISO_PATH="${ISO_PATH:-$HOME/git/kvm-qemu-chatbot/isos/ubuntu-24.04-desktop-amd64.iso}"
RAM="${RAM:-8G}"
CPUS="${CPUS:-4}"
SPICE_PORT="${SPICE_PORT:-5930}"
HOST_RUST_CHATBOT="${HOST_RUST_CHATBOT:-$HOME/git/rust-chatbot}"

LIBVIRT_XML=$(mktemp)
cat > "$LIBVIRT_XML" << EOF
<domain type='kvm'>
  <name>$VM_NAME</name>
  <memory unit='G'>$(( ${RAM%%G} ))</memory>
  <vcpu>$CPUS</vcpu>
  <os>
    <type arch='x86_64'>hvm</type>
    <boot dev='cdrom'/>
    <boot dev='hd'/>
  </os>
  <devices>
    <disk type='file' device='disk'>
      <source file='$DISK_PATH'/>
      <target dev='vda' bus='virtio'/>
    </disk>
    <disk type='file' device='cdrom'>
      <source file='$ISO_PATH'/>
      <target dev='hda'/>
      <readonly/>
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
    <interface type='user'>
      <model type='virtio'/>
    </interface>
  </devices>
</domain>
EOF

virsh define "$LIBVIRT_XML"
rm "$LIBVIRT_XML"
echo "VM '$VM_NAME' defined in virt-manager. Open virt-manager to use it."