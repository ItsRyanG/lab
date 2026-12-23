# CrowdSec on the VMs

The template carries the CrowdSec agent and the nftables firewall bouncer. The
agent reads `sshd` from the journal and reports to the cluster's local API
(LAPI); the bouncer drops traffic from any address the LAPI has a ban for,
including community blocklists and bans raised by the cluster's Traefik agents.

The image contains no credentials, and both services are disabled until a VM is
given some. Packages come from CrowdSec's EL9 repository (there is no EL10
build yet), pinned by version and verified against the repository key's
fingerprint.

## One-time cluster setup

In [homelab-infra](https://github.com/ItsRyanG/homelab-infra), `crowdsec/k8s/`
exposes the LAPI on the LAN at `192.168.2.82:8080` through MetalLB. After
`kubectl apply -f crowdsec/argocd/crowdsec-resources-application.yaml`, create
the shared credentials on the LAPI pod:

```bash
kubectl -n crowdsec exec deploy/crowdsec-lapi -- cscli machines add lab-vms --auto -f -
kubectl -n crowdsec exec deploy/crowdsec-lapi -- cscli bouncers add lab-vms-firewall
```

Store the machine password and bouncer key in the private repo, not here. All
lab VMs share them: one compromised VM exposes both, and detections are
attributed to `lab-vms` rather than to a host. Revoke with `cscli machines
delete` and `cscli bouncers delete`.

## Per VM

```bash
CROWDSEC_MACHINE_PASSWORD=... CROWDSEC_BOUNCER_KEY=... \
  scripts/deliver-crowdsec.sh <vm-address>
```

This writes the credentials (mode 0600) and enables both services. It sends
them over SSH on stdin.

## Limits

- The LAPI speaks plain HTTP on the LAN, so the key and password cross the
  network in clear. Terminating TLS in front of it is the next step.
- The firewall bouncer sets up its own nftables table, separate from firewalld;
  the `node_exporter` rule is unaffected.
- Hub collections (`linux`, `sshd`) are installed at build time unpinned.
