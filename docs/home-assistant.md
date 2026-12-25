# Home Assistant

A Rocky VM cloned from the [template](template.md), running the Home Assistant
container under Podman.

```
tofu      ──creates──▶     home-assistant VM (192.168.4.20)
ansible   ──configures──▶  Podman + Quadlet unit + firewalld rules
```

## First deployment

1. Create the CI SSH key once: `scripts/bootstrap-ansible.sh`.
2. Push to `main` and approve `deploy`. It builds the template if needed,
   creates the VM and configures it.
3. Open `http://192.168.4.20:8123` **straight away**: until onboarding is done,
   whoever visits first creates the owner account.

## Zigbee

The Sonoff dongle plugged into the Proxmox host is passed through to the VM by
a USB resource mapping, and into the container as `/dev/zigbee`. To use it, add
the Zigbee Home Automation integration and enter `/dev/zigbee` as the serial
port.

If you unplug and replug the dongle, restart `homeassistant.service`.

## Updating

Change the image digest in `ansible/site.yml` and push. Back up first: Home
Assistant migrates its database on upgrade.

## Configuration backup

Home Assistant is configured in its UI. Every 15 minutes the VM commits what
changed and pushes it to the private `home-assistant-config` repository:

- YAML files, except `secrets.yaml`
- UI-made dashboards and helpers from `.storage/`

The sync is one way, so don't commit to that repository by hand: the next push
would be rejected. Don't type passwords straight into YAML; use `!secret`.

After the first deploy, give the VM write access to that repository only:

```bash
ssh rocky@192.168.4.20 sudo cat /etc/homeassistant-backup/id_ed25519.pub |
  gh repo deploy-key add - -R ItsRyanG/home-assistant-config -w -t home-assistant
```

Failures only show in `journalctl -u homeassistant-backup` on the VM.

### Restoring

A rebuilt VM has a new key, so add it as above. The backup refuses to run while
the repository has history the VM lacks. Restore on the VM with:

```bash
sudo -i
export GIT_DIR=/var/lib/homeassistant-backup/repo.git GIT_WORK_TREE=/var/lib/homeassistant
export GIT_SSH_COMMAND='ssh -i /etc/homeassistant-backup/id_ed25519 -o UserKnownHostsFile=/etc/homeassistant-backup/known_hosts'
systemctl stop homeassistant
git fetch origin main && git reset --hard FETCH_HEAD
systemctl start homeassistant
```

## Data

Everything lives in `/var/lib/homeassistant` on the VM disk. **Removing the VM
from the inventory destroys it.** The configuration backup does not cover
integrations, logins, Zigbee pairings or history.

## Limits

- This is Home Assistant Container, not Home Assistant OS: there is no add-on
  store. Run extra services (an MQTT broker, say) as their own containers.
- No Bluetooth passthrough.
- Plain HTTP on the LAN.
- firewalld admits `:8123` from the networks in `home_assistant_allowed_cidrs`.
  Removing a network from that list does not remove its rule from the VM.
- CI accepts the VM's SSH host key on first use.
