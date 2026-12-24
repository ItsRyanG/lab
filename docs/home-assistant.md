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

## Data

Everything lives in `/var/lib/homeassistant` on the VM disk. **Removing the VM
from the inventory destroys it**, and nothing here backs it up.

## Limits

- This is Home Assistant Container, not Home Assistant OS: there is no add-on
  store. Run extra services (an MQTT broker, say) as their own containers.
- No Bluetooth passthrough.
- Plain HTTP on the LAN.
- firewalld admits `:8123` from the networks in `home_assistant_allowed_cidrs`.
  Removing a network from that list does not remove its rule from the VM.
- CI accepts the VM's SSH host key on first use.
