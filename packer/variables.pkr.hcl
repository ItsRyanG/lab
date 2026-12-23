# Connection. The workflow derives these from the "proxmox" environment secrets.
variable "proxmox_url" {
  type        = string
  description = "Proxmox API URL, including /api2/json."
}

variable "proxmox_username" {
  type        = string
  description = "API token ID: <user>@<realm>!<token-id>."
}

variable "proxmox_token" {
  type        = string
  description = "API token secret."
  sensitive   = true
}

variable "proxmox_insecure" {
  type        = bool
  description = "Skip TLS verification while the host uses a self-signed certificate."
  default     = false
}

# Placement and build network. Values live in rocky.auto.pkrvars.hcl.
variable "node" {
  type        = string
  description = "Proxmox node to build on."
}

variable "storage" {
  type        = string
  description = "Datastore for the template's disk and cloud-init drive."
}

variable "bridge" {
  type        = string
  description = "Network bridge for the build VM."
}

variable "base_vm_name" {
  type        = string
  description = "Name of the base VM (imported from the Rocky cloud image by OpenTofu) to clone."
}

variable "template_vm_id" {
  type        = number
  description = "VM ID of the finished template. Must match template_vm_id in tofu/environment.auto.tfvars."
}

variable "template_name" {
  type        = string
  description = "Name of the finished template."
}

variable "build_ip" {
  type        = string
  description = "Static address of the build VM (no DHCP serves the VM network). Must be unused."
}

variable "build_prefix" {
  type        = number
  description = "Prefix length of the build network."
  default     = 24
}

variable "gateway" {
  type        = string
  description = "Gateway of the build network."
}

variable "nameserver" {
  type        = string
  description = "DNS resolver for the build VM."
}

# Pinned content.
variable "rocky_version" {
  type        = string
  description = "Rocky Linux release the base image comes from. Informational: the image itself is pinned in tofu/base.tf."
}

variable "node_exporter_version" {
  type        = string
  description = "Prometheus node_exporter release to install."
}

variable "node_exporter_sha256" {
  type        = string
  description = "SHA-256 of node_exporter-<version>.linux-amd64.tar.gz, from the release's sha256sums.txt."
}

variable "node_exporter_allowed_cidr" {
  type        = string
  description = "The only network firewalld lets reach node_exporter (:9100): the cluster nodes, where Prometheus scrapes from."
}

variable "crowdsec_version" {
  type        = string
  description = "crowdsec package version (the repo's -1.el9 release)."
}

variable "crowdsec_bouncer_version" {
  type        = string
  description = "crowdsec-firewall-bouncer-nftables package version."
}

variable "crowdsec_lapi_url" {
  type        = string
  description = "URL of the CrowdSec local API the VMs report to and fetch decisions from."
}
