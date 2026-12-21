# Base system

## Update and grow the root disk

Update, then reboot into the new kernel:

```bash
sudo dnf upgrade --refresh -y
```

```bash
sudo reboot
```

Log back in. The installer caps root at 15 GiB; give it the whole disk:

```bash
sudo lvextend -r -l +100%FREE "$(findmnt -no SOURCE /)"
```

```bash
df -h /
```

`df` should now show about 38 GB.

## Tools

Install the VMware guest tools and the tools the server uses:

```bash
sudo dnf install -y open-vm-tools git btrfs-progs smartmontools snapper restic policycoreutils-python-utils dnf5-plugin-automatic
```

```bash
sudo systemctl enable --now vmtoolsd
```

## Get the repo

The VM uses a read-only deploy key for GitHub:

```bash
ssh-keygen -t ed25519 -C nas-vm -f ~/.ssh/id_ed25519 -N ""
```

```bash
cat ~/.ssh/id_ed25519.pub
```

On GitHub, open the repo's **Settings › Deploy keys › Add deploy key**, paste the key, leave write access off. Then:

```bash
git clone git@github.com:tsenjanin/homeserver.git ~/homeserver
```

```bash
cd ~/homeserver
```

The first connection asks you to trust GitHub's host key; compare it with the fingerprints in GitHub's docs ("GitHub's SSH key fingerprints") before typing `yes`.

## Automatic security updates

Daily, and never reboots by itself:

```bash
sudo install -m 644 host/dnf/automatic.conf /etc/dnf/automatic.conf
```

```bash
sudo systemctl enable --now dnf5-automatic.timer
```

## sysctl

This lets Docker bind to the Tailscale IP before Tailscale is up at boot:

```bash
sudo install -m 644 host/sysctl.d/99-homeserver.conf /etc/sysctl.d/99-homeserver.conf
```

```bash
sudo sysctl --system | grep nonlocal
```

> [!IMPORTANT]
> Always copy files into place with `install` or `cp`, never `mv`: a moved file keeps its home-folder SELinux label and the service reading it gets blocked.
