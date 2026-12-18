# Practice runs (recommended)

The point of the VM is to try the things you don't want to try first on real data.

## Restore a file from a snapshot

Copy a file onto the network drive from your PC and wait for the next full hour, when snapper takes its hourly snapshot. Delete the file on the PC, then on the VM:

```bash
sudo snapper -c files list
sudo cp -a /tank/files/.snapshots/<number>/snapshot/share/<file> /tank/files/share/
```

`cp -a` keeps the owner and the SELinux label, so the file shows up on the network drive again.

## A dead drive

> [!TIP]
> 📸 Take a VMware snapshot first.

1. `sudo poweroff`, then in VM settings remove one of the two data disks, and power on.
2. Expect: the VM boots and is reachable over Tailscale, `/tank` isn't mounted, and Docker stayed stopped:

   ```bash
   findmnt /tank; systemctl status docker --no-pager
   ```

   `sudo systemctl start tank-health.service` sends "nas: /tank is not mounted" to the phone.
3. `sudo poweroff`, add a new 20 GB SATA disk, power on, and find its by-id name as in [step 1.7](07-data-disks.md).
4. Replace the missing disk:

   ```bash
   sudo mount -o degraded LABEL=tank /tank
   sudo btrfs filesystem show /tank        # note the devid of the missing disk
   sudo btrfs replace start <missing-devid> /dev/disk/by-id/<new-disk> /tank
   sudo btrfs replace status /tank
   sudo btrfs balance start -dconvert=raid1,soft -mconvert=raid1,soft /tank
   sudo systemctl start docker
   ```

   If `LABEL=tank` isn't found, mount the remaining disk by its by-id name instead.
5. Reboot: `tank` mounts normally and Gitea comes back with its data.

## Monthly maintenance

Walk through [Maintenance](../maintenance.md) once, so the real one is familiar.
