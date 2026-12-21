# Snapshots, checks and phone alerts

## Snapper

24 hourly, 30 daily and 6 monthly snapshots of `git`, `appdata` and `files`:

```bash
for c in git appdata files; do
  sudo snapper -c "$c" create-config "/tank/$c"
  sudo snapper -c "$c" set-config TIMELINE_LIMIT_HOURLY=24 TIMELINE_LIMIT_DAILY=30 TIMELINE_LIMIT_WEEKLY=0 TIMELINE_LIMIT_MONTHLY=6 TIMELINE_LIMIT_QUARTERLY=0 TIMELINE_LIMIT_YEARLY=0
done
```

```bash
sudo systemctl enable --now snapper-timeline.timer snapper-cleanup.timer
```

```bash
sudo snapper list-configs
```

## Phone alerts with ntfy

Make a topic name, then subscribe to it in the ntfy app on your phone (server `ntfy.sh`):

```bash
echo "nas-$(openssl rand -hex 16)"
```

## Host settings file

```bash
sudo install -m 600 -D host/.env.example /etc/homeserver/host.env
```

```bash
sudo nano /etc/homeserver/host.env
```

Set `NTFY_TOPIC` to your topic and `SMART_CHECK=no` (virtual disks have no SMART). Leave the restic lines empty unless you do the backup practice below.

## Scripts and timers

```bash
sudo install -m 755 host/bin/tank-health.sh host/bin/tank-backup.sh /usr/local/bin/
```

```bash
sudo install -m 644 host/systemd/* /etc/systemd/system/
```

```bash
sudo systemctl daemon-reload
```

```bash
sudo systemctl enable --now btrfs-scrub-tank.timer tank-health.timer
```

Test them. Your phone should get "nas: test failed, …":

```bash
sudo systemctl start notify-failure@test.service
```

The health check sends nothing, because everything is healthy:

```bash
sudo systemctl start tank-health.service
```

```bash
systemctl status tank-health.service --no-pager
```

A scrub takes seconds on empty disks:

```bash
sudo systemctl start btrfs-scrub-tank.service
```

```bash
sudo btrfs scrub status /tank
```

## Backup practice (optional)

The real target is offsite (Backblaze B2 or a Hetzner Storage Box); in the VM a local folder is enough to exercise the script. In `/etc/homeserver/host.env` set `RESTIC_REPOSITORY=/var/lib/restic-practice` and `RESTIC_PASSWORD` to the output of `openssl rand -hex 32`, then:

```bash
sudo bash -c 'set -a; . /etc/homeserver/host.env; restic init'
```

```bash
sudo systemctl start tank-backup.service
```

```bash
sudo bash -c 'set -a; . /etc/homeserver/host.env; restic snapshots'
```

```bash
sudo systemctl enable --now tank-backup.timer
```
