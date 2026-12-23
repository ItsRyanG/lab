# Bootstrap

One-time setup to connect the pipeline to a Proxmox host. Everything after this
is a `git push`.

## Prerequisites

- A Proxmox VE host reachable over SSH as root (key auth), with a node name
  matching `node_name` in `tofu/environment.auto.tfvars`.
- A Kubernetes cluster running the runner scale set and RBAC from
  [homelab-infra](https://github.com/ItsRyanG/homelab-infra) (`actions-runner/`).
- `kubectl` and `jq` on the machine you run the script from.

## 1. Create the API token

```bash
PVE_HOST=<proxmox-address> scripts/bootstrap-proxmox.sh
```

The script enables the `import` content type on the image datastore, creates
the `OpenTofu` role (the exact privilege list is in the script), a `tofu@pve`
user and a privilege-separated token, and writes the token to the cluster as
`arc-runners/proxmox-api`. The token never appears in your terminal or on disk.
Run it again to rotate the token.

## 2. Push

Any change under `tofu/` pushed to `main` triggers `tofu-apply`. Run it by hand
from the Actions tab (`workflow_dispatch`) to verify the pipeline end to end:
with an empty inventory it only downloads the Debian image.

## Working from a workstation

For `tofu plan` locally, point the state backend at the cluster and export the
same credentials the runner uses:

```bash
export KUBE_CONFIG_PATH=~/.kube/config
export PROXMOX_VE_ENDPOINT=https://<proxmox-address>:8006/
export PROXMOX_VE_API_TOKEN='tofu@pve!ci=<secret>'
export PROXMOX_VE_INSECURE=true   # only while using a self-signed certificate
tofu -chdir=tofu init && tofu -chdir=tofu plan
```

## Known limits

- **No guest agent.** The Debian cloud image does not include
  `qemu-guest-agent`, and installing it through cloud-init needs snippet
  uploads, which the provider only does over SSH. VMs therefore use static
  addresses and `agent_enabled = false`.
- **Self-signed certificate.** `PROXMOX_VE_INSECURE` is set on the runner until
  the host has a trusted certificate.
