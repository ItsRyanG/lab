output "vms" {
  description = "Created VMs: Proxmox ID and static address."
  value = {
    for name, vm in module.vm : name => {
      vm_id      = vm.vm_id
      ip_address = vm.ip_address
    }
  }
}
