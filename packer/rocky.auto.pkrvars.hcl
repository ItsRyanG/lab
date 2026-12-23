# Non-secret settings; the API credentials come from the environment.
node          = "pve01"
storage       = "local-lvm"
bridge        = "vmbr0"
base_vm_name  = "rocky-10-base"
template_name = "rocky-10-template"

# Bump this together with template_vm_id in tofu/environment.auto.tfvars to
# roll out a rebuilt template; the old one stays until it is deleted by hand.
template_vm_id = 9001

# Build VM network: reserved for Packer, outside any VM in the inventory.
build_ip   = "192.168.4.250"
gateway    = "192.168.4.1"
nameserver = "192.168.4.1"

# Pins. To update node_exporter, copy the linux-amd64 line from
# https://github.com/prometheus/node_exporter/releases (sha256sums.txt).
rocky_version              = "10.3"
node_exporter_version      = "1.13.1"
node_exporter_sha256       = "5c00c5234f1ee45900b25539a5a0ab82146a098c15c16a4ec3bc855b597a6477"
node_exporter_allowed_cidr = "192.168.2.0/24"

# CrowdSec packages come from its EL9 repository (no EL10 build exists yet).
crowdsec_version         = "1.8.3"
crowdsec_bouncer_version = "0.0.38"
crowdsec_lapi_url        = "http://192.168.2.82:8080/"
