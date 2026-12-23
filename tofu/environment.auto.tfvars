# Non-secret environment settings. The Proxmox endpoint and API token are
# supplied through the environment, not through this file.
node_name   = "pve01"
gateway     = "192.168.4.1"
dns_servers = ["192.168.4.1"]

# Packer-built Rocky template; bump together with packer/rocky.auto.pkrvars.hcl.
template_vm_id = 9001

ssh_public_keys = [
  "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOgtu8dZELQ+R3hm3+vnfvMsLLDZrJBqdnh6OHMakJSf",
]
