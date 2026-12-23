#!/usr/bin/env bash
# Install the CrowdSec agent and nftables firewall bouncer from CrowdSec's
# signed, version-pinned repository, wired to the cluster's LAPI. The image
# holds no credentials: both services stay disabled until a machine login and a
# bouncer key are delivered to a VM (docs/crowdsec.md).
# Expects CROWDSEC_VERSION, CROWDSEC_BOUNCER_VERSION, CROWDSEC_LAPI_URL.
set -euo pipefail

# CrowdSec publishes no EL10 packages yet; the EL9 builds are static Go
# binaries and run on Rocky 10. Pin the repo's signing key by fingerprint.
key_fpr="6A89E3C2303A901A889971D3376ED5326E93CD0C"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
curl -fsSL -o "${work}/key" https://packagecloud.io/crowdsec/crowdsec/gpgkey
dnf -y install gnupg2
fingerprints="$(gpg --show-keys --with-colons "${work}/key")"
grep -q "^fpr:::::::::${key_fpr}:" <<<"$fingerprints" \
  || { echo "unexpected CrowdSec signing key" >&2; exit 1; }
rpm --import "${work}/key"

cat > /etc/yum.repos.d/crowdsec.repo <<'REPO'
[crowdsec]
name=CrowdSec
baseurl=https://packagecloud.io/crowdsec/crowdsec/el/9/$basearch
repo_gpgcheck=0
gpgcheck=1
enabled=1
REPO

dnf -y install "crowdsec-${CROWDSEC_VERSION}" "crowdsec-firewall-bouncer-nftables-${CROWDSEC_BOUNCER_VERSION}"
systemctl disable --now crowdsec crowdsec-firewall-bouncer 2>/dev/null || true

# Agent only: detections go to the cluster's LAPI, so no local API here. The
# package registered a local machine and generated credentials; remove them so
# clones do not share an identity.
cat > /etc/crowdsec/config.yaml.local <<'CONF'
api:
  server:
    enable: false
CONF
rm -f /etc/crowdsec/local_api_credentials.yaml /var/lib/crowdsec/data/crowdsec.db*

cat > /etc/crowdsec/acquis.yaml <<'ACQ'
source: journalctl
journalctl_filter:
  - "_SYSTEMD_UNIT=sshd.service"
labels:
  type: syslog
ACQ
cscli collections install crowdsecurity/linux crowdsecurity/sshd

# Point the bouncer at the LAPI; its key is delivered later.
sed -i "s|^api_url:.*|api_url: ${CROWDSEC_LAPI_URL}|" /etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml
grep -q "^api_url: ${CROWDSEC_LAPI_URL}" /etc/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml

# Prove the binaries run and the acquisition parses, without a LAPI.
cscli version
/usr/bin/crowdsec -t -c /etc/crowdsec/config.yaml
crowdsec-firewall-bouncer -V
