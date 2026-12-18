# Log in over SSH from your PC

The VMware console can't paste text into a text-only system, so work over SSH from here on.

1. Log in on the VMware console and find the VM's address (the `inet` line under the `ens…` interface, e.g. `192.168.x.y`):

   ```bash
   ip -4 addr show
   ```

2. On your PC (Windows PowerShell, macOS or Linux terminal):

   ```bash
   ssh <your-user>@<vm-ip>
   ```

Alternative: Cockpit's web terminal at `https://<vm-ip>:9090` in your PC's browser (accept the certificate warning).

> [!TIP]
> 📸 Take a VMware snapshot: *fresh install*.
