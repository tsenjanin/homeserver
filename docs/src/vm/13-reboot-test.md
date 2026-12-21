# Reboot test

```bash
sudo reboot
```

After it comes back:

```bash
findmnt /tank
```

```bash
systemctl is-active docker smb
```

```bash
docker ps
```

```bash
sudo ss -tlnp | grep -E ':(3000|2222|445)\b'
```

Forgejo and the network drive should work on the phone again without you doing anything. This proves the boot order: `tank` mounted, Docker after it, ports bound to the Tailscale IP.

> [!TIP]
> 📸 Take a VMware snapshot: *working server*.
