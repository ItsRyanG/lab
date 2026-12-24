variable "node_name" {
  description = "Proxmox node that hosts the VMs."
  type        = string
}

variable "image_datastore" {
  description = "File-based datastore for downloaded images. Needs the 'import' content type enabled."
  type        = string
  default     = "local"
}

variable "vm_datastore" {
  description = "Datastore for VM disks and cloud-init drives."
  type        = string
  default     = "local-lvm"
}

variable "base_vm_id" {
  description = "VM ID of the base VM that Packer clones to build the template."
  type        = number
  default     = 9000
}

variable "template_vm_id" {
  description = "VM ID of the Packer-built template that VMs are cloned from. Must match template_vm_id in packer/rocky.auto.pkrvars.hcl."
  type        = number
}

variable "bridge" {
  description = "Network bridge VMs attach to."
  type        = string
  default     = "vmbr0"
}

variable "gateway" {
  description = "Default IPv4 gateway for VMs with a static address."
  type        = string
}

variable "dns_servers" {
  description = "DNS resolvers handed to VMs through cloud-init."
  type        = list(string)
}

variable "ssh_public_keys" {
  description = "Public keys authorised for the default user on every VM."
  type        = list(string)
}

variable "vms" {
  description = "VMs to create, keyed by name. See modules/vm for the available attributes."
  type = map(object({
    vm_id           = number
    ip_address      = string
    cores           = optional(number, 2)
    memory_mb       = optional(number, 2048)
    disk_size_gb    = optional(number, 20)
    tags            = optional(list(string), [])
    started         = optional(bool, true)
    start_on_boot   = optional(bool, true)
    agent_enabled   = optional(bool, true)
    ssh_public_keys = optional(list(string))
    ansible         = optional(bool, false)
    usb_mappings    = optional(list(string), [])
  }))
  default = {}
}

variable "ansible_public_key" {
  description = "CI's SSH public key, authorised only on VMs with ansible = true. Set by scripts/bootstrap-ansible.sh."
  type        = string
  default     = ""
}
