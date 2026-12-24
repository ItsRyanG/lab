module "vm" {
  source   = "./modules/vm"
  for_each = var.vms

  name            = each.key
  vm_id           = each.value.vm_id
  node_name       = var.node_name
  template_vm_id  = var.template_vm_id
  datastore       = var.vm_datastore
  bridge          = var.bridge
  ip_address      = each.value.ip_address
  gateway         = var.gateway
  dns_servers     = var.dns_servers
  ssh_public_keys = coalesce(each.value.ssh_public_keys, var.ssh_public_keys)

  ansible_managed    = each.value.ansible
  ansible_public_key = var.ansible_public_key

  cores         = each.value.cores
  memory_mb     = each.value.memory_mb
  disk_size_gb  = each.value.disk_size_gb
  tags          = each.value.tags
  started       = each.value.started
  start_on_boot = each.value.start_on_boot
  agent_enabled = each.value.agent_enabled
  usb_mappings  = each.value.usb_mappings
}
