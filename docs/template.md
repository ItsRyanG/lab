# The Rocky Linux template

VMs are cloned from a template that Packer builds on Proxmox. It is built from
Rocky Linux 10.3, the newest stable release: it has the longest support window,
and the GenericCloud image is the project's own cloud-init build.

```
OpenTofu  ──imports pinned qcow2──▶  rocky-10-base (stopped)   tofu/base.tf
Packer    ──clones, provisions──▶   rocky-10-template (9001)   packer/
OpenTofu  ──clones per VM──────▶    VMs from the inventory     tofu/modules/vm/
```

## What is in the image

- `qemu-guest-agent`, `cloud-init`, `chrony`, `firewalld`; fully updated at
  build time.
- `node_exporter` as an unprivileged `node_exporter` user under systemd. The
  firewalld rich rule admits `:9100` only from the cluster node subnet, where
  Prometheus scrapes from. SELinux stays enforcing.
- CrowdSec agent and firewall bouncer, disabled until credentials are
  delivered ([crowdsec.md](crowdsec.md)).
- Key-only SSH, root login off, no usable passwords.
- Cleaned of machine-id, SSH host keys, cloud-init state, NetworkManager
  profiles and the build key, so clones are unique.

## Why clone instead of an ISO install

The ISO route needs Proxmox to fetch a kickstart from Packer's HTTP server,
which would run in a pod that VMs cannot reach. Cloning the cloud image needs
only SSH from the runner to the build VM, which has a static address
(`build_ip` in `packer/rocky.auto.pkrvars.hcl`; keep it unused).

## Rebuilding and rolling out

1. Change `packer/` (a new `node_exporter` pin, scripts, ...) and push to
   `main`; approve `packer-build`. Or start it from the Actions tab.
2. Template IDs are not reused. Bump `template_vm_id` in
   `packer/rocky.auto.pkrvars.hcl` **and** `tofu/environment.auto.tfvars`, and
   delete the previous template by hand once nothing needs it.
3. New VMs clone the new template; existing VMs are full clones and are not
   touched.

To move to a new Rocky build, update the URL pin and checksum in
`tofu/base.tf`; OpenTofu replaces the base VM, then rebuild the template.

## Credentials

`packer-build` runs in the `proxmox` environment and splits the existing
`PROXMOX_VE_API_TOKEN` into Packer's variables inside one step. Packer has no lock file: the plugin is
pinned to an exact version in `packer/versions.pkr.hcl`, and `packer init`
verifies its checksum against the release.
