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

## 1. Create the API token

```bash
PVE_HOST=<proxmox-address> scripts/bootstrap-proxmox.sh
```

The script:
- enables the `import` content type on the image datastore;
- creates the `OpenTofu` role (the exact privilege list is in the script), a
  `tofu@pve` user and a privilege-separated token;
- creates the `proxmox` GitHub environment, restricted to `main` and gated on
  you as required reviewer;
- stores the endpoint and token in that environment as secrets.

The token never appears in your terminal or on disk. Run the script again to
rotate it.

## 2. Push, approve, build

Any change under `tofu/` pushed to `main` starts `tofu-apply`, which then waits
for your approval on the Actions run page before it touches Proxmox. You can
also start it by hand from the Actions tab (`workflow_dispatch`). With an empty
inventory it only downloads the Rocky image and creates the stopped base VM.

Then `packer-build` (triggered by changes under `packer/`, or by hand) clones
that base VM, provisions it and converts it to the template. It waits for
approval in the same way. VMs can be added to the inventory once the template
exists; see [template.md](template.md).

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
