# Tailscale

```bash
sudo dnf config-manager addrepo --from-repofile=https://pkgs.tailscale.com/stable/fedora/tailscale.repo
```

```bash
sudo dnf install -y tailscale
```

```bash
sudo systemctl enable --now tailscaled
```

```bash
sudo tailscale up --ssh
```

Open the link it prints in your PC's browser and log in. Then in the Tailscale admin console (**Machines**), on `nas`: **⋯ › Disable key expiry**.

Running the guide again? Delete the old `nas` in the admin console first, and don't reuse the IP from last time: it changes. If `tailscale up` says the device "already exists", see [Troubleshooting](../troubleshooting.md#tailscale-says-device-with-nodekey--already-exists).

## Values Forgejo needs later

Note these two. The Tailscale IP (`100.x.y.z`):

```bash
tailscale ip -4
```

The MagicDNS name (`nas.<tailnet>.ts.net`):

```bash
tailscale status --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["Self"]["DNSName"].rstrip("."))'
```

## Connect your PC

Install Tailscale on your PC too and log in with the same account. On the PC, check that it reaches the VM over the tailnet:

```bash
ssh <your-user>@nas
```

The first Tailscale SSH connection may ask you to confirm in the browser.

## Trust the tailnet in the firewall

```bash
sudo firewall-cmd --permanent --zone=trusted --add-interface=tailscale0
```

```bash
sudo firewall-cmd --reload
```

The LAN side stays open until [step 1.12](12-lock-down-the-lan.md), so you can't lock yourself out half-way.
