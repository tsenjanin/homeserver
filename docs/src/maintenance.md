# Maintenance

About 30 minutes once a month. The rest runs by itself:

| How often | Runs by itself |
| --- | --- |
| Hourly | Snapshots of `git`, `appdata` and `files` |
| Daily | Security updates, health check, backup |
| Monthly | Scrub: checks every file on `tank` and repairs bad copies |

If a check finds a problem, or a scrub or backup fails, your phone gets an alert.

> [!IMPORTANT]
> Keep a copy of `/etc/homeserver/host.env` and `forgejo/.env` in your password manager. They're in neither the repo nor the backup, and without the restic password in `host.env` the backup can't be opened.

## Once a month

1. Update the system:

   ```bash
   sudo dnf upgrade --refresh
   ```

   If there was a new kernel, reboot:

   ```bash
   sudo reboot
   ```

2. Update Forgejo. This only brings fixes within the same version:

   ```bash
   cd ~/homeserver/forgejo
   ```

   ```bash
   docker compose pull
   ```

   ```bash
   docker compose up -d
   ```

3. Check `tank`. The last scrub finished without errors:

   ```bash
   sudo btrfs scrub status /tank
   ```

   Every counter is 0:

   ```bash
   sudo btrfs device stats /tank
   ```

   At least 10% is free:

   ```bash
   sudo btrfs filesystem usage /tank
   ```

4. Check each drive's health (not in the VM):

   ```bash
   sudo smartctl -A /dev/disk/by-id/<drive>
   ```

   `Reallocated_Sector_Ct` and `Current_Pending_Sector` shouldn't go up from month to month.

5. Check that last night's backup is there:

   ```bash
   sudo bash -c 'set -a; . /etc/homeserver/host.env; restic snapshots'
   ```

## Twice a year

- Restore a file from the backup. A backup only counts once a restore has worked:

  ```bash
  sudo bash -c 'set -a; . /etc/homeserver/host.env; restic restore latest --target /var/tmp/restore-test --include /tank/.backup/files/share/<file>'
  ```

- Remove devices you no longer use from the Tailscale admin console.

## Once a year

Upgrade to the new Fedora release, about a month after it comes out. First bring the current one up to date:

```bash
sudo dnf upgrade --refresh
```

Download the new release:

```bash
sudo dnf system-upgrade download --releasever=<new-version>
```

Reboot into the upgrade. It takes a while, then the server starts on the new release:

```bash
sudo dnf system-upgrade reboot
```

## Upgrade Forgejo to a new version

A new version comes out about every three months, and the old one stops getting fixes shortly after. Check [forgejo.org/releases](https://forgejo.org/releases/) once a month and upgrade when there's a new one.

1. Read the release notes.
2. Change the version in `forgejo/compose.yaml` in the repo, then commit and push.
3. On the server, take a snapshot first, so you can go back:

   ```bash
   sudo snapper -c appdata create --description "before Forgejo upgrade"
   ```

4. Get the new version from the repo:

   ```bash
   cd ~/homeserver
   ```

   ```bash
   git pull
   ```

5. Start Forgejo on it:

   ```bash
   cd forgejo
   ```

   ```bash
   docker compose pull
   ```

   ```bash
   docker compose up -d
   ```

If it goes wrong: [Forgejo broke after an update](troubleshooting.md#forgejo-broke-after-an-update).

## Add a drive

Connect it and find its name:

```bash
ls -l /dev/disk/by-id/
```

Add it:

```bash
sudo btrfs device add /dev/disk/by-id/<new-drive> /tank
```

Spread the existing files over all drives. This takes hours, but everything keeps working meanwhile:

```bash
sudo btrfs balance start --bg --full-balance /tank
```

Check how far it is:

```bash
sudo btrfs balance status /tank
```

When you go from two drives to three, also do this once the balance has finished. It keeps a third copy of the filesystem's own bookkeeping:

```bash
sudo btrfs balance start -mconvert=raid1c3 /tank
```
