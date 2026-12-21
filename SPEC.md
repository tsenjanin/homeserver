# Home server concept

Dec 16, 2026 · @Tomislav

## Goal and ground rules

One always-on box that hosts git repos, file storage and downloads, is reachable only over Tailscale, and needs about an hour of attention a month.

- **Boring beats clever.** Fedora Server, Docker Compose, btrfs raid1. No Kubernetes, no hypervisor layer, no auto-updating containers.
- **The repo is the server.** Compose files, host configs and setup notes live in one Git repo. Rebuilding = install Fedora Server, clone the repo, attach the data drives, start the stacks.
- **Nothing faces the internet.** No port forwarding, no public domain. Every service is reached over the tailnet.
- **A service earns its place.** Add one only when it will actually be used; each one is more to update and back up.
- **Mirrors are not backups.** Anything that can’t be lost also exists off the box.

## Phases

The same repo carries through all three phases; only the hardware and the storage change.

1. **VM on the main PC.** Fedora Server VM with Tailscale, Docker Compose and Forgejo. Throwaway: the point is learning the stack and building the repo.
2. **Spare laptop.** Same repo on real hardware, running 24/7 on wired Ethernet. Storage is the existing 2-bay USB enclosure with the manual mirroring already in use. Treat data here as test data: multi-drive btrfs over USB bridges is unreliable, so the real data pool waits for phase 3.
3. **Full tower.** Once there is space. Internal enterprise HDDs in one btrfs raid1 filesystem, an HBA when the motherboard runs out of SATA ports. Moving = install Fedora Server, clone the repo, create the filesystem, copy data over, `docker compose up -d` per stack.

## Tower hardware
<!-- ANCHOR: hardware -->

Choose the case for its drive bays and airflow first; the rest is ordinary used-desktop parts.

| Part | What to get | Why |
| --- | --- | --- |
| Case | 6–8+ 3.5" bays with front fans blowing over the drives | Enterprise drives run hot and need direct airflow |
| PSU | Quality 450–650 W unit with plenty of native SATA power connectors | Each 3.5" drive pulls roughly 2 A on 12 V while spinning up |
| SATA power | Extra modular PSU cables, or crimped splitters only | Molded Molex-to-SATA splitters can short and melt |
| Extra SATA ports | LSI SAS HBA flashed to IT mode (9207-8i or 9300-8i) with breakout cables, 8 drives per card; an ASM1166 card is fine for a few extra ports | Port-multiplier cards drop drives under load; avoid them |
| Data drives | Used or refurbished enterprise SATA drives (Seagate Exos, WD Ultrastar), preferably all the same size, added one at a time as needed | Same-size drives use every byte and balance evenly in btrfs raid1; SAS drives only work on a SAS HBA, not motherboard ports |
| Boot drive | Small SATA or NVMe SSD, separate from the data drives | Reinstalling the OS never touches the pool |
| RAM | 16 GB is plenty; ECC is nice, not required | btrfs uses the normal page cache; extra RAM only speeds up reads |

The LSI cards run hot and expect server airflow: point a case fan at the heatsink. Some enterprise drives won’t spin up on desktop PSUs because of the 3.3 V power-disable pin; a strip of Kapton tape over the first three pins of the power connector fixes it.

Burn in every used drive before it holds data. It takes a day or more per large drive:

```bash
sudo smartctl -a /dev/sdX
sudo smartctl -t long /dev/sdX
sudo badblocks -b 4096 -wsv /dev/sdX
```

Check power-on hours and reallocated or pending sectors before and after. `badblocks -w` erases the drive. Enterprise drives are also audibly loud when seeking, which matters if the tower ends up in a bedroom.

<!-- ANCHOR_END: hardware -->

## Base system

Fedora Server (45 is the current release), installed on the boot SSD. Server rather than Workstation: it boots without a desktop, ships Cockpit enabled at `https://nas:9090`, and its firewall starts with only SSH and Cockpit open.

- **Disk layout:** the installer puts root on XFS over LVM and caps it at 15 GiB. Docker images outgrow that, so give root the whole SSD in the installer, or grow it later with `sudo lvextend -r -l +100%FREE <root LV>`. Leave the data drives out of the installer.
- **Updates:** `dnf5-plugin-automatic` installs security updates daily; everything else by hand once a month.
- **Release upgrades:** each Fedora release gets roughly 13 months of updates, so upgrade once a year (see Routine maintenance).
- **Docker:** Docker’s official Fedora repository with the Compose plugin.
- **Tailscale:** `sudo tailscale up --ssh`, machine name `nas`, key expiry disabled for this machine in the admin console.
- **Firewall:** firewalld. Trust `tailscale0`, then remove SSH and Cockpit from the LAN zone once remote access works. Docker bypasses firewalld for published ports, so every port is also bound to the Tailscale IP (see Services).
- **SELinux:** stays enforcing. Container volumes get a label suffix instead (see Services); Cockpit’s SELinux page shows anything that was blocked.

```ini
# /etc/dnf/automatic.conf
[commands]
upgrade_type = security
apply_updates = True
reboot = never
```

```bash
sudo dnf install dnf5-plugin-automatic
sudo systemctl enable --now dnf5-automatic.timer

sudo firewall-cmd --permanent --zone=trusted --add-interface=tailscale0
sudo firewall-cmd --permanent --zone="$(firewall-cmd --get-default-zone)" --remove-service=ssh --remove-service=cockpit
sudo firewall-cmd --reload
```

**Boot order:** Docker must start only after Tailscale has its IP and after `/tank` is mounted. The sysctl lets Docker bind to the Tailscale IP before it exists. The drop-in keeps Docker stopped if the data drives fail to mount, instead of letting Forgejo start on an empty folder and look like a fresh install.

```bash
echo 'net.ipv4.ip_nonlocal_bind = 1' | sudo tee /etc/sysctl.d/99-homeserver.conf
sudo sysctl --system
```

```ini
# /etc/systemd/system/docker.service.d/override.conf
[Unit]
RequiresMountsFor=/tank
```

**Laptop phase only:** stop the lid from suspending the machine, and set a battery charge limit if the firmware supports one.

```ini
# /etc/systemd/logind.conf.d/lid.conf
[Login]
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
```

## Storage layout

One btrfs filesystem, `tank`, spread across all data drives with two copies of every block (`raid1`). It starts with two drives and grows one drive at a time; same-size drives are preferred because they use every byte and balance evenly.

- **Drive-size rule:** usable space is half the total, as long as no single drive is bigger than all the others combined. 8 + 8 TB gives 8 TB; 8 + 8 + 16 TB gives 16 TB; 8 + 8 + 24 TB gives 16 TB and leaves 8 TB of the 24 TB drive unused.
- **Failure tolerance:** exactly one drive, however many there are. A second failure before the rebuild finishes loses data; the offsite backup covers that.
- **Metadata:** two copies (`raid1`) with two drives, three copies (`raid1c3`) from the third drive on.
- **Subvolumes:** `git`, `appdata`, `files`, `media`, `downloads`, created inside `/tank` so they show up as ordinary folders.
- **Free space:** check with `btrfs filesystem usage /tank`, not `df`, and keep about 10% free.

```bash
sudo mkfs.btrfs -L tank -d raid1 -m raid1 /dev/disk/by-id/ata-DRIVE_A /dev/disk/by-id/ata-DRIVE_B
sudo mkdir /tank
sudo mount LABEL=tank /tank
for sub in git appdata files media downloads; do sudo btrfs subvolume create "/tank/$sub"; done
```

```
# /etc/fstab
LABEL=tank  /tank  btrfs  compress=zstd:1,noatime,nofail,x-systemd.device-timeout=30s  0 0
```

Always use `/dev/disk/by-id/` paths when adding or replacing drives; `/dev/sdX` names can change between boots. `nofail` lets the server boot and stay reachable over Tailscale even if the filesystem can’t mount; Docker then stays stopped because of `RequiresMountsFor`.

### Snapshots

snapper keeps 24 hourly, 30 daily and 6 monthly snapshots of `git`, `appdata` and `files`. `media` and `downloads` get none. Snapshots appear under each subvolume’s `.snapshots` folder; restoring a file means copying it back out.

```bash
sudo dnf install snapper
sudo snapper -c git create-config /tank/git
sudo snapper -c git set-config TIMELINE_LIMIT_HOURLY=24 TIMELINE_LIMIT_DAILY=30 TIMELINE_LIMIT_WEEKLY=0 TIMELINE_LIMIT_MONTHLY=6 TIMELINE_LIMIT_YEARLY=0
sudo systemctl enable --now snapper-timeline.timer snapper-cleanup.timer
```

Repeat the two `snapper -c` lines for `appdata` and `files`.

### Automatic checks

Fedora doesn’t schedule btrfs scrubs or report drive errors by itself, so two timers from the repo’s `host/systemd/` folder handle it:

- **Monthly scrub:** reads every block and repairs a bad copy from the good one.
- **Daily health check:** pushes a phone notification through ntfy if btrfs or SMART reports a problem.

```ini
# btrfs-scrub-tank.service
[Unit]
Description=Btrfs scrub on /tank

[Service]
Type=oneshot
ExecStart=/usr/bin/btrfs scrub start -B /tank

# btrfs-scrub-tank.timer
[Timer]
OnCalendar=monthly
RandomizedDelaySec=1d
Persistent=true

[Install]
WantedBy=timers.target
```

```bash
#!/usr/bin/env bash
# tank-health.sh: run daily by tank-health.timer, NTFY_TOPIC comes from an EnvironmentFile
notify() { curl -s -d "$1" "https://ntfy.sh/${NTFY_TOPIC}" > /dev/null; }

btrfs device stats --check /tank > /dev/null || notify "nas: btrfs errors, run 'btrfs device stats /tank'"

for disk in /dev/disk/by-id/ata-*; do
  [[ $disk == *-part* ]] && continue
  smartctl -H "$disk" > /dev/null || notify "nas: SMART warning on $disk"
done
```

### Balancing

A balance rewrites data so it’s spread evenly across the drives. It runs in the background while everything keeps working, but takes many hours on large drives.

| When | What to run |
| --- | --- |
| After adding a drive | Full balance, so existing data moves onto the new drive too |
| Third drive added | Convert metadata to three copies |
| After removing a drive | Nothing extra: `btrfs device remove` moves the data off by itself |
| Unallocated space on any drive below \~5% | Light balance that only repacks mostly-empty chunks |
| Otherwise | Nothing: no scheduled full balances |

```bash
sudo btrfs device add /dev/disk/by-id/ata-NEW_DRIVE /tank
sudo btrfs balance start --bg --full-balance /tank
sudo btrfs balance status /tank

sudo btrfs balance start -mconvert=raid1c3 /tank

sudo btrfs balance start -dusage=20 /tank
```

### Replacing a dead drive

While the server is still running, replace the drive in place. After a reboot with a dead drive, `tank` won’t mount by itself: mount it degraded by hand, replace the drive, clean up any single-copy data written meanwhile, then start Docker.

```bash
sudo mount -o degraded LABEL=tank /tank
sudo btrfs filesystem show /tank
sudo btrfs replace start <missing-devid> /dev/disk/by-id/ata-NEW_DRIVE /tank
sudo btrfs balance start -dconvert=raid1,soft -mconvert=raid1,soft /tank
sudo systemctl start docker
```

Use `raid1c3` in the `-mconvert` part once there are three or more drives. If the new drive is bigger than the old one, `sudo btrfs filesystem resize <devid>:max /tank` makes the extra space usable. Never put `degraded` in fstab.

## Services and how they are exposed

Start with Forgejo and file shares; add the rest only when there’s a real use for it.

| Service | Purpose | Runs as | Reached at |
| --- | --- | --- | --- |
| Forgejo | Git hosting, push-mirrors repos to Bitbucket or Azure Repos | `codeberg.org/forgejo/forgejo:17.0-rootless`, always the latest release | `nas:3000`, SSH on `nas:2222` |
| Samba | File shares mounted on laptop and phone | Host package (`dnf install samba`) | `nas:445` |
| qBittorrent + gluetun | Downloads, routed through a VPN provider with a kill switch | `lscr.io/linuxserver/qbittorrent`, `qmcgaw/gluetun` | `nas:8080` |
| Jellyfin (later) | Playing the media library | `jellyfin/jellyfin` | `nas:8096` |

Rules for every stack:

- Every published port is bound to the Tailscale IP, kept in each stack’s `.env` as `TS_IP`.
- Pin the minor version tag (`17.0`), never `:latest`. Update by hand during monthly maintenance.
- Containers run as a normal user (`USER_UID`/`USER_GID` or `PUID`/`PGID`), never root.
- Data lives under `/tank`, never inside the stack folder.
- Every volume gets an SELinux label: `:Z` for a folder only that container uses, `:z` for one several containers share (the downloads folder that qBittorrent and Jellyfin both read). Never label system folders like `/home` or `/etc`.

```yaml
ports:
  - "${TS_IP}:3000:3000"
  - "${TS_IP}:2222:2222"
volumes:
  - /tank/appdata/forgejo:/var/lib/gitea:Z
  - /tank/git/forgejo:/var/lib/gitea/git:Z
```

Forgejo’s `ROOT_URL` and `SSH_DOMAIN` are set to the MagicDNS name (`nas.<tailnet>.ts.net`) so clone URLs work from every device. The rootless image runs everything as one user, with Forgejo’s own SSH server on 2222, so it doesn’t collide with the host’s SSH on 22. Settings and the database go in `appdata`, repositories in the `git` subvolume; the paths inside the image still say `gitea`.

Samba’s share folders need their own SELinux type, and should not also be mounted into containers, or the two labels fight:

```bash
sudo semanage fcontext -a -t samba_share_t "/tank/files(/.*)?"
sudo restorecon -R /tank/files
```

## Repo layout

One folder per stack, so each one can be updated or restarted on its own; everything the host itself needs lives under `host/`. The documentation, including the step-by-step guides, is an mdBook in `docs/`.

```
homeserver/
├── README.md
├── .gitignore
├── docs/
│   ├── book.toml
│   ├── assets/
│   └── src/
├── host/
│   ├── fstab.tank
│   ├── dnf/automatic.conf
│   ├── sysctl.d/99-homeserver.conf
│   ├── docker.service.d/override.conf
│   ├── logind.conf.d/lid.conf
│   ├── systemd/
│   │   ├── btrfs-scrub-tank.service
│   │   ├── btrfs-scrub-tank.timer
│   │   ├── tank-health.service
│   │   ├── tank-health.timer
│   │   ├── tank-backup.service
│   │   └── tank-backup.timer
│   ├── bin/
│   │   ├── tank-health.sh
│   │   └── tank-backup.sh
│   ├── smb.conf
│   └── .env.example
├── forgejo/
│   ├── compose.yaml
│   └── .env.example
└── downloads/
    ├── compose.yaml
    └── .env.example
```

- Real `.env` files hold secrets (the VPN’s WireGuard key, Forgejo’s secrets, the ntfy topic, restic’s password) and are gitignored; `.env.example` shows which variables exist.
- The repo itself lives on Bitbucket or Azure Repos, not only on the server, since it’s what you need to rebuild the server.
- The README holds the install steps in order, so a rebuild is following a list rather than remembering.

## Backups

raid1 covers one dead drive; backups cover everything else: deleted files, a bad update, ransomware, a second drive failure, or the whole box dying.

| Data | Copies | How |
| --- | --- | --- |
| Git repos | Forgejo, every laptop clone, a push mirror on Bitbucket or Azure Repos | Forgejo push mirrors, automatic |
| `appdata` (Forgejo database, configs) | snapper snapshots plus a nightly offsite copy | restic to Backblaze B2 or a Hetzner Storage Box, run by `tank-backup.timer` |
| `files` (documents, photos) | snapper snapshots, nightly offsite copy, occasional cold copy | restic as above, plus the USB enclosure kept unplugged |
| `media`, `downloads` | None | Can be downloaded again |

The nightly job backs up read-only snapshots rather than the live folders, so the Forgejo database is captured in a consistent state. Old backups are thinned out in the same run.

```bash
#!/usr/bin/env bash
# tank-backup.sh: RESTIC_REPOSITORY and RESTIC_PASSWORD come from an EnvironmentFile
set -euo pipefail
subs=(git appdata files)

# Snapshot, back up, then remove the temporary snapshots
mkdir -p /tank/.backup
for s in "${subs[@]}"; do
  [[ -d /tank/.backup/$s ]] && btrfs subvolume delete "/tank/.backup/$s"
  btrfs subvolume snapshot -r "/tank/$s" "/tank/.backup/$s"
done
restic backup /tank/.backup
for s in "${subs[@]}"; do btrfs subvolume delete "/tank/.backup/$s"; done

restic forget --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune
```

A backup counts only once a restore has worked: test one twice a year.

## Routine maintenance

About 30 minutes once a month. Security updates, scrubs, snapshots, health checks and backups already run on their own; this is the check that they did.

1. `sudo dnf upgrade --refresh`, then reboot if the kernel changed.
2. In each stack folder: `docker compose pull && docker compose up -d`. Forgejo brings out a new version about every three months (17.0 to 18.0), and the old one stops getting fixes soon after, so move to each one. Read the release notes first: Forgejo migrates its database on first start, so take a snapshot before updating.
3. `sudo btrfs scrub status /tank` and `sudo btrfs device stats /tank`: last scrub finished, all error counters zero.
4. `sudo btrfs filesystem usage /tank`: at least 10% free, and unallocated space on every drive above \~5% (otherwise run the light balance from Storage layout).
5. `sudo smartctl -A /dev/sdX` per drive: reallocated and pending sector counts not climbing.
6. `restic snapshots`: last night’s backup exists.

When a drive is added or replaced: follow Balancing and Replacing a dead drive in Storage layout.

Once a year, about a month after a new Fedora release so Docker’s and Tailscale’s repositories have caught up:

```bash
sudo dnf upgrade --refresh
sudo dnf system-upgrade download --releasever=<next release>
sudo dnf offline reboot
```

Twice a year: test a restore, and remove old devices from the Tailscale admin console.

## Hardening checklist

- [ ] No ports forwarded on the router
- [ ] firewalld: `tailscale0` in the trusted zone; SSH and Cockpit removed from the LAN zone
- [ ] Every Docker port bound to `TS_IP`; `sudo ss -tlnp` shows nothing on `0.0.0.0` except what’s intended
- [ ] SELinux enforcing (`getenforce`); volumes labelled with `:Z` or `:z` instead of turning it off
- [ ] SSH: key-only or Tailscale SSH, root login disabled
- [ ] Tailscale ACL: only my devices reach `nas`, and the phone only the ports it needs
- [ ] Key expiry disabled for `nas` only, not for laptops or the phone
- [ ] Containers run as a non-root user
- [ ] Secrets only in gitignored `.env` files
- [ ] `dnf5-automatic.timer` active for security updates
- [ ] ntfy topic name long and random, since anyone who knows it can read the alerts

## Tested in throwaway containers

Each entry records the date, what was tested (image and exact version, or the config option), how it was tested, and the result, newest first. Only results from throwaway test containers or upstream docs and source go here; nothing tested on the server itself.

**2026-12-21: Forgejo `codeberg.org/forgejo/forgejo:17.0-rootless` (Forgejo 17.0.4).** Ran `forgejo/compose.yaml` as project `claude-test-forgejo` with an override that swapped `/tank` for scratch folders and published only on `127.0.0.1:13000/12222`.
- Upstream (2026-12-21): current release 17.0.4, supported until 2027-01-28; LTS 15.0.14, until 2027-07-15. Tags `17.0-rootless`, `17-rootless` and `17.0.4-rootless` exist. Gitea 1.22 is the last version Forgejo can upgrade in place, so Gitea 28.4 data can't be carried over.
- Starts; every process (`dumb-init`, `gitea`) runs as the `user:` UID; `cap_drop: ALL` and `no-new-privileges` don't get in its way. The built-in SSH server listens on 2222 (log line `SSH server started on :2222`).
- Unlike Gitea's rootless image there's no `/etc/gitea`: `FORGEJO__*` environment variables are written into `/var/lib/gitea/custom/conf/app.ini`, inside the data mount. Repositories go to `/var/lib/gitea/git/repositories` and LFS to `/var/lib/gitea/git/lfs`, both on the `git` mount. SQLite is at `/var/lib/gitea/data/gitea.db`. Internal paths and the process name still say `gitea`.
- `forgejo` is a link to the `gitea` command in the image. `forgejo generate secret SECRET_KEY` prints a 43-character secret. `forgejo admin user create --admin --random-password` works.
- Not tested: SELinux labels (none in the container), and a push over HTTP or SSH.

**2026-12-18: mdBook 0.5.4 with Mermaid 12.4.1 (`fedora:45` container, `cargo install mdbook --locked`).** Built `docs/` from a copy of the repo without the `.env.example` files and opened the pages in headless Chromium.
- The build has no errors or warnings, and no page has a broken internal link. Every included file resolves.
- Diagrams render, also in a dark theme, and redraw when the theme is switched.
- `mdbook serve` rebuilds when a file in `host/` changes (`extra-watch-dirs`). `SPEC.md` isn't in a watched folder.
- Commands in the maintenance and troubleshooting chapters: the btrfs-progs 7.1, snapper, restic and `dnf system-upgrade` options exist, and the restic restore command restores a file. The procedures themselves (dead drive, rollback, reinstall) need a real btrfs filesystem and are marked `UNVERIFIED`.
- Not tested: Firefox, the browser's print dialog, and how GitHub renders the guide chapters.

**2026-12-17: Samba 4.25.3 with `host/smb.conf` (`fedora:45` container).** `testparm -s` loads the file with no errors; `smbd` starts with it and listens only on 445 (IPv4 and IPv6). Samba 4.25 renamed `smb ports` to `server smb transports`. `workgroup = WORKGROUP`, `map to guest = never` and `directory mask = 0755` are the defaults, so they're left out. The systemd unit is `smb.service`; `nmb.service` isn't needed with NetBIOS disabled. Not tested: client connections and the `samba_share_t` label (no SELinux in the container); both are checked in the VM guide (`docs/src/vm/`).

**2026-12-17: Gitea `docker.gitea.com/gitea:28.4-rootless` (Gitea 28.4.0).** Ran `gitea/compose.yaml` as project `claude-test-gitea` with an override that swapped `/tank` for scratch folders and published only on `127.0.0.1:13000/12222`.
- Starts; every process (`dumb-init`, `gitea`) runs as `1000:1000`; `cap_drop: ALL` and `no-new-privileges` don't get in its way.
- The built-in SSH server listens on 2222 inside the container.
- `GITEA__*` environment variables are written into `/etc/gitea/app.ini`. Repositories go to `/var/lib/gitea/git/repositories` and LFS to `/var/lib/gitea/git/lfs`, both on the `git` mount. SQLite is at `/var/lib/gitea/data/gitea.db`.
- Gitea generates `INTERNAL_TOKEN` and `JWT_SECRET` itself; `SECRET_KEY` comes from `.env`. `gitea generate secret SECRET_KEY` prints a 64-character secret. `gitea admin user create --admin` works.
- Compose refuses to start while a required `.env` variable is missing.
- The nested `git` mount leaves an empty root-owned `git` folder inside `data`; harmless.
- Not tested here: HTTP and SSH access from outside the container (`curl` and `ssh` are denied on the test machine), and the SELinux relabel (the test machine's Docker runs with SELinux off). Both are checked in the VM guide (`docs/src/vm/`).

**2026-12-17: Fedora 45 packages and configs (`fedora:45` container).**
- `dnf5-plugin-automatic` 5.4.10: defaults in `/usr/share/dnf5/dnf5-plugins/automatic.conf`, overrides in `/etc/dnf/automatic.conf`. Keys `upgrade_type`, `apply_updates` and `reboot` exist under `[commands]`. Timer: `dnf5-automatic.timer`.
- snapper 0.13.0: config keys `TIMELINE_CREATE`, `TIMELINE_CLEANUP` and `TIMELINE_LIMIT_{HOURLY,DAILY,WEEKLY,MONTHLY,QUARTERLY,YEARLY}`. `QUARTERLY` is new and defaults to 0. Timers: `snapper-timeline.timer` (hourly) and `snapper-cleanup.timer`.
- btrfs-progs 7.1: `btrfs device stats --check` returns non-zero if any counter isn't zero.
- `dnf config-manager addrepo --from-repofile=…` works on dnf5 for both the Docker and Tailscale repos. Tailscale's site still shows the dnf4 `--add-repo` form. Fedora 45 packages exist: docker-ce 29.10.2, docker-compose-plugin 5.8.1, containerd.io 2.4.3, tailscale 1.102.5. docker-ce requires `container-selinux`.
- Package names confirmed: `restic` (0.19.1), `smartmontools` (7.5), `policycoreutils-python-utils`.
- `shellcheck` 0.11 reports nothing on `host/bin/*.sh`; `systemd-analyze verify` reports nothing on `host/systemd/*`.

**2026-12-17: from upstream docs and the test machine.**
- Docker CE 29.10.2 on Fedora 45 runs containers without SELinux support unless `daemon.json` sets `"selinux-enabled": true` (default `false`; `docker info` lists no `selinux`). It logs to `json-file` without rotation by default.
- systemd: `RequiresMountsFor=` adds `Requires=` and `After=` on the mount units for the path.
- restic reads `RESTIC_REPOSITORY`, `RESTIC_PASSWORD`, `RESTIC_CACHE_DIR`, `B2_ACCOUNT_ID` and `B2_ACCOUNT_KEY` from the environment.
- Gitea dropped the `1.` prefix: 1.27.3 was followed by 28.0.0 on 2026-09-30; the current release is 28.4.0. Docker tags: `28.4`, `28.4-rootless`.
- `/sys/fs/btrfs/<fsid>/devices/` lists a btrfs filesystem's member devices; entries are partitions when btrfs sits on a partition.
