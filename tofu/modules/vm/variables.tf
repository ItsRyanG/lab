variable "name" {
  description = "VM name; also the hostname."
  type        = string
}

variable "vm_id" {
  description = "Proxmox VM ID."
  type        = number
}

variable "node_name" {
  description = "Proxmox node to create the VM on."
  type        = string
}

variable "template_vm_id" {
  description = "VM ID of the template to clone."
  type        = number
}

variable "datastore" {
  description = "Datastore for the VM disk and cloud-init drive."
  type        = string
}

variable "bridge" {
  description = "Network bridge to attach to."
  type        = string
}

variable "ip_address" {
  description = "IPv4 address in CIDR form, or \"dhcp\"."
  type        = string
}

variable "gateway" {
  description = "IPv4 gateway. Ignored when ip_address is \"dhcp\"."
  type        = string
}

variable "dns_servers" {
  description = "DNS resolvers."
  type        = list(string)
}

variable "ssh_public_keys" {
  description = "Public keys authorised for the default user."
  type        = list(string)
}

variable "ansible_managed" {
  description = "Whether CI configures this VM with Ansible, and so needs SSH access to it."
  type        = bool
  default     = false
}

variable "ansible_public_key" {
  description = "CI's SSH public key. Required when ansible_managed is true."
  type        = string
  default     = ""
}

variable "username" {
  description = "Default user created by cloud-init. Key-only: no password is set."
  type        = string
  default     = "rocky"
}

variable "cores" {
  description = "vCPU count."
  type        = number
  default     = 2
}

variable "memory_mb" {
  description = "Memory in MiB."
  type        = number
  default     = 2048
}

variable "disk_size_gb" {
  description = "Boot disk size in GiB."
  type        = number
  default     = 20
}

variable "tags" {
  description = "Extra tags; \"opentofu\" is always added."
  type        = list(string)
  default     = []
}

variable "started" {
  description = "Whether the VM should be running."
  type        = bool
  default     = true
}

variable "start_on_boot" {
  description = "Start the VM when the host boots."
  type        = bool
  default     = true
}

variable "usb_mappings" {
  description = "Proxmox USB resource mappings to attach to the VM."
  type        = list(string)
  default     = []
}

variable "agent_enabled" {
  description = "Wait for the QEMU guest agent, which the template installs."
  type        = bool
  default     = true
}
