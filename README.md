# lab

Infrastructure as code for the VMs in my homelab. VMs are declared in git;
pushing to `main` creates them on Proxmox through an in-cluster CI runner.
They are cloned from a Rocky Linux template that Packer builds the same way.

```mermaid
flowchart LR
    dev([git push]) --> gh[GitHub Actions]
    gh -->|check| hosted[Hosted runner<br/>fmt · validate · lint]
    gh -->|plan · deploy, main only| runner
    subgraph k3s[k3s cluster]
        runner[Runner pod<br/>Actions Runner Controller]
        state[(State<br/>Kubernetes Secret)]
    end
    env[(GitHub environments<br/>main only<br/>read-only plan · reviewed deploy)] -.->|secrets per job| runner
    runner <--> state
    runner -->|Proxmox API| pve[Proxmox VE]
    pve --> tpl[Rocky template] --> vms[VMs]
```

The cluster side (runner controller, RBAC, state namespace) lives in
[homelab-infra](https://github.com/ItsRyanG/homelab-infra), which ArgoCD syncs.

## Layout

| Path | Purpose |
|---|---|
| `tofu/` | OpenTofu root module: provider, Rocky base VM, VM inventory |
| `tofu/modules/vm/` | Reusable VM that clones the template and configures it with cloud-init |
| `packer/` | Packer build of the Rocky Linux template (see [docs/template.md](docs/template.md)) |
| `ansible/` | Configuration inside the VMs: [Home Assistant](docs/home-assistant.md) |
| `tofu/vms.auto.tfvars` | **The inventory**: one entry per VM |
| `tofu/environment.auto.tfvars` | Non-secret environment settings (node, gateway, public SSH keys) |
| `.github/workflows/` | `pipeline` (checks, then a plan and one approved deploy from `main`), `runner-test` (smoke test) |
| `scripts/bootstrap-proxmox.sh` | One-time Proxmox setup and token creation |
| `scripts/bootstrap-ansible.sh` | Creates the SSH key CI configures VMs with |
| `docs/bootstrap.md` | Setup walkthrough |

## Adding a VM

Add an entry to `tofu/vms.auto.tfvars`, commit, and push to `main`:

```hcl
vms = {
  media = {
    vm_id        = 201
    ip_address   = "192.168.4.21/24"
    cores        = 4
    memory_mb    = 8192
    disk_size_gb = 64
  }
}
```

The `plan` job shows the change in the run summary; `deploy` applies it once approved. Removing an entry destroys the VM, so review
the plan before approving. VMs get a key-only `rocky` user, a static
address, the guest agent and `node_exporter` (:9100, cluster nodes only), and
are tagged `opentofu` in Proxmox.

## Security model

This repository is public, so it holds no secrets and the pipeline is built so
that public pull requests cannot reach the lab.

- **Credentials** live in GitHub environments. `proxmox-plan` holds a read-only
  token for the plan job, usable from `main` and from PRs. `proxmox` holds the
  read-write token and SSH key, only `main` can use it, and it waits for my approval.
  Secrets reach only the steps that need them.
  `scripts/bootstrap-proxmox.sh` creates both tokens, which never touch disk or
  git.
- **Least privilege.** Each token belongs to a dedicated user (`tofu@pve`,
  `tofu-plan@pve`) with a custom role, not `root@pam`.
- **State** is stored as a Kubernetes Secret, not in git or an artifact.
- **Fork PRs get no credentials.** They run only static checks on GitHub-hosted
  runners, and the repository requires approval for every outside contributor's
  workflow run. PRs from branches of this repository also get a plan, posted as
  a comment, from the in-cluster runner with the read-only token. A fork could
  still ask for the `k3s` runner, so I read the run before approving it.
- **Repository hardening.** Allowed actions are limited to GitHub's own plus
  `opentofu/setup-opentofu` and `hashicorp/setup-packer`, and must be
  SHA-pinned; `main` rejects force-pushes
  and deletion; secret scanning and push protection are on.
- **Supply chain.** OpenTofu, Packer and both providers are pinned, as are the
  Rocky cloud image (build and SHA-256) and `node_exporter` (version and
  SHA-256, verified during the build).
- **Image hygiene.** The template has SELinux enforcing, key-only SSH with root
  login off, locked accounts, and no machine-id, SSH host keys or build key, so
  each clone is unique. Packer's SSH key is generated per build and discarded.
- **Pre-commit** runs gitleaks as well.

## Getting started

See [docs/bootstrap.md](docs/bootstrap.md).
