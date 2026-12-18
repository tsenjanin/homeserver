# Data disks and `tank`

> [!TIP]
> 📸 Take a VMware snapshot: *before tank*.

## Add two virtual disks

Shut the VM down (`sudo poweroff`). In **VM › Settings › Add › Hard Disk**: type **SATA**, create a new virtual disk, **20 GB**, single file. Do it twice, then power the VM on and log back in.

## Find their stable names

Find the two new disks. `lsblk` shows them as the 20G disks without partitions; `/dev/disk/by-id/` gives their stable names:

```bash
lsblk -d -o NAME,SIZE,MODEL
ls -l /dev/disk/by-id/ | grep -v -e part -e dm-
```

Pick the two by-id names that point to the 20 GB disks (expected to look like `ata-VMware_Virtual_SATA_Hard_Drive_…`). If no by-id names point to them, shut down, add the line `disk.EnableUUID = "TRUE"` to the VM's `.vmx` file on the PC, and boot again.

## Create `tank`

Two disks, two copies of everything, and one subvolume per kind of data ([Storage](../storage.md) explains how it works).

> [!WARNING]
> `mkfs.btrfs` creates an empty filesystem on both disks. Check that the two names belong to the 20 GB disks first.

```bash
DISK_A=/dev/disk/by-id/<first-disk>
DISK_B=/dev/disk/by-id/<second-disk>
sudo mkfs.btrfs -L tank -d raid1 -m raid1 "$DISK_A" "$DISK_B"
sudo mkdir /tank
sudo mount LABEL=tank /tank
for sub in git appdata files media downloads; do sudo btrfs subvolume create "/tank/$sub"; done
```

## Mount it at every boot

Mount it through fstab, and test the fstab line by remounting through it:

```bash
cat host/fstab.tank | sudo tee -a /etc/fstab
sudo systemctl daemon-reload
sudo umount /tank && sudo mount /tank
findmnt /tank
sudo btrfs filesystem usage /tank
```

`usage` should show `Data,RAID1` and `Metadata,RAID1`.

## Make Docker wait for `tank`

```bash
sudo install -m 644 -D host/docker.service.d/override.conf /etc/systemd/system/docker.service.d/override.conf
sudo systemctl daemon-reload
sudo systemctl restart docker
systemctl show docker -p Requires | grep -o tank.mount
```
