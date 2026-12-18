# Gitea

> [!TIP]
> 📸 Take a VMware snapshot: *before Gitea*.

## Folders

Folders on `tank`, owned by your user (the container runs as your UID):

```bash
sudo mkdir -p /tank/appdata/gitea/config /tank/appdata/gitea/data /tank/git/gitea
sudo chown -R "$(id -u):$(id -g)" /tank/appdata/gitea /tank/git/gitea
```

## Settings

```bash
cd ~/homeserver/gitea
cp .env.example .env
chmod 600 .env
id -u; id -g
docker run --rm docker.gitea.com/gitea:28.4-rootless gitea generate secret SECRET_KEY
nano .env
```

Fill in `TS_IP` and `TS_DOMAIN` (from [step 1.5](05-tailscale.md)), `USER_UID` and `USER_GID` (from `id`), and `GITEA_SECRET_KEY` (the generated secret).

## Start it

```bash
docker compose up -d
docker compose logs -f
```

Wait for `SSH server started on ":2222"`, then Ctrl+C.

## Admin account

Create your admin account; the password it prints is temporary and must be changed at first login:

```bash
docker exec -it gitea gitea admin user create --admin --username <your-name> --email <your-email> --random-password
```

## Check ports and SELinux

Check that the ports are bound to the Tailscale IP only, and that SELinux confines the container:

```bash
sudo ss -tlnp | grep -E ':(3000|2222)\b'
ps -eZ | grep gitea
ls -dZ /tank/appdata/gitea/data
```

`ss` must show `100.x.y.z:3000` and `100.x.y.z:2222`, never `0.0.0.0`. The process should run as `container_t` and the folder be labelled `container_file_t`.
