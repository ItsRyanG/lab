#!/usr/bin/env bash
# Strip everything that must be unique per VM, so clones do not share
# identities, host keys or network config with the build VM.
set -euo pipefail

dnf -y clean all
rm -rf /var/cache/dnf

# cloud-init runs again on each clone's first boot, with its own drive.
cloud-init clean --logs --seed
rm -f /etc/NetworkManager/system-connections/* /etc/sysconfig/network-scripts/ifcfg-*

# The build key and any shell history.
rm -rf /root/.ssh /home/*/.ssh
rm -f /root/.bash_history /home/*/.bash_history

# SSH host keys are regenerated at first boot; an empty machine-id makes
# systemd generate a fresh one.
rm -f /etc/ssh/ssh_host_*
: > /etc/machine-id
rm -f /var/lib/dbus/machine-id

journalctl --rotate --vacuum-time=1s
rm -rf /var/log/journal/*
find /var/log -type f \( -name '*.log' -o -name '*.old' -o -name '*.gz' \) -delete
sync
