#!/usr/bin/env bash
# One-time setup of a Proxmox host for this repository.
#
#   PVE_HOST=<address> scripts/bootstrap-proxmox.sh
#
# Needs root SSH to the host and an authenticated `gh` with admin on the repo
# (plus `jq`). It:
#   1. enables the 'import' content type on the image datastore,
#   2. creates a least-privilege role, user and API token for OpenTofu,
#   3. creates the "proxmox" GitHub environment, limited to main and gated on
#      a reviewer, and stores the endpoint and token there as secrets.
#
# Environment secrets reach only jobs that name the environment, so a stray
# workflow on the self-hosted runner never sees them. The token is piped
# straight into `gh` and never printed or written to disk. Re-running rotates it.
set -euo pipefail

: "${PVE_HOST:?set PVE_HOST to the Proxmox address}"
IMAGE_DATASTORE="${IMAGE_DATASTORE:-local}"
ENVIRONMENT="${ENVIRONMENT:-proxmox}"
REPO="${REPO:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}"
PVE_USER="tofu@pve"
TOKEN_ID="ci"
ROLE="OpenTofu"
PRIVS="VM.Allocate VM.Audit VM.Clone VM.PowerMgmt VM.GuestAgent.Audit \
VM.Config.CDROM VM.Config.CPU VM.Config.Cloudinit VM.Config.Disk \
VM.Config.HWType VM.Config.Memory VM.Config.Network VM.Config.Options \
Datastore.Audit Datastore.AllocateSpace Datastore.AllocateTemplate \
Sys.Audit Sys.Modify Pool.Audit SDN.Use"
# pveum wants commas, and ssh would split a value containing spaces into
# separate arguments, so join the list before it is sent.
PRIVS="${PRIVS// /,}"

pve() { ssh -o BatchMode=yes "root@${PVE_HOST}" "$@"; }

echo "Enabling 'import' content on datastore ${IMAGE_DATASTORE}"
pve bash -s -- "$IMAGE_DATASTORE" <<'REMOTE'
set -euo pipefail
ds="$1"
current="$(pvesh get "/storage/${ds}" --output-format json | sed -n 's/.*"content":"\([^"]*\)".*/\1/p')"
[ -n "$current" ] || { echo "could not read content types of ${ds}" >&2; exit 1; }
case ",${current}," in
  *,import,*) ;;
  *) pvesm set "$ds" --content "${current},import" ;;
esac
REMOTE

echo "Creating role, user and token"
pve bash -s -- "$ROLE" "$PVE_USER" "$TOKEN_ID" "$PRIVS" <<'REMOTE'
set -euo pipefail
role="$1" user="$2" token="$3" privs="$4"
if pveum role list --output-format json | grep -q "\"roleid\":\"${role}\""; then
  pveum role modify "$role" --privs "$privs"
else
  pveum role add "$role" --privs "$privs"
fi
pveum user list --output-format json | grep -q "\"userid\":\"${user}\"" \
  || pveum user add "$user" --comment "OpenTofu automation"
pveum aclmod / --users "$user" --roles "$role"
REMOTE

echo "Creating GitHub environment ${ENVIRONMENT} on ${REPO}"
reviewer_id="$(gh api user --jq .id)"
gh api -X PUT "repos/${REPO}/environments/${ENVIRONMENT}" --input - >/dev/null <<JSON
{"reviewers": [{"type": "User", "id": ${reviewer_id}}],
 "deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
JSON
# Only main may deploy. A 422 here means the policy already exists.
gh api -X POST "repos/${REPO}/environments/${ENVIRONMENT}/deployment-branch-policies" \
  -f name=main -f type=branch >/dev/null 2>&1 || true

echo "Issuing token and storing it as ${ENVIRONMENT} environment secrets"
pve pveum user token remove "$PVE_USER" "$TOKEN_ID" >/dev/null 2>&1 || true
pve pveum user token add "$PVE_USER" "$TOKEN_ID" --privsep 1 --output-format json \
  | jq -j '"\(.["full-tokenid"])=\(.value)"' \
  | gh secret set PROXMOX_VE_API_TOKEN --env "$ENVIRONMENT" --repo "$REPO"
printf '%s' "https://${PVE_HOST}:8006/" \
  | gh secret set PROXMOX_VE_ENDPOINT --env "$ENVIRONMENT" --repo "$REPO"

# A privilege-separated token needs its own ACL, which can only be set once
# the token exists.
pve pveum aclmod / --tokens "${PVE_USER}!${TOKEN_ID}" --roles "$ROLE"

echo "Done. Environment ${ENVIRONMENT} on ${REPO} updated."
