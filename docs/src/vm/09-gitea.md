# Gitea

> [!TIP]
> 📸 Take a VMware snapshot: *before Gitea*.

## Folders

Folders on `tank`, owned by your user (the container runs as your UID):

```bash
sudo mkdir -p /tank/appdata/gitea/config /tank/appdata/gitea/data /tank/git/gitea
```

```bash
sudo chown -R "$(id -u):$(id -g)" /tank/appdata/gitea /tank/git/gitea
```

## Settings

```bash
cd ~/homeserver/gitea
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
docker run --rm docker.gitea.com/gitea:28.4-rootless gitea generate secret SECRET_KEY
```

```bash
nano .env
```

Fill in `TS_IP` and `TS_DOMAIN` (from [step 1.5](05-tailscale.md); run those two commands again rather than reusing values from an earlier run, because the IP changes whenever the VM logs in to Tailscale again), `USER_UID` and `USER_GID` (the `uid` and `gid` numbers from `id`), and `GITEA_SECRET_KEY` (the generated secret).

## Start it

```bash
docker compose up -d
```

```bash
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
```

```bash
ps -eZ | grep gitea
```

```bash
ls -dZ /tank/appdata/gitea/data
```

`ss` must show the IP from `tailscale ip -4` on both ports (`100.x.y.z:3000` and `100.x.y.z:2222`), never `0.0.0.0`. A different `100.` address means `TS_IP` is out of date: Gitea starts anyway but can't be reached. The process should run as `container_t` and the folder be labelled `container_file_t`.
