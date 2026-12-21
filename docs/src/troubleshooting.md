# Troubleshooting

> [!NOTE]
> UNVERIFIED: these steps haven't been tried on a running server yet. Try them in the VM before you need them.

## Start here

Most problems show up in one of these. Did something fail to start?

```bash
systemctl --failed
```

Is the storage mounted? No output means no:

```bash
findmnt /tank
```

Is the system drive full?

```bash
df -h /
```

Is Forgejo running?

```bash
docker ps
```

Errors since the last boot:

```bash
sudo journalctl -b -p err
```

## I can't reach the server

1. Is Tailscale switched on, on the phone or PC you're using?
2. In the Tailscale admin console, is `nas` online?
   - **Yes:** the server is fine, so it's the service. See [Forgejo](#forgejo-doesnt-load) or [the network drive](#the-network-drive-doesnt-connect).
   - **No:** is the server on, and is its network cable in?
3. Still nothing: connect a screen and keyboard (in the VM, use the VMware window), log in, and restart Tailscale:

   ```bash
   sudo systemctl restart tailscaled
   ```

   ```bash
   tailscale status
   ```

   If it asks you to log in again, run `sudo tailscale up --ssh`.

SSH over the normal home network doesn't work on purpose; only Tailscale does.

## Tailscale says "device with nodekey … already exists"

`sudo tailscale up` says this when the machine still has the Tailscale identity from an earlier setup, for example after reverting a VMware snapshot or running the guide again. Log the old identity out:

```bash
sudo tailscale logout
```

In the Tailscale admin console (**Machines**), delete the old `nas` if it's still listed, so the new one gets the name `nas` and not `nas-1`. Then log in again:

```bash
sudo tailscale up --ssh
```

If it still says the same, delete the saved identity and start Tailscale again:

```bash
sudo systemctl stop tailscaled
```

```bash
sudo rm /var/lib/tailscale/tailscaled.state
```

```bash
sudo systemctl start tailscaled
```

```bash
sudo tailscale up --ssh
```

Then switch off key expiry on the new `nas` again. The server has a new Tailscale IP now, so update `TS_IP` for Forgejo too (see [Forgejo doesn't load](#forgejo-doesnt-load)).

## Forgejo and the network drive are both down

`tank` probably didn't mount. Docker waits for it on purpose, so Forgejo never starts on an empty folder. Check whether it's mounted, and which drives the server sees:

```bash
findmnt /tank
```

```bash
sudo btrfs filesystem show
```

- **A drive is missing:** check its cables and reboot. If it's still missing, [it died](#a-drive-died).
- **All drives are there:** mount it and start Docker again:

  ```bash
  sudo mount /tank
  ```

  ```bash
  sudo systemctl start docker
  ```

## A drive died

You need a new drive that's at least as big as the dead one. To find the dead one in the case, compare serial numbers: they're printed on the drives, and the names in `/dev/disk/by-id/` end with them.

1. Swap the drives with the server off, then start it. `tank` won't mount by itself now.
2. Mount it without the dead drive:

   ```bash
   sudo mount -o degraded LABEL=tank /tank
   ```

   If `LABEL=tank` isn't found, use the name of a working drive instead: `/dev/disk/by-id/<working-drive>`.

   Look up the number (`devid`) missing from the list:

   ```bash
   sudo btrfs filesystem show /tank
   ```

   And the new drive's name:

   ```bash
   ls -l /dev/disk/by-id/
   ```

3. Rebuild onto the new drive. This takes hours on a big drive:

   ```bash
   sudo btrfs replace start <missing-devid> /dev/disk/by-id/<new-drive> /tank
   ```

   Check how far it is:

   ```bash
   sudo btrfs replace status /tank
   ```

4. When it's finished, make sure everything has two copies again:

   ```bash
   sudo btrfs balance start -dconvert=raid1,soft -mconvert=raid1,soft /tank
   ```

   If you converted to `raid1c3` when you [added a third drive](maintenance.md#add-a-drive), write `-mconvert=raid1c3,soft` instead.

   Then start Docker:

   ```bash
   sudo systemctl start docker
   ```

5. Only if the new drive is bigger, switch on the extra space:

   ```bash
   sudo btrfs filesystem resize <devid>:max /tank
   ```

> [!CAUTION]
> Never put `degraded` in `/etc/fstab`. The server would then run on one copy without you noticing.

## A drive dropped out and came back

Usually a loose cable. Turn the server off, reseat the cables and start it. Then repair what the drive missed:

```bash
sudo btrfs scrub start -B /tank
```

And reset the error counters:

```bash
sudo btrfs device stats --reset /tank
```

If the errors come back with good cables, replace the drive.

## My phone got an alert

| Alert | What to do |
| --- | --- |
| `/tank is not mounted` | See [Forgejo and the network drive are both down](#forgejo-and-the-network-drive-are-both-down) |
| `btrfs errors` | `sudo btrfs device stats /tank` shows which drive. Then do the same as for [a drive that dropped out](#a-drive-dropped-out-and-came-back) |
| `SMART warning` | The drive is failing. Order a new one and replace it while it still works |
| `btrfs-scrub-tank.service failed` | `journalctl -u btrfs-scrub-tank` and `sudo btrfs scrub status /tank` |
| `tank-backup.service failed` | See [The backup failed](#the-backup-failed) |

To replace a drive that still works, connect the new one next to it, find the old one's `devid` with `sudo btrfs filesystem show /tank`, and run:

```bash
sudo btrfs replace start <old-devid> /dev/disk/by-id/<new-drive> /tank
```

## Forgejo doesn't load

```bash
cd ~/homeserver/forgejo
```

```bash
docker compose ps
```

```bash
docker compose logs --tail 50
```

- **It isn't running:** `docker compose up -d`, and read the error if there is one.
- **It's running but unreachable:** the server's Tailscale address may have changed. Compare the two, and if they differ, correct `TS_IP` in `.env` and run `docker compose up -d`:

  ```bash
  tailscale ip -4
  ```

  ```bash
  grep TS_IP .env
  ```

## Forgejo broke after an update

Go back to the snapshot from before the update. Pushed code isn't affected, but issues and settings changed since then are lost. Stop Forgejo:

```bash
cd ~/homeserver/forgejo
```

```bash
docker compose down
```

Find the number of the snapshot called "before Forgejo upgrade":

```bash
sudo snapper -c appdata list
```

Move the broken data aside and copy the snapshot back:

```bash
sudo mv /tank/appdata/forgejo /tank/appdata/forgejo.broken
```

```bash
sudo cp -a /tank/appdata/.snapshots/<number>/snapshot/forgejo /tank/appdata/forgejo
```

Put the old version back in `compose.yaml`, then run `docker compose up -d`. Delete `forgejo.broken` once everything works.

## The network drive doesn't connect

- **Can't find the server:** switch Tailscale on and use the full name, `nas.<tailnet>.ts.net`.
- **Wrong password:** it's the Samba password, not your login password. Set a new one with `sudo smbpasswd -a "$USER"`.
- **Connects, but "access denied":** the security labels may be wrong. Reset them:

  ```bash
  sudo restorecon -Rv /tank/files/share
  ```

- **Connects, but the folder "does not exist":** SELinux stops Samba on the way to the share. See which folder:

  ```bash
  sudo ausearch -m avc -ts recent -c smbd
  ```

  If it names `unlabeled_t`, label `tank` and its subvolumes (this doesn't go into subfolders, so it leaves `.snapshots` alone):

  ```bash
  sudo restorecon -v /tank /tank/git /tank/appdata /tank/files /tank/media /tank/downloads
  ```

- **Anything else:** `systemctl status smb` and `sudo journalctl -u smb -n 50`.

## "Permission denied", but the permissions look right

That's usually SELinux. See what it blocked:

```bash
sudo ausearch -m avc -ts recent
```

- **A file you copied into `/etc` or `/usr/local`:** `sudo restorecon -v <file>`.
- **A container's folder:** `docker compose up -d --force-recreate` in that stack's folder.

Don't turn SELinux off.

## I deleted a file

Snapshots are taken every hour. Find one from before you deleted it:

```bash
sudo snapper -c files list
```

Copy the file back:

```bash
sudo cp -a /tank/files/.snapshots/<number>/snapshot/share/<file> /tank/files/share/
```

If it's too old for the snapshots, get it from the backup, as in [Twice a year](maintenance.md#twice-a-year).

## The disk is full

**`/tank`:** delete what you don't need from `downloads` and `media` first; that frees space right away. Files deleted from `git`, `appdata` or `files` only free space once their snapshots are gone. See how full it is:

```bash
sudo btrfs filesystem usage /tank
```

List the snapshots, then delete old ones by number:

```bash
sudo snapper -c files list
```

```bash
sudo snapper -c files delete <number>
```

If there's still no space after deleting, tidy up half-empty blocks:

```bash
sudo btrfs balance start -dusage=20 /tank
```

**The system drive (`/`):** clear unused Docker images:

```bash
docker image prune -a
```

Old logs:

```bash
sudo journalctl --vacuum-size=500M
```

And downloaded packages:

```bash
sudo dnf clean all
```

## The backup failed

```bash
sudo journalctl -u tank-backup -n 50
```

- **Network or login error:** check the internet connection and the restic lines in `/etc/homeserver/host.env`.
- **"repository is already locked":** an earlier run was cut off. Make sure no backup is running, then unlock it:

  ```bash
  sudo bash -c 'set -a; . /etc/homeserver/host.env; restic unlock'
  ```

Then try again with `sudo systemctl start tank-backup`.

## My phone gets no alerts

Send a test:

```bash
sudo systemctl start notify-failure@test.service
```

If nothing arrives, check that `NTFY_TOPIC` in `/etc/homeserver/host.env` is the topic you follow in the ntfy app, and that the app may show notifications.

## The system drive died

Your data on `tank` is fine. Install a new drive and follow the setup guide again, with these differences:

- Don't create `tank` again: skip `mkfs.btrfs` and the subvolumes. Only create the `/tank` folder, then mount it.
- Fill in `host.env` and `forgejo/.env` from your password manager, with the same values as before.
- Skip creating the Forgejo admin account; it's still in the database.
- Snapper stops if a `.snapshots` folder already exists. Before setting it up, rename the old ones:

  ```bash
  for c in git appdata files; do sudo mv "/tank/$c/.snapshots" "/tank/$c/.snapshots-old"; done
  ```

> [!CAUTION]
> `mkfs.btrfs` erases the drives. Never run it on drives that hold your data.
