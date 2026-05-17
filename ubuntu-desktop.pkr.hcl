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
  iso_checksum = "none"

  disk_image   = true
  format       = "qcow2"
  output_directory = var.output_dir
  disk_size    = var.disk_size

  memory       = var.ram
  cpus         = var.cpus
  accelerator  = "kvm"
  headless     = var.headless

  boot_wait    = "60s"
  boot_command = []

  communicator = "ssh"
  ssh_username = var.ssh_user
  ssh_password = var.ssh_pass
  ssh_timeout  = "60m"
  ssh_handshake_attempts = 100

  shutdown_command = "echo '${var.ssh_pass}' | sudo -S shutdown -h now"

  qemuargs = [
    ["-netdev", "user,id=net0,hostfwd=tcp::2222-:22"],
    ["-device", "virtio-net-pci,netdev=net0"],
    ["-display", "spice"],
    ["-spice", "port=${var.spice_port},disable-ticketing=on"]
  ]
}

build {
  name = "rust-chatbot"
  sources = ["source.qemu.ubuntu-server"]

  provisioner "shell" {
    execute_command = "echo '${var.ssh_pass}' | sudo -S bash -c '{{ .Vars }}'"
    inline = [
      "set -e",
      "while ! ping -c1 8.8.8.8 &>/dev/null 2>&1; do sleep 5; done",
      "export DEBIAN_FRONTEND=noninteractive",
      "apt-get update -y",
      "apt-get install -y ubuntu-desktop spice-vdagent openssh-server qemu-guest-agent git",
      "echo '${var.ssh_user}:${var.ssh_pass}' | chpasswd",
      "usermod -aG sudo,kvm,libvirt ${var.ssh_user}",
      "mkdir -p /host",
      "echo 'host /host 9p trans=virtio,ro  0  0' >> /etc/fstab",
      "mkdir -p /home/${var.ssh_user}/git",
      "git clone https://github.com/mjgil/rust-chatbot.git /home/${var.ssh_user}/git/rust-chatbot || true",
      "ln -sf /home/${var.ssh_user}/git/kvm-qemu-chatbot/run.sh /home/${var.ssh_user}/git/rust-chatbot/run.sh 2>/dev/null || true",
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
  default = "/home/m/vms"
}

variable "disk_size" {
  type    = string
  default = "50G"
}

variable "ram" {
  type    = number
  default = 8192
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
  default = false
}

variable "spice_port" {
  type    = number
  default = 5930
}