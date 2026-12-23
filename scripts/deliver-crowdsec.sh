#!/usr/bin/env bash
# Give a VM its CrowdSec credentials and start the agent and firewall bouncer.
#
#   CROWDSEC_MACHINE_PASSWORD=... CROWDSEC_BOUNCER_KEY=... \
#     scripts/deliver-crowdsec.sh <vm-address>
#
# The credentials are not stored in this repo or the template. Keep them in a
# private repo or password manager and export them for the run. They travel over
# SSH on stdin, so they never appear in a process list or shell history.
# Create them on the cluster first (docs/crowdsec.md).
set -euo pipefail

host="${1:?usage: deliver-crowdsec.sh <vm-address>}"
: "${CROWDSEC_MACHINE_PASSWORD:?set CROWDSEC_MACHINE_PASSWORD}"
: "${CROWDSEC_BOUNCER_KEY:?set CROWDSEC_BOUNCER_KEY}"
machine="${CROWDSEC_MACHINE_LOGIN:-lab-vms}"
user="${VM_USER:-rocky}"
[[ $machine =~ ^[A-Za-z0-9_-]+$ ]] || { echo "invalid CROWDSEC_MACHINE_LOGIN" >&2; exit 1; }

# shellcheck disable=SC2016 # expands on the VM, not here
remote='
set -euo pipefail
read -r password
read -r key
bouncer=/etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml
url="$(sed -n "s/^api_url: *//p" "$bouncer")"
install -m 0600 /dev/null /etc/crowdsec/local_api_credentials.yaml
printf "url: %s\nlogin: %s\npassword: %s\n" "${url%/}" "'"$machine"'" "$password" \
  > /etc/crowdsec/local_api_credentials.yaml
sed -i "s|^api_key:.*|api_key: ${key}|" "$bouncer"
systemctl enable --now crowdsec crowdsec-firewall-bouncer
'

printf '%s\n%s\n' "$CROWDSEC_MACHINE_PASSWORD" "$CROWDSEC_BOUNCER_KEY" \
  | ssh -o BatchMode=yes "${user}@${host}" sudo bash -c "'${remote}'"
