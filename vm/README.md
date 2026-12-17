# Phase 1: the home server in a VMware Workstation VM

A throwaway Fedora Server VM that runs the whole concept: `tank` (btrfs raid1 on two virtual disks), snapshots, health checks, Gitea, a network drive, and access to all of it from your PC and phone over Tailscale only. Follow it top to bottom. It takes an afternoon.

**What you need**

- VMware Workstation, installed.
- The Fedora Server 45 DVD ISO (x86_64).
- A Tailscale account, and the Tailscale app on your phone and on the PC you work from.
- The ntfy app on your phone.
- Access to this repo on GitHub. Commit and push the repo before you start; the VM clones it.

**How to read the commands:** every command runs in a terminal on the VM unless it says otherwise. From step 4 on, run them from the repo folder `~/homeserver`. Lines like `<your-user>` are placeholders: replace them, including the angle brackets.

**VMware snapshots:** take one (VM › Snapshot › Take Snapshot) before each step marked 📸. If a step goes wrong, revert and try again.

---

## 1. Create the VM

In VMware Workstation: **File › New Virtual Machine › Custom (advanced)**, then:

| Setting | Value |
| --- | --- |
| Hardware compatibility | Default |
| Installer disc image (ISO) | The Fedora Server 45 ISO |
| Guest operating system | Linux, **Fedora 64-bit** (or *Other Linux 6.x kernel 64-bit* if Fedora isn't listed) |
| Name | `nas` |
| Firmware | UEFI |
| Processors | 2 |
| Memory | 4 GB |
| Network | NAT |
| Disk | Create a new virtual disk, default type, **40 GB**, store as a single file |

Don't add the data disks yet: they come in step 7, after the installer, so it can't touch them (like leaving the real data drives unplugged during install).

## 2. Install Fedora Server

Power on the VM and choose **Install Fedora 45**. In the installer:

1. Language, keyboard and time zone: yours.
2. **Installation destination:** the single 40 GB disk, automatic partitioning.
3. **Root account:** leave disabled.
4. **User:** create your user and tick **Add administrative privileges** (wheel group).
5. **Network & host name:** host name `nas`.
6. Begin installation, then reboot when it finishes.

If the installer screens look different, the choices are the same: one disk, automatic layout, an admin user, host name `nas`.

## 3. Log in over SSH from your PC

The VMware console can't paste text into a text-only system, so work over SSH from here on.

1. Log in on the VMware console and find the VM's address (the `inet` line under the `ens…` interface, e.g. `192.168.x.y`):

   ```bash
   ip -4 addr show
   ```

2. On your PC (Windows PowerShell, macOS or Linux terminal):

   ```bash
   ssh <your-user>@<vm-ip>
   ```

Alternative: Cockpit's web terminal at `https://<vm-ip>:9090` in your PC's browser (accept the certificate warning).

📸 Take a VMware snapshot: *fresh install*.

## 4. Base system

Update, then reboot into the new kernel:

```bash
sudo dnf upgrade --refresh -y
sudo reboot
```

Log back in. The installer caps root at 15 GiB; give it the whole disk:

```bash
sudo lvextend -r -l +100%FREE "$(findmnt -no SOURCE /)"
df -h /
```

`df` should now show about 38 GB. Install the VMware guest tools and the tools the server uses:

```bash
sudo dnf install -y open-vm-tools git btrfs-progs smartmontools snapper restic policycoreutils-python-utils dnf5-plugin-automatic
sudo systemctl enable --now vmtoolsd
```

Get the repo. The VM uses a read-only deploy key for GitHub:

```bash
ssh-keygen -t ed25519 -C nas-vm -f ~/.ssh/id_ed25519 -N ""
cat ~/.ssh/id_ed25519.pub
```

On GitHub, open the repo's **Settings › Deploy keys › Add deploy key**, paste the key, leave write access off. Then:

```bash
git clone git@github.com:tsenjanin/homeserver.git ~/homeserver
cd ~/homeserver
```

The first connection asks you to trust GitHub's host key; compare it with the fingerprints in GitHub's docs ("GitHub's SSH key fingerprints") before typing `yes`.

**Automatic security updates** (daily, never reboots by itself):

```bash
sudo install -m 644 host/dnf/automatic.conf /etc/dnf/automatic.conf
sudo systemctl enable --now dnf5-automatic.timer
```

**sysctl**, which lets Docker bind to the Tailscale IP before Tailscale is up at boot:

```bash
sudo install -m 644 host/sysctl.d/99-homeserver.conf /etc/sysctl.d/99-homeserver.conf
sudo sysctl --system | grep nonlocal
```

Always copy files into place with `install` or `cp`, never `mv`: a moved file keeps its home-folder SELinux label and the service reading it gets blocked.

## 5. Tailscale

```bash
sudo dnf config-manager addrepo --from-repofile=https://pkgs.tailscale.com/stable/fedora/tailscale.repo
sudo dnf install -y tailscale
sudo systemctl enable --now tailscaled
sudo tailscale up --ssh
```

Open the link it prints in your PC's browser and log in. Then in the Tailscale admin console (**Machines**), on `nas`: **⋯ › Disable key expiry**.

Note the two values Gitea needs later:

```bash
tailscale ip -4
tailscale status --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["Self"]["DNSName"].rstrip("."))'
```

The first is the Tailscale IP (`100.x.y.z`), the second the MagicDNS name (`nas.<tailnet>.ts.net`).

Install Tailscale on your PC too and log in with the same account. Check that the PC reaches the VM over the tailnet:

```bash
# on the PC
ssh <your-user>@nas
```

The first Tailscale SSH connection may ask you to confirm in the browser. Trust the tailnet interface in the firewall:

```bash
sudo firewall-cmd --permanent --zone=trusted --add-interface=tailscale0
sudo firewall-cmd --reload
```

The LAN side stays open until step 12, so you can't lock yourself out half-way.

## 6. Docker

```bash
sudo dnf config-manager addrepo --from-repofile=https://download.docker.com/linux/fedora/docker-ce.repo
sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo install -m 644 -D host/docker/daemon.json /etc/docker/daemon.json
sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"
```

`daemon.json` turns on Docker's SELinux support (off by default in Docker's own packages, which makes the `:Z` volume labels do nothing) and sends container logs to the journal, which rotates them. Log out and back in so the `docker` group applies, then check:

```bash
docker info --format '{{.SecurityOptions}}'
```

The output must include `name=selinux`. If it doesn't, stop here and note it in the handoff.

## 7. Data disks and `tank`

📸 Take a VMware snapshot: *before tank*.

Shut the VM down (`sudo poweroff`). In **VM › Settings › Add › Hard Disk**: type **SATA**, create a new virtual disk, **20 GB**, single file. Do it twice, then power the VM on and log back in.

Find the two new disks. `lsblk` shows them as the 20G disks without partitions; `/dev/disk/by-id/` gives their stable names:

```bash
lsblk -d -o NAME,SIZE,MODEL
ls -l /dev/disk/by-id/ | grep -v -e part -e dm-
```

Pick the two by-id names that point to the 20 GB disks (expected to look like `ata-VMware_Virtual_SATA_Hard_Drive_…`). If no by-id names point to them, shut down, add the line `disk.EnableUUID = "TRUE"` to the VM's `.vmx` file on the PC, and boot again. Then:

```bash
DISK_A=/dev/disk/by-id/<first-disk>
DISK_B=/dev/disk/by-id/<second-disk>
sudo mkfs.btrfs -L tank -d raid1 -m raid1 "$DISK_A" "$DISK_B"
sudo mkdir /tank
sudo mount LABEL=tank /tank
for sub in git appdata files media downloads; do sudo btrfs subvolume create "/tank/$sub"; done
```

Mount it at every boot, and test the fstab line by remounting through it:

```bash
cat host/fstab.tank | sudo tee -a /etc/fstab
sudo systemctl daemon-reload
sudo umount /tank && sudo mount /tank
findmnt /tank
sudo btrfs filesystem usage /tank
```

`usage` should show `Data,RAID1` and `Metadata,RAID1`. Now make Docker wait for `tank`:

```bash
sudo install -m 644 -D host/docker.service.d/override.conf /etc/systemd/system/docker.service.d/override.conf
sudo systemctl daemon-reload
sudo systemctl restart docker
systemctl show docker -p Requires | grep -o tank.mount
```

## 8. Snapshots, checks and phone alerts

**Snapper:** 24 hourly, 30 daily and 6 monthly snapshots of `git`, `appdata` and `files`:

```bash
for c in git appdata files; do
  sudo snapper -c "$c" create-config "/tank/$c"
  sudo snapper -c "$c" set-config TIMELINE_LIMIT_HOURLY=24 TIMELINE_LIMIT_DAILY=30 TIMELINE_LIMIT_WEEKLY=0 TIMELINE_LIMIT_MONTHLY=6 TIMELINE_LIMIT_QUARTERLY=0 TIMELINE_LIMIT_YEARLY=0
done
sudo systemctl enable --now snapper-timeline.timer snapper-cleanup.timer
sudo snapper list-configs
```

**ntfy:** make a topic name, then subscribe to it in the ntfy app on your phone (server `ntfy.sh`):

```bash
echo "nas-$(openssl rand -hex 16)"
```

**Host settings file:**

```bash
sudo install -m 600 -D host/.env.example /etc/homeserver/host.env
sudo nano /etc/homeserver/host.env
```

Set `NTFY_TOPIC` to your topic and `SMART_CHECK=no` (virtual disks have no SMART). Leave the restic lines empty unless you do the backup practice below.

**Scripts and timers:**

```bash
sudo install -m 755 host/bin/tank-health.sh host/bin/tank-backup.sh /usr/local/bin/
sudo install -m 644 host/systemd/* /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now btrfs-scrub-tank.timer tank-health.timer
```

Test them:

```bash
sudo systemctl start notify-failure@test.service   # your phone should get "nas: test failed, …"
sudo systemctl start tank-health.service           # no notification: everything is healthy
systemctl status tank-health.service --no-pager
sudo systemctl start btrfs-scrub-tank.service      # seconds on empty disks
sudo btrfs scrub status /tank
```

**Backup practice (optional).** The real target is offsite (Backblaze B2 or a Hetzner Storage Box); in the VM a local folder is enough to exercise the script. In `/etc/homeserver/host.env` set `RESTIC_REPOSITORY=/var/lib/restic-practice` and `RESTIC_PASSWORD` to the output of `openssl rand -hex 32`, then:

```bash
sudo bash -c 'set -a; . /etc/homeserver/host.env; restic init'
sudo systemctl start tank-backup.service
sudo bash -c 'set -a; . /etc/homeserver/host.env; restic snapshots'
sudo systemctl enable --now tank-backup.timer
```

## 9. Gitea

📸 Take a VMware snapshot: *before Gitea*.

Folders on `tank`, owned by your user (the container runs as your UID):

```bash
sudo mkdir -p /tank/appdata/gitea/config /tank/appdata/gitea/data /tank/git/gitea
sudo chown -R "$(id -u):$(id -g)" /tank/appdata/gitea /tank/git/gitea
```

Settings:

```bash
cd ~/homeserver/gitea
cp .env.example .env
chmod 600 .env
id -u; id -g
docker run --rm docker.gitea.com/gitea:28.4-rootless gitea generate secret SECRET_KEY
nano .env
```

Fill in `TS_IP` and `TS_DOMAIN` (from step 5), `USER_UID` and `USER_GID` (from `id`), and `GITEA_SECRET_KEY` (the generated secret). Start it:

```bash
docker compose up -d
docker compose logs -f
```

Wait for `SSH server started on ":2222"`, then Ctrl+C. Create your admin account; the password it prints is temporary and must be changed at first login:

```bash
docker exec -it gitea gitea admin user create --admin --username <your-name> --email <your-email> --random-password
```

Check that the ports are bound to the Tailscale IP only, and that SELinux confines the container:

```bash
sudo ss -tlnp | grep -E ':(3000|2222)\b'
ps -eZ | grep gitea
ls -dZ /tank/appdata/gitea/data
```

`ss` must show `100.x.y.z:3000` and `100.x.y.z:2222`, never `0.0.0.0`. The process should run as `container_t` and the folder be labelled `container_file_t`.

## 10. File share (Samba)

The `files` share is the network drive for your PC and phone. It points at `/tank/files/share`, a folder inside the `files` subvolume, so snapper snapshots and the backup cover it. (A subfolder rather than `/tank/files` itself, so SELinux relabelling never touches snapper's read-only `.snapshots`.)

```bash
sudo dnf install -y samba
sudo cp /etc/samba/smb.conf /etc/samba/smb.conf.fedora
sudo install -m 644 host/smb.conf /etc/samba/smb.conf
testparm -s
```

The shared folder, owned by you and labelled so Samba may serve it:

```bash
sudo mkdir /tank/files/share
sudo chown "$(id -u):$(id -g)" /tank/files/share
sudo semanage fcontext -a -t samba_share_t "/tank/files/share(/.*)?"
sudo restorecon -Rv /tank/files/share
ls -dZ /tank/files/share
```

`ls` should show `samba_share_t`. Give your user a Samba password (separate from the login password; only users with one can connect), then start Samba:

```bash
sudo smbpasswd -a "$USER"
sudo systemctl enable --now smb
sudo ss -tlnp | grep ':445\b'
```

Samba listens on every interface; the firewall limits it to the tailnet, because `tailscale0` is trusted and the LAN zone has no samba service. Step 12 checks that from the LAN side.

## 11. Phone and PC over Tailscale

**Phone:** install Tailscale, log in with the same account, switch it on. `nas` appears in the device list.

- Gitea: open `http://nas.<tailnet>.ts.net:3000` in the phone's browser and log in. (`http://nas:3000` usually works too.)
- Cockpit: `https://nas.<tailnet>.ts.net:9090`; accept the certificate warning and log in with your VM user.
- Alerts: `sudo systemctl start notify-failure@phone-test.service` on the VM sends one to the ntfy app.
- Switch Tailscale off on the phone: Gitea must stop loading.

**PC:** with Tailscale on, log in to Gitea at `http://nas.<tailnet>.ts.net:3000`, change the temporary password, add your PC's SSH public key (**Settings › SSH / GPG Keys**), create a test repo, then:

```bash
# on the PC
git clone ssh://git@nas.<tailnet>.ts.net:2222/<your-name>/<repo>.git
cd <repo> && echo hello > README.md && git add README.md && git commit -m test && git push
```

On the VM the push lands in the git subvolume:

```bash
ls /tank/git/gitea/repositories/<your-name>/
```

**Network drive (PC and phone).** Address `\\nas.<tailnet>.ts.net\files` on Windows, `smb://nas.<tailnet>.ts.net/files` everywhere else. Log in with your VM user name and the Samba password.

- Windows: File Explorer › This PC › **Map network drive**, tick *Reconnect at sign-in* and *Connect using different credentials*.
- macOS: Finder › Go › **Connect to Server**.
- Linux: the file manager's address bar or *Other Locations*.
- iPhone/iPad: Files › **⋯ › Connect to Server**, then *Registered User*.
- Android: there's no built-in SMB client; use a file manager that supports SMB, such as Material Files (open source).

Copy a file onto the drive from the PC and open it on the phone. On the VM it lands in `/tank/files/share`:

```bash
ls -l /tank/files/share
```

## 12. Lock down the LAN side

Only once SSH over Tailscale works from your PC (step 5):

```bash
sudo firewall-cmd --permanent --zone="$(firewall-cmd --get-default-zone)" --remove-service=ssh --remove-service=cockpit
sudo firewall-cmd --reload
sudo firewall-cmd --list-all
sudo firewall-cmd --list-all --zone=trusted
```

The default zone must list no `ssh`, `cockpit` or `samba` service, and the trusted zone must list `tailscale0`. From the PC, the LAN address must now be closed while the tailnet name still works:

- `ssh <your-user>@<vm-ip>` fails, `ssh <your-user>@nas` works.
- The network drive at `\\<vm-ip>\files` (or `smb://<vm-ip>/files`) fails, at the MagicDNS name it works.

If you lock yourself out, the VMware console still works.

## 13. Reboot test

```bash
sudo reboot
```

After it comes back:

```bash
findmnt /tank
systemctl is-active docker smb
docker ps
sudo ss -tlnp | grep -E ':(3000|2222|445)\b'
```

Gitea and the network drive should work on the phone again without you doing anything. This proves the boot order: `tank` mounted, Docker after it, ports bound to the Tailscale IP.

📸 Take a VMware snapshot: *working server*.

## 14. Practice runs (recommended)

The point of the VM is to try the things you don't want to try first on real data.

**Restore a file from a snapshot.** Copy a file onto the network drive from your PC and wait for the next full hour, when snapper takes its hourly snapshot. Delete the file on the PC, then on the VM:

```bash
sudo snapper -c files list
sudo cp -a /tank/files/.snapshots/<number>/snapshot/share/<file> /tank/files/share/
```

`cp -a` keeps the owner and the SELinux label, so the file shows up on the network drive again.

**A dead drive.** 📸 Take a VMware snapshot first.

1. `sudo poweroff`, then in VM settings remove one of the two data disks, and power on.
2. Expect: the VM boots and is reachable over Tailscale, `/tank` isn't mounted, and Docker stayed stopped:

   ```bash
   findmnt /tank; systemctl status docker --no-pager
   ```

   `sudo systemctl start tank-health.service` sends "nas: /tank is not mounted" to the phone.
3. `sudo poweroff`, add a new 20 GB SATA disk, power on, and find its by-id name as in step 7.
4. Replace the missing disk:

   ```bash
   sudo mount -o degraded LABEL=tank /tank
   sudo btrfs filesystem show /tank        # note the devid of the missing disk
   sudo btrfs replace start <missing-devid> /dev/disk/by-id/<new-disk> /tank
   sudo btrfs replace status /tank
   sudo btrfs balance start -dconvert=raid1,soft -mconvert=raid1,soft /tank
   sudo systemctl start docker
   ```

   If `LABEL=tank` isn't found, mount the remaining disk by its by-id name instead.
5. Reboot: `tank` mounts normally and Gitea comes back with its data.

**Monthly maintenance.** Walk through *Routine maintenance* in `SPEC.md` once, so the real one is familiar.

## When the VM is done

Before phase 2, delete `nas` from the Tailscale admin console (so the laptop can take the name) and remove the deploy key from GitHub.
