#!/usr/bin/env bash
# Install Prometheus node_exporter from a pinned, checksum-verified release,
# run as an unprivileged user, reachable on :9100 only from one network.
# Expects NODE_EXPORTER_VERSION, NODE_EXPORTER_SHA256, NODE_EXPORTER_ALLOWED_CIDR.
set -euo pipefail

name="node_exporter-${NODE_EXPORTER_VERSION}.linux-amd64"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

curl -fsSL -o "${work}/${name}.tar.gz" \
  "https://github.com/prometheus/node_exporter/releases/download/v${NODE_EXPORTER_VERSION}/${name}.tar.gz"
echo "${NODE_EXPORTER_SHA256}  ${work}/${name}.tar.gz" | sha256sum --check --strict -
tar -xzf "${work}/${name}.tar.gz" -C "$work" "${name}/node_exporter"

# /usr/local/bin is labelled bin_t, so the service runs under SELinux as shipped.
install -o root -g root -m 0755 "${work}/${name}/node_exporter" /usr/local/bin/node_exporter
restorecon -v /usr/local/bin/node_exporter

id node_exporter &>/dev/null \
  || useradd --system --no-create-home --shell /usr/sbin/nologin node_exporter

cat > /etc/systemd/system/node_exporter.service <<'UNIT'
[Unit]
Description=Prometheus node exporter
After=network-online.target
Wants=network-online.target

[Service]
User=node_exporter
Group=node_exporter
ExecStart=/usr/local/bin/node_exporter
Restart=on-failure
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
UNIT

# Allow the scrape from the cluster nodes only; the public zone's default
# rules stay as they are (SSH included).
systemctl start firewalld
firewall-cmd --permanent --zone=public --add-rich-rule="rule family=\"ipv4\" source address=\"${NODE_EXPORTER_ALLOWED_CIDR}\" port port=\"9100\" protocol=\"tcp\" accept"
firewall-cmd --reload

systemctl daemon-reload
systemctl enable --now node_exporter

# Prove it works under enforcing SELinux before the image is sealed.
for _ in $(seq 1 10); do
  metrics="$(curl -fsS http://127.0.0.1:9100/metrics || true)"
  grep -q '^node_exporter_build_info' <<<"$metrics" && exit 0
  sleep 1
done
echo "node_exporter did not answer on :9100" >&2
journalctl -u node_exporter --no-pager | tail -n 20 >&2
exit 1
