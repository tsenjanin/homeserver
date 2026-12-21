# Data disks and `tank`

> [!TIP]
> 📸 Take a VMware snapshot: *before tank*.

## Add two virtual disks

Shut the VM down (`sudo poweroff`). In **VM › Settings › Add › Hard Disk**: type **SATA**, create a new virtual disk, **20 GB**, single file. Do it twice, then power the VM on and log back in.

## Find their stable names

Find the two new disks. `lsblk` shows them as the 20G disks without partitions:

```bash
lsblk -d -o NAME,SIZE,MODEL
```

`/dev/disk/by-id/` gives their stable names:

```bash
ls -l /dev/disk/by-id/ | grep -v -e part -e dm-
```

Pick the two by-id names that point to the 20 GB disks (expected to look like `ata-VMware_Virtual_SATA_Hard_Drive_…`). If no by-id names point to them, shut down, add the line `disk.EnableUUID = "TRUE"` to the VM's `.vmx` file on the PC, and boot again.

## Create `tank`

Two disks, two copies of everything, and one subvolume per kind of data ([Storage](../storage.md) explains how it works).

Put the two names in variables:

```bash
DISK_A=/dev/disk/by-id/<first-disk>
```

```bash
DISK_B=/dev/disk/by-id/<second-disk>
```

> [!WARNING]
> `mkfs.btrfs` creates an empty filesystem on both disks. Check that the two names belong to the 20 GB disks first.

```bash
sudo mkfs.btrfs -L tank -d raid1 -m raid1 "$DISK_A" "$DISK_B"
```

```bash
sudo mkdir /tank
```

```bash
sudo mount LABEL=tank /tank
```

```bash
for sub in git appdata files media downloads; do sudo btrfs subvolume create "/tank/$sub"; done
```

A new btrfs filesystem has no SELinux label, and Samba can't pass through unlabelled folders. Give `tank` and its subvolumes the default label:

```bash
sudo restorecon -v /tank /tank/git /tank/appdata /tank/files /tank/media /tank/downloads
```

```bash
ls -dZ /tank /tank/files
```

Both should show `default_t`, not `unlabeled_t`.

## Mount it at every boot

Mount it through fstab, and test the fstab line by remounting through it:

```bash
cat host/fstab.tank | sudo tee -a /etc/fstab
```

```bash
sudo systemctl daemon-reload
```

```bash
sudo umount /tank
```

```bash
sudo mount /tank
```

```bash
findmnt /tank
```

```bash
sudo btrfs filesystem usage /tank
```

`usage` should show `Data,RAID1` and `Metadata,RAID1`.

## Make Docker wait for `tank`

```bash
sudo install -m 644 -D host/docker.service.d/override.conf /etc/systemd/system/docker.service.d/override.conf
```

```bash
sudo systemctl daemon-reload
```

```bash
sudo systemctl restart docker
```

```bash
systemctl show docker -p Requires | grep -o tank.mount
```
