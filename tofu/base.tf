# Base VM for the Packer template build: the Rocky Linux GenericCloud image,
# imported once into a stopped template. Packer clones it, provisions the clone
# and produces the template that VMs are cloned from (see ../packer/).
#
# The image is pinned to a dated build and verified by checksum. To update, pick
# a build from https://dl.rockylinux.org/pub/rocky/ and copy its SHA-256 from the
# matching .CHECKSUM file. Rocky moves a release to /vault/ once the next point
# release ships, so the URL may need that path for an old pin.
locals {
  rocky_version = "10.3"
  rocky_build   = "20261112.0"
  rocky_file    = "Rocky-10-GenericCloud-Base-${local.rocky_version}-${local.rocky_build}.x86_64.qcow2"
}

resource "proxmox_download_file" "rocky" {
  node_name    = var.node_name
  datastore_id = var.image_datastore
  content_type = "import"

  file_name          = local.rocky_file
  url                = "https://dl.rockylinux.org/pub/rocky/${local.rocky_version}/images/x86_64/${local.rocky_file}"
  checksum           = "68eae06d402c8b19e7dca06e85bdc43a3476089afa3ee20d93d0d43cf9871e9e"
  checksum_algorithm = "sha256"

  # The name and checksum pin the content. Comparing sizes against the URL on
  # every refresh would need Sys.Modify, which the read-only plan token lacks.
  overwrite = false
}

resource "proxmox_virtual_environment_vm" "rocky_base" {
  name      = "rocky-10-base"
  vm_id     = var.base_vm_id
  node_name = var.node_name
  tags      = ["opentofu", "base-image"]

  template = true
  started  = false

  cpu {
    cores = 2
    type  = "x86-64-v3" # Rocky Linux 10 requires x86-64-v3
  }

  memory {
    dedicated = 2048
  }

  scsi_hardware = "virtio-scsi-single"

  disk {
    datastore_id = var.vm_datastore
    import_from  = proxmox_download_file.rocky.id
    interface    = "scsi0"
    size         = 10 # the image's virtual size; the provider would default to 8
    iothread     = true
    discard      = "on"
  }

  network_device {
    bridge = var.bridge
  }

  operating_system {
    type = "l26"
  }

  serial_device {}

  # Packer needs a cloud-init drive on its clone to inject its SSH key and the
  # build address. ide0 matches where Packer puts the template's own drive.
  initialization {
    datastore_id = var.vm_datastore
    interface    = "ide0"
  }
}
