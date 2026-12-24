# Bootstrap

One-time setup to connect the pipeline to a Proxmox host. Everything after this
is a `git push`.

## Prerequisites

- A Proxmox VE host reachable over SSH as root (key auth), with a node name
  matching `node_name` in `tofu/environment.auto.tfvars`.
- A Kubernetes cluster running the runner scale set and state RBAC from
  [homelab-infra](https://github.com/ItsRyanG/homelab-infra) (`actions-runner/`).
- `gh` (logged in, admin on this repo) and `jq` on the machine you run the
  script from.

## 1. Create the API tokens

```bash
PVE_HOST=<proxmox-address> scripts/bootstrap-proxmox.sh
```

The script:
- enables the `import` content type on the image datastore;
- maps the Zigbee dongle (`ZIGBEE_USB_ID`) and lets `tofu@pve` attach it;
- creates two users with their own roles and privilege-separated tokens (the
  exact privilege lists are in the script): `tofu-plan@pve`, read-only, and
  `tofu@pve`, read-write;
- creates two GitHub environments restricted to `main`: `proxmox-plan`
  with no reviewer and also usable by pull requests, and `proxmox`, gated on
  you as required reviewer;
- stores the endpoint and each token in its environment as secrets.

Tokens never appear in your terminal or on disk. Run the script again to rotate
them, or with `PLAN_ONLY=1` to touch only the read-only one.

## 2. Push and approve

A push to `main` that changes `tofu/`, `packer/` or `ansible/` starts the
`pipeline` workflow. Once its checks pass, `plan` writes the OpenTofu plan to the
run summary and `deploy` waits for your approval there before it changes
anything. You can also start it by hand
from the Actions tab (`workflow_dispatch`).

The first run creates the stopped Rocky base VM, builds the
[template](template.md) from it, then creates the VMs in the inventory.

## Working from a workstation

For `tofu plan` locally, point the state backend at the cluster and export the
same credentials the workflow uses (the token is shown only when you create it,
so mint a separate one for yourself rather than reusing the pipeline's):

```bash
export KUBE_CONFIG_PATH=~/.kube/config
export PROXMOX_VE_ENDPOINT=https://<proxmox-address>:8006/
export PROXMOX_VE_API_TOKEN='tofu@pve!ci=<secret>'
export PROXMOX_VE_INSECURE=true   # only while using a self-signed certificate
tofu -chdir=tofu init && tofu -chdir=tofu plan
```

## Known limits

- **Static addresses.** No DHCP serves the VM network, so every VM, and the
  Packer build VM, gets a fixed address through cloud-init.
- **Rocky 10 needs an x86-64-v3 CPU.** The VM CPU type is `x86-64-v3`; a host
  without AVX2 cannot run these VMs.
- **Self-signed certificate.** The workflow sets `PROXMOX_VE_INSECURE` until
  the host has a trusted certificate.
