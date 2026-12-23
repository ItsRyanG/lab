resource "proxmox_virtual_environment_vm" "this" {
  name      = var.name
  vm_id     = var.vm_id
  node_name = var.node_name
  tags      = sort(distinct(concat(["opentofu"], var.tags)))

  started         = var.started
  on_boot         = var.start_on_boot
  stop_on_destroy = true # no guest agent, so ask Proxmox to power off rather than wait

  cpu {
    cores = var.cores
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = var.memory_mb
  }

  agent {
    enabled = var.agent_enabled
  }

  scsi_hardware = "virtio-scsi-single"

  disk {
    datastore_id = var.datastore
    import_from  = var.image_id
    interface    = "scsi0"
    size         = var.disk_size_gb
    iothread     = true
    discard      = "on"
  }

  network_device {
    bridge = var.bridge
  }

  operating_system {
    type = "l26"
  }

  # Debian cloud images log to the serial console.
  serial_device {}

  initialization {
    datastore_id = var.datastore

    dns {
      servers = var.dns_servers
    }

    ip_config {
      ipv4 {
        address = var.ip_address
        gateway = var.ip_address == "dhcp" ? null : var.gateway
      }
    }

    user_account {
      username = var.username
      keys     = var.ssh_public_keys
    }
  }

  lifecycle {
    # The disk is cloned from the image once. A newer pinned image must not
    # destroy and rebuild a VM that is already running.
    ignore_changes = [disk[0].import_from]
  }
}
