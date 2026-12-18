# Timers, scripts and alerts

Each timer starts a service of the same name. If a check finds a problem, or a scrub or backup fails, your phone gets a notification through ntfy.

## Settings

The services read `/etc/homeserver/host.env`, which starts as a copy of `host/.env.example`. It holds secrets, so only root can read it.

| Variable | Used for |
| --- | --- |
| `NTFY_TOPIC` | Where alerts go. Long and random, since anyone who knows it can read them |
| `SMART_CHECK` | `no` in the VM, where virtual disks have no SMART. On by default |
| `SMARTCTL_ARGS` | Extra `smartctl` options, e.g. `-d sat` behind a USB bridge |
| `RESTIC_REPOSITORY`, `RESTIC_PASSWORD` | Where backups go, and the password that encrypts them |

The backup provider's own keys go in the same file.

## Health check

`host/systemd/tank-health.timer`

```ini
{{#include ../../../host/systemd/tank-health.timer}}
```

`host/systemd/tank-health.service`

```ini
{{#include ../../../host/systemd/tank-health.service}}
```

`host/bin/tank-health.sh`

```bash
{{#include ../../../host/bin/tank-health.sh}}
```

## Scrub

`host/systemd/btrfs-scrub-tank.timer`

```ini
{{#include ../../../host/systemd/btrfs-scrub-tank.timer}}
```

`host/systemd/btrfs-scrub-tank.service`

```ini
{{#include ../../../host/systemd/btrfs-scrub-tank.service}}
```

## Backup

`host/systemd/tank-backup.timer`

```ini
{{#include ../../../host/systemd/tank-backup.timer}}
```

`host/systemd/tank-backup.service`

```ini
{{#include ../../../host/systemd/tank-backup.service}}
```

`host/bin/tank-backup.sh`

```bash
{{#include ../../../host/bin/tank-backup.sh}}
```

## Failure alert

`host/systemd/notify-failure@.service`

```ini
{{#include ../../../host/systemd/notify-failure@.service}}
```
