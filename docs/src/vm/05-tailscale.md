# Tailscale

```bash
sudo dnf config-manager addrepo --from-repofile=https://pkgs.tailscale.com/stable/fedora/tailscale.repo
sudo dnf install -y tailscale
sudo systemctl enable --now tailscaled
sudo tailscale up --ssh
```

Open the link it prints in your PC's browser and log in. Then in the Tailscale admin console (**Machines**), on `nas`: **⋯ › Disable key expiry**.

## Values Gitea needs later

Note these two:

```bash
tailscale ip -4
tailscale status --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["Self"]["DNSName"].rstrip("."))'
```

The first is the Tailscale IP (`100.x.y.z`), the second the MagicDNS name (`nas.<tailnet>.ts.net`).

## Connect your PC

Install Tailscale on your PC too and log in with the same account. Check that the PC reaches the VM over the tailnet:

```bash
# on the PC
ssh <your-user>@nas
```

The first Tailscale SSH connection may ask you to confirm in the browser.

## Trust the tailnet in the firewall

```bash
sudo firewall-cmd --permanent --zone=trusted --add-interface=tailscale0
sudo firewall-cmd --reload
```

The LAN side stays open until [step 1.12](12-lock-down-the-lan.md), so you can't lock yourself out half-way.
