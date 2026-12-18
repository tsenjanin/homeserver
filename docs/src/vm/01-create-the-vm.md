# Create the VM

In VMware Workstation: **File › New Virtual Machine › Custom (advanced)**, then:

| Setting | Value |
| --- | --- |
| Hardware compatibility | Default |
| Installer disc image (ISO) | The Fedora Server 45 ISO |
| Guest operating system | Linux, **Fedora 64-bit** (or *Other Linux 6.x kernel 64-bit* if Fedora isn't listed) |
| Name | `nas` |
| Firmware | UEFI |
| Processors | 2 |
| Memory | 4 GB |
| Network | NAT |
| Disk | Create a new virtual disk, default type, **40 GB**, store as a single file |

Don't add the data disks yet: they come in [step 1.7](07-data-disks.md), after the installer, so it can't touch them (like leaving the real data drives unplugged during install).
