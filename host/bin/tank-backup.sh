#!/usr/bin/env bash
# Nightly offsite backup, run by tank-backup.timer. RESTIC_REPOSITORY, RESTIC_PASSWORD and the
# provider's keys come from /etc/homeserver/host.env.
set -euo pipefail
subs=(git appdata files)

# Back up read-only snapshots rather than the live folders, so the Forgejo database is captured
# in a consistent state. A run that failed half-way leaves its snapshots; the next run replaces them.
mkdir -p /tank/.backup
for s in "${subs[@]}"; do
  if [[ -d /tank/.backup/$s ]]; then btrfs subvolume delete "/tank/.backup/$s"; fi
  btrfs subvolume snapshot -r "/tank/$s" "/tank/.backup/$s"
done
restic backup /tank/.backup
for s in "${subs[@]}"; do btrfs subvolume delete "/tank/.backup/$s"; done

restic forget --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune
