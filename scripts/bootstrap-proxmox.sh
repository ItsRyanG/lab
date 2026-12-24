#!/usr/bin/env bash
# One-time setup of a Proxmox host for this repository.
#
#   PVE_HOST=<address> scripts/bootstrap-proxmox.sh
#
# It also maps the Zigbee dongle so tofu@pve can attach it to a VM: Proxmox lets
# only root attach a raw host device.
#
# Needs root SSH to the host and an authenticated `gh` with admin on the repo
# (plus `jq`). It enables the 'import' content type on the image datastore, then
# creates two identities, each with a least-privilege role, an API token and a
# GitHub environment:
#
#   proxmox-plan  tofu-plan@pve  read-only, main and PRs, no approval: plan
#   proxmox       tofu@pve       read-write, main only, reviewer: deploy
#
# Environment secrets reach only jobs that name the environment, so a stray
# workflow on the self-hosted runner never sees them. Tokens are piped straight
# into `gh` and never printed or written to disk. Re-running rotates them; set
# PLAN_ONLY=1 to leave the read-write identity alone.
set -euo pipefail

: "${PVE_HOST:?set PVE_HOST to the Proxmox address}"
IMAGE_DATASTORE="${IMAGE_DATASTORE:-local}"
REPO="${REPO:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}"
TOKEN_ID="ci"
ZIGBEE_USB_ID="${ZIGBEE_USB_ID:-10c4:ea60}" # vendor:product, see lsusb
PLAN_PRIVS="VM.Audit VM.GuestAgent.Audit Datastore.Audit Sys.Audit Pool.Audit SDN.Audit"
PRIVS="VM.Allocate VM.Audit VM.Clone VM.PowerMgmt VM.GuestAgent.Audit \
VM.Config.CDROM VM.Config.CPU VM.Config.Cloudinit VM.Config.Disk \
VM.Config.HWType VM.Config.Memory VM.Config.Network VM.Config.Options \
Datastore.Audit Datastore.AllocateSpace Datastore.AllocateTemplate \
Sys.Audit Sys.Modify Pool.Audit SDN.Use"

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

# identity <environment> <user> <role> <privileges> <reviewers JSON>
identity() {
  local environment="$1" user="$2" role="$3" reviewers="$5"
  # pveum wants commas, and ssh would split a value containing spaces into
  # separate arguments, so join the list before it is sent.
  local privs="${4// /,}"

  echo "Creating role ${role} and user ${user}"
  pve bash -s -- "$role" "$user" "$privs" <<'REMOTE'
set -euo pipefail
role="$1" user="$2" privs="$3"
if pveum role list --output-format json | grep -q "\"roleid\":\"${role}\""; then
  pveum role modify "$role" --privs "$privs"
else
  pveum role add "$role" --privs "$privs"
fi
pveum user list --output-format json | grep -q "\"userid\":\"${user}\"" \
  || pveum user add "$user" --comment "CI automation"
pveum aclmod / --users "$user" --roles "$role"
REMOTE

  echo "Creating GitHub environment ${environment} on ${REPO}"
  gh api -X PUT "repos/${REPO}/environments/${environment}" --input - >/dev/null <<JSON
{"reviewers": ${reviewers},
 "deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}
JSON
  # Only main may deploy. A 422 here means the policy already exists.
  gh api -X POST "repos/${REPO}/environments/${environment}/deployment-branch-policies" \
    -f name=main -f type=branch >/dev/null 2>&1 || true
  # Plans also run for pull requests. Fork PRs never receive the secrets.
  if [ "$environment" = proxmox-plan ]; then
    gh api -X POST "repos/${REPO}/environments/${environment}/deployment-branch-policies" \
      -f 'name=refs/pull/*/merge' -f type=branch >/dev/null 2>&1 || true
  fi

  echo "Issuing token and storing it as ${environment} environment secrets"
  pve pveum user token remove "$user" "$TOKEN_ID" >/dev/null 2>&1 || true
  pve pveum user token add "$user" "$TOKEN_ID" --privsep 1 --output-format json \
    | jq -j '"\(.["full-tokenid"])=\(.value)"' \
    | gh secret set PROXMOX_VE_API_TOKEN --env "$environment" --repo "$REPO"
  printf '%s' "https://${PVE_HOST}:8006/" \
    | gh secret set PROXMOX_VE_ENDPOINT --env "$environment" --repo "$REPO"

  # A privilege-separated token needs its own ACL, which can only be set once
  # the token exists.
  pve pveum aclmod / --tokens "${user}!${TOKEN_ID}" --roles "$role"
}

identity proxmox-plan tofu-plan@pve OpenTofuPlan "$PLAN_PRIVS" '[]'

if [ -z "${PLAN_ONLY:-}" ]; then
  reviewer_id="$(gh api user --jq .id)"
  identity proxmox tofu@pve OpenTofu "$PRIVS" "[{\"type\": \"User\", \"id\": ${reviewer_id}}]"

  echo "Mapping USB device ${ZIGBEE_USB_ID} as 'zigbee'"
  pve bash -s -- "$ZIGBEE_USB_ID" "tofu@pve" "$TOKEN_ID" <<'REMOTE'
set -euo pipefail
id="$1" user="$2" token="$3"
pvesh get /cluster/mapping/usb/zigbee >/dev/null 2>&1 \
  || pvesh create /cluster/mapping/usb --id zigbee --map "node=$(hostname),id=${id}"
pveum aclmod /mapping/usb/zigbee --users "$user" --roles PVEMappingUser
pveum aclmod /mapping/usb/zigbee --tokens "${user}!${token}" --roles PVEMappingUser
REMOTE
fi

echo "Done."
