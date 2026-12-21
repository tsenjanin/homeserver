# File share (Samba)

The `files` share is the network drive for your PC and phone. It points at `/tank/files/share`, a folder inside the `files` subvolume, so snapper snapshots and the backup cover it. (A subfolder rather than `/tank/files` itself, so SELinux relabelling never touches snapper's read-only `.snapshots`.)

```bash
sudo dnf install -y samba
```

```bash
sudo cp /etc/samba/smb.conf /etc/samba/smb.conf.fedora
```

```bash
sudo install -m 644 host/smb.conf /etc/samba/smb.conf
```

```bash
testparm -s
```

## The shared folder

The folder is owned by you and labelled so Samba may serve it:

```bash
sudo mkdir /tank/files/share
```

```bash
sudo chown "$(id -u):$(id -g)" /tank/files/share
```

```bash
sudo semanage fcontext -a -t samba_share_t "/tank/files/share(/.*)?"
```

```bash
sudo restorecon -Rv /tank/files/share
```

```bash
ls -dZ /tank/files/share
```

`ls` should show `samba_share_t`.

## Samba password and start

Give your user a Samba password (separate from the login password; only users with one can connect), then start Samba:

```bash
sudo smbpasswd -a "$USER"
```

```bash
sudo systemctl enable --now smb
```

```bash
sudo ss -tlnp | grep ':445\b'
```

Samba listens on every interface; the firewall limits it to the tailnet, because `tailscale0` is trusted and the LAN zone has no samba service. [Step 1.12](12-lock-down-the-lan.md) checks that from the LAN side.
