# Forgejo

> [!TIP]
> 📸 Take a VMware snapshot: *before Forgejo*.

## Folders

Folders on `tank`, owned by your user (the container runs as your UID):

```bash
sudo mkdir -p /tank/appdata/forgejo /tank/git/forgejo
```

```bash
sudo chown -R "$(id -u):$(id -g)" /tank/appdata/forgejo /tank/git/forgejo
```

## Settings

```bash
cd ~/homeserver/forgejo
```

```bash
cp .env.example .env
```

```bash
chmod 600 .env
```

```bash
id
```

```bash
docker run --rm codeberg.org/forgejo/forgejo:17.0-rootless forgejo generate secret SECRET_KEY
```

```bash
nano .env
```

Fill in `TS_IP` and `TS_DOMAIN` (from [step 1.5](05-tailscale.md); run those two commands again rather than reusing values from an earlier run, because the IP changes whenever the VM logs in to Tailscale again), `USER_UID` and `USER_GID` (the `uid` and `gid` numbers from `id`), and `FORGEJO_SECRET_KEY` (the generated secret).

## Start it

```bash
docker compose up -d
```

```bash
docker compose logs -f
```

Wait for `SSH server started on :2222`, then Ctrl+C.

## Admin account

Create your admin account; the password it prints is temporary and must be changed at first login:

```bash
docker exec -it forgejo forgejo admin user create --admin --username <your-name> --email <your-email> --random-password
```

## Check ports and SELinux

Check that the ports are bound to the Tailscale IP only, and that SELinux confines the container. Inside the image the process is still called `gitea`:

```bash
sudo ss -tlnp | grep -E ':(3000|2222)\b'
```

```bash
ps -eZ | grep gitea
```

```bash
ls -dZ /tank/appdata/forgejo
```

`ss` must show the IP from `tailscale ip -4` on both ports (`100.x.y.z:3000` and `100.x.y.z:2222`), never `0.0.0.0`. A different `100.` address means `TS_IP` is out of date: Forgejo starts anyway but can't be reached. The process should run as `container_t` and the folder be labelled `container_file_t`.
