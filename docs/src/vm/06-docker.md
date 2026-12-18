# Docker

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

> [!IMPORTANT]
> The output must include `name=selinux`. If it doesn't, stop here and note it in the handoff.
