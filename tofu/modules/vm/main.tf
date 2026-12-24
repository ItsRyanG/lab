resource "proxmox_virtual_environment_vm" "this" {
  name      = var.name
  vm_id     = var.vm_id
  node_name = var.node_name
  tags      = sort(distinct(concat(["opentofu"], var.tags)))

  started         = var.started
  on_boot         = var.start_on_boot
  stop_on_destroy = true # destroying anyway: power off rather than wait for a clean shutdown

  clone {
    vm_id        = var.template_vm_id
    node_name    = var.node_name
    datastore_id = var.datastore
    full         = true
  }

  cpu {
    cores = var.cores
    type  = "x86-64-v3" # the Rocky Linux 10 baseline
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

  dynamic "usb" {
    for_each = var.usb_mappings
    content {
      mapping = usb.value
    }
  }

  # The Rocky cloud image logs to the serial console.
  serial_device {}

  initialization {
    datastore_id = var.datastore
    interface    = "ide0" # where Packer leaves the template's cloud-init drive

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
      keys     = concat(var.ssh_public_keys, var.ansible_managed ? [var.ansible_public_key] : [])
    }
  }

  lifecycle {
    precondition {
      condition     = !var.ansible_managed || var.ansible_public_key != ""
      error_message = "This VM is managed by Ansible but has no CI key: run scripts/bootstrap-ansible.sh first."
    }
  }
}
