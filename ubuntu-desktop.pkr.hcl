packer {
  required_version = ">= 1.7.0"
  required_plugins {
    qemu = {
      version = ">= 1.0.0"
      source  = "github.com/hashicorp/qemu"
    }
  }
}

source "qemu" "ubuntu-server" {
  iso_url      = var.disk_path
  iso_checksum = var.disk_checksum

  disk_image   = true
  format       = "qcow2"
  output_directory = var.output_dir
  disk_size    = var.disk_size
  cd_label     = "cidata"
  cd_content = {
    "meta-data" = <<-EOF
instance-id: rust-chatbot
local-hostname: rust-chatbot
EOF
    "user-data" = <<-EOF
#cloud-config
ssh_pwauth: true
chpasswd:
  expire: false
  users:
    - name: ubuntu
      password: ${var.ssh_pass}
      type: text
EOF
  }

  disk_interface = "virtio"
  disk_cache = "writeback"

  memory       = var.ram
  cpus         = var.cpus
  accelerator  = var.accelerator
  headless     = var.headless

  boot_wait    = "60s"
  boot_command = []

  communicator = "ssh"
  ssh_username = var.ssh_user
  ssh_password = var.ssh_pass
  ssh_timeout  = "60m"
  ssh_handshake_attempts = 200

  shutdown_command = "echo '${var.ssh_pass}' | sudo -S shutdown -h now"
}

build {
  name = "rust-chatbot"
  sources = ["source.qemu.ubuntu-server"]

  provisioner "shell" {
    execute_command = "echo '${var.ssh_pass}' | sudo -S env {{ .Vars }} bash '{{ .Path }}'"
    inline = [
      "set -e",
      "cloud-init status --wait || true",
      "export DEBIAN_FRONTEND=noninteractive",
      "until apt-get update -y; do sleep 5; done",
      "apt-get install -y ubuntu-desktop spice-vdagent openssh-server qemu-guest-agent git",
      "echo '${var.ssh_user}:${var.ssh_pass}' | chpasswd",
      "usermod -aG sudo ${var.ssh_user}",
      "mkdir -p /host",
      "grep -q '^host /host 9p ' /etc/fstab || echo 'host /host 9p trans=virtio,ro  0  0' >> /etc/fstab",
      "mkdir -p /home/${var.ssh_user}/git",
      "git clone https://github.com/mjgil/rust-chatbot.git /home/${var.ssh_user}/git/rust-chatbot || true",
      "systemctl enable ssh"
    ]
  }
}

variable "disk_path" {
  type    = string
  default = "/home/m/vms/rust-chatbot.qcow2"
}

variable "output_dir" {
  type    = string
  default = "/home/m/vms-packer"
}

variable "disk_checksum" {
  type    = string
  default = "none"
}

variable "disk_size" {
  type    = string
  default = "50G"
}

variable "ram" {
  type    = number
  default = 4096
}

variable "cpus" {
  type    = number
  default = 4
}

variable "ssh_user" {
  type    = string
  default = "ubuntu"
}

variable "ssh_pass" {
  type    = string
  default = "ubuntu"
  sensitive = true
}

variable "headless" {
  type    = bool
  default = true
}

variable "accelerator" {
  type    = string
  default = "kvm"
}

variable "spice_port" {
  type    = number
  default = 5930
}
