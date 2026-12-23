#!/usr/bin/env bash
# Key-only SSH and no usable passwords. Drop-ins are read before the main
# config and the first value wins, so the 10- prefix puts this ahead of the
# distribution's own files.
set -euo pipefail

cat > /etc/ssh/sshd_config.d/10-lab-hardening.conf <<'CONF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
PubkeyAuthentication yes
CONF

sshd -t
effective="$(sshd -T)"
grep -qx 'passwordauthentication no' <<<"$effective"
grep -qx 'permitrootlogin no' <<<"$effective"
systemctl reload sshd

# Lock accounts instead of trusting the image to have no passwords.
passwd -l root
passwd -l rocky
if awk -F: '$2 !~ /^[!*]/ && $2 != "" {found=1} END {exit !found}' /etc/shadow; then
  echo "an account has a usable password" >&2
  exit 1
fi
