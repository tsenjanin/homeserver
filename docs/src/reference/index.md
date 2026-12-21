# Configuration files

The server runs from these files. Host files are copied into place by hand, as the guide shows; stacks run straight from the repo folder. The pages below show the files themselves.

| File in the repo | Goes to | Shown in |
| --- | --- | --- |
| `host/dnf/automatic.conf` | `/etc/dnf/automatic.conf` | [Host settings](host.md) |
| `host/sysctl.d/99-homeserver.conf` | `/etc/sysctl.d/` | [Host settings](host.md) |
| `host/fstab.tank` | Appended to `/etc/fstab` | [Host settings](host.md) |
| `host/docker/daemon.json` | `/etc/docker/daemon.json` | [Host settings](host.md) |
| `host/docker.service.d/override.conf` | `/etc/systemd/system/docker.service.d/` | [Host settings](host.md) |
| `host/logind.conf.d/lid.conf` | `/etc/systemd/logind.conf.d/` (laptop only) | [Host settings](host.md) |
| `host/systemd/*` | `/etc/systemd/system/` | [Timers, scripts and alerts](timers.md) |
| `host/bin/*.sh` | `/usr/local/bin/` | [Timers, scripts and alerts](timers.md) |
| `host/.env.example` | `/etc/homeserver/host.env`, filled in | [Timers, scripts and alerts](timers.md) |
| `host/smb.conf` | `/etc/samba/smb.conf` | [Samba](samba.md) |
| `forgejo/compose.yaml` | Stays in the repo folder | [Forgejo stack](forgejo.md) |
| `forgejo/.env.example` | `forgejo/.env`, filled in | [Forgejo stack](forgejo.md) |
