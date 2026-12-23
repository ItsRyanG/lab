#!/usr/bin/env bash
# One-time setup of a Proxmox host for this repository.
#
#   PVE_HOST=<address> scripts/bootstrap-proxmox.sh
#
# Needs root SSH to the host and kubectl access to the cluster. It:
#   1. enables the 'import' content type on the image datastore,
#   2. creates a least-privilege role, user and API token for OpenTofu,
#   3. stores the token in the cluster as Secret arc-runners/proxmox-api.
#
# The token is piped straight into kubectl and never printed or written to
# disk. Re-running rotates it.
set -euo pipefail

: "${PVE_HOST:?set PVE_HOST to the Proxmox address}"
IMAGE_DATASTORE="${IMAGE_DATASTORE:-local}"
NAMESPACE="${NAMESPACE:-arc-runners}"
SECRET="${SECRET:-proxmox-api}"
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

echo "Issuing token and storing it as ${NAMESPACE}/${SECRET}"
pve pveum user token remove "$PVE_USER" "$TOKEN_ID" >/dev/null 2>&1 || true
pve pveum user token add "$PVE_USER" "$TOKEN_ID" --privsep 1 --output-format json \
  | jq -j '"\(.["full-tokenid"])=\(.value)"' \
  | kubectl create secret generic "$SECRET" --namespace "$NAMESPACE" \
      --from-file=api-token=/dev/stdin \
      --from-literal=endpoint="https://${PVE_HOST}:8006/" \
      --dry-run=client -o yaml \
  | kubectl apply -f - >/dev/null

# A privilege-separated token needs its own ACL, which can only be set once
# the token exists.
pve pveum aclmod / --tokens "${PVE_USER}!${TOKEN_ID}" --roles "$ROLE"

echo "Done. Secret ${NAMESPACE}/${SECRET} updated."
