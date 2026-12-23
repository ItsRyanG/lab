# Rocky Linux template for Proxmox, cloned from the base VM that OpenTofu
# imports from the pinned GenericCloud image. Packer boots a throwaway clone
# over SSH (key injected through cloud-init), provisions it, and converts it to
# a template. No ISO, kickstart or HTTP server is involved, which matters
# because the runner pod's HTTP server would not be reachable from Proxmox VMs.
source "proxmox-clone" "rocky" {
  proxmox_url              = var.proxmox_url
  username                 = var.proxmox_username
  token                    = var.proxmox_token
  insecure_skip_tls_verify = var.proxmox_insecure
  node                     = var.node

  clone_vm             = var.base_vm_name
  vm_id                = var.template_vm_id
  vm_name              = "packer-rocky-10"
  template_name        = var.template_name
  template_description = "Rocky Linux ${var.rocky_version}, built by Packer on ${formatdate("YYYY-MM-DD", timestamp())}"
  tags                 = "packer;rocky"
  task_timeout         = "5m"

  # Rocky Linux 10 requires an x86-64-v3 CPU.
  cpu_type                = "x86-64-v3"
  cores                   = 2
  memory                  = 2048
  os                      = "l26"
  scsi_controller         = "virtio-scsi-single"
  qemu_agent              = false # not installed in the base image; the build uses SSH
  cloud_init              = true  # leave an empty drive on the template for OpenTofu
  cloud_init_disk_type    = "ide"
  cloud_init_storage_pool = var.storage

  network_adapters {
    bridge = var.bridge
    model  = "virtio"
  }

  # The base VM carries a cloud-init drive; Packer fills it with a fresh SSH key
  # and the build address, then strips it again before templating.
  ipconfig {
    ip      = "${var.build_ip}/${var.build_prefix}"
    gateway = var.gateway
  }
  nameserver = var.nameserver

  ssh_host     = var.build_ip
  ssh_username = "rocky"
  ssh_timeout  = "10m"
}

build {
  sources = ["source.proxmox-clone.rocky"]

  provisioner "shell" {
    execute_command = "sudo -E bash '{{ .Path }}'"
    environment_vars = [
      "NODE_EXPORTER_VERSION=${var.node_exporter_version}",
      "NODE_EXPORTER_SHA256=${var.node_exporter_sha256}",
      "NODE_EXPORTER_ALLOWED_CIDR=${var.node_exporter_allowed_cidr}",
      "CROWDSEC_VERSION=${var.crowdsec_version}",
      "CROWDSEC_BOUNCER_VERSION=${var.crowdsec_bouncer_version}",
      "CROWDSEC_LAPI_URL=${var.crowdsec_lapi_url}",
    ]
    scripts = [
      "${path.root}/scripts/01-packages.sh",
      "${path.root}/scripts/02-node-exporter.sh",
      "${path.root}/scripts/03-harden.sh",
      "${path.root}/scripts/04-crowdsec.sh",
      "${path.root}/scripts/99-cleanup.sh",
    ]
  }
}
