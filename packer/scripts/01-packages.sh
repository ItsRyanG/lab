#!/usr/bin/env bash
# Bring the image up to date and install the base services.
set -euo pipefail

dnf -y upgrade --refresh
dnf -y install qemu-guest-agent cloud-init cloud-utils-growpart chrony firewalld

systemctl enable qemu-guest-agent chronyd firewalld

# SELinux stays enforcing; fail the build if the base image ever changes that.
grep -q '^SELINUX=enforcing' /etc/selinux/config
