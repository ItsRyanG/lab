# lab

Infrastructure as code for the VMs in my homelab. VMs are declared in git;
pushing to `main` creates them on Proxmox through an in-cluster CI runner.

```mermaid
flowchart LR
    dev([git push]) --> gh[GitHub Actions]
    gh -->|tofu-check| hosted[Hosted runner<br/>fmt · validate]
    gh -->|tofu-apply| runner
    subgraph k3s[k3s cluster]
        runner[Runner pod<br/>Actions Runner Controller]
        state[(State<br/>Kubernetes Secret)]
    end
    env[(GitHub environment<br/>API token · main only · reviewer)] -.->|secrets for one job| runner
    runner <--> state
    runner -->|Proxmox API| pve[Proxmox VE]
    pve --> vms[VMs]
```

The cluster side (runner controller, RBAC, state namespace) lives in
[homelab-infra](https://github.com/ItsRyanG/homelab-infra), which ArgoCD syncs.

## Layout

| Path | Purpose |
|---|---|
| `tofu/` | OpenTofu root module: provider, image, VM inventory |
| `tofu/modules/vm/` | Reusable cloud-init Debian VM |
| `tofu/vms.auto.tfvars` | **The inventory**: one entry per VM |
| `tofu/environment.auto.tfvars` | Non-secret environment settings (node, gateway, public SSH keys) |
| `.github/workflows/` | `tofu-check` (PRs), `tofu-apply` (main), `runner-test` (smoke test) |
| `scripts/bootstrap-proxmox.sh` | One-time Proxmox setup and token creation |
| `docs/bootstrap.md` | Setup walkthrough |

## Adding a VM

Add an entry to `tofu/vms.auto.tfvars`, commit, and push to `main`:

```hcl
vms = {
  media = {
    vm_id        = 200
    ip_address   = "192.168.4.20/24"
    cores        = 4
    memory_mb    = 8192
    disk_size_gb = 64
  }
}
```

`tofu-apply` plans and applies it. Removing an entry destroys the VM, so review
the plan in the workflow log. VMs get a key-only `debian` user, a static
address, and are tagged `opentofu` in Proxmox.

## Security model

This repository is public, so it holds no secrets and the pipeline is built so
that public pull requests cannot reach the lab.

- **Credentials** live in a GitHub environment, `proxmox`, that only `main` can
  deploy to and that waits for my approval. Its secrets reach the two apply
  steps and nothing else, so other workflows that land on the runner cannot
  read them. The token is created by `scripts/bootstrap-proxmox.sh` and never
  touches disk or git.
- **Least privilege.** The token belongs to a dedicated `tofu@pve` user with a
  custom role, not `root@pam`.
- **State** is stored as a Kubernetes Secret, not in git or an artifact.
- **Fork PRs get no credentials.** Pull requests run only static checks on
  GitHub-hosted runners, and the repository requires approval for every outside
  contributor's workflow run. A fork could still ask for the `k3s` runner, but
  the credentials are in an environment it cannot deploy to, and I read the
  run before approving it.
- **Repository hardening.** Allowed actions are limited to GitHub's own plus
  `opentofu/setup-opentofu` and must be SHA-pinned; `main` rejects force-pushes
  and deletion; secret scanning and push protection are on.
- **Supply chain.** The OpenTofu and provider versions are pinned, and the VM
  image is pinned by build and SHA-512.
- **Pre-commit** runs gitleaks as well.

## Getting started

See [docs/bootstrap.md](docs/bootstrap.md).
