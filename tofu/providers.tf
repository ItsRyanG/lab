# Credentials come from the environment, injected into the runner from a
# cluster Secret, so nothing sensitive is configured here:
#   PROXMOX_VE_ENDPOINT   https://<host>:8006/
#   PROXMOX_VE_API_TOKEN  <user>@<realm>!<token-id>=<secret>
#   PROXMOX_VE_INSECURE   true while the host uses a self-signed certificate
provider "proxmox" {}
