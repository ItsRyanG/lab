#!/usr/bin/env bash
# Create the SSH key CI uses to configure VMs: the private half as a secret in
# the "proxmox" GitHub environment, the public half as a repository variable
# that OpenTofu authorises on Ansible-managed VMs (the plan job reads it too).
#
# Needs an authenticated `gh` with admin on the repo, and the environment from
# bootstrap-proxmox.sh. The key is generated in memory-backed storage, piped to
# `gh` and removed. Re-running rotates it; existing VMs may need the new public
# key added by hand.
set -euo pipefail

ENVIRONMENT="${ENVIRONMENT:-proxmox}"
REPO="${REPO:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}"

work="$(mktemp -d -p /dev/shm)"
trap 'rm -rf "$work"' EXIT
ssh-keygen -q -t ed25519 -N '' -C "lab-ci" -f "${work}/key"

gh secret set ANSIBLE_SSH_KEY --env "$ENVIRONMENT" --repo "$REPO" <"${work}/key"
gh variable set ANSIBLE_SSH_PUBLIC_KEY --repo "$REPO" <"${work}/key.pub"

echo "Done. Environment ${ENVIRONMENT} on ${REPO} updated."
