#!/usr/bin/env bash
# Daily health check for /tank, run by tank-health.timer. Sends a phone notification through ntfy
# when something is wrong. NTFY_TOPIC, SMART_CHECK and SMARTCTL_ARGS come from /etc/homeserver/host.env.
set -uo pipefail

notify() { curl -fsS -m 30 -d "$1" "https://ntfy.sh/${NTFY_TOPIC}" > /dev/null; }

if ! mountpoint -q /tank; then
  notify "nas: /tank is not mounted"
  exit 1
fi

btrfs device stats --check /tank > /dev/null || notify "nas: btrfs errors, run 'btrfs device stats /tank'"

# SMART health of every drive in tank, taken from the filesystem itself so it works for
# SATA, HBA and USB drives alike. Off in the VM, where virtual disks have no SMART.
if [[ ${SMART_CHECK:-yes} == yes ]]; then
  fsid=$(findmnt -no UUID /tank)
  for dev in /sys/fs/btrfs/"$fsid"/devices/*; do
    [[ -e $dev ]] || continue
    disk=/dev/$(basename "$dev")
    # shellcheck disable=SC2086 # SMARTCTL_ARGS can hold several options
    smartctl -H ${SMARTCTL_ARGS:-} "$disk" > /dev/null || notify "nas: SMART warning on $disk"
  done
fi
