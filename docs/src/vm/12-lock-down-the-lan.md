# Lock down the LAN side

Only once SSH over Tailscale works from your PC ([step 1.5](05-tailscale.md)):

```bash
sudo firewall-cmd --permanent --zone="$(firewall-cmd --get-default-zone)" --remove-service=ssh --remove-service=cockpit
```

```bash
sudo firewall-cmd --reload
```

```bash
sudo firewall-cmd --list-all
```

```bash
sudo firewall-cmd --list-all --zone=trusted
```

The default zone must list no `ssh`, `cockpit` or `samba` service, and the trusted zone must list `tailscale0`. From the PC, the LAN address must now be closed while the tailnet name still works:

- `ssh <your-user>@<vm-ip>` fails, `ssh <your-user>@nas` works.
- The network drive at `\\<vm-ip>\files` (or `smb://<vm-ip>/files`) fails, at the MagicDNS name it works.

> [!TIP]
> If you lock yourself out, the VMware console still works.
