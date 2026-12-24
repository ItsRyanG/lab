# VM inventory: one entry per VM. Add an entry, push to main, and the apply
# workflow creates it. Remove an entry and the VM is destroyed.
#
# vms = {
#   example = {
#     vm_id        = 200
#     ip_address   = "192.168.4.20/24"
#     cores        = 2     # default
#     memory_mb    = 2048  # default
#     disk_size_gb = 20    # default
#   }
# }
vms = {
  # Configured by Ansible (../ansible/), which expects this address.
  home-assistant = {
    vm_id        = 200
    ip_address   = "192.168.4.20/24"
    memory_mb    = 4096
    disk_size_gb = 32
    ansible      = true
    usb_mappings = ["zigbee"] # mapped by ../scripts/bootstrap-proxmox.sh
  }
}
