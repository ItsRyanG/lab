output "vm_id" {
  description = "Proxmox VM ID."
  value       = proxmox_virtual_environment_vm.this.vm_id
}

output "ip_address" {
  description = "Configured IPv4 address."
  value       = var.ip_address
}
