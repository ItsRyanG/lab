# Debian 13 cloud image, pinned to a dated build and verified by checksum so a
# plan never silently picks up a new image. To update: pick a new build from
# https://cloud.debian.org/images/cloud/trixie/ and copy its SHA512SUMS entry.
locals {
  debian_build = "20261217-2695"
}

resource "proxmox_download_file" "debian" {
  node_name    = var.node_name
  datastore_id = var.image_datastore
  content_type = "import"

  file_name          = "debian-13-genericcloud-amd64-${local.debian_build}.qcow2"
  url                = "https://cloud.debian.org/images/cloud/trixie/${local.debian_build}/debian-13-genericcloud-amd64-${local.debian_build}.qcow2"
  checksum           = "95353a3ba8480eb3560ccbb6cff82738d9d0fb066cc30fff9ce8d6978468f8cb82d5b935b8f150d3f481f33dba62be6b2236e7a79111e33569762269867a2e42"
  checksum_algorithm = "sha512"

  overwrite = false # as for the Rocky image in base.tf
}
