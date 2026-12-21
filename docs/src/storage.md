# Storage

All data lives on `tank`: several drives that work together as one big folder, `/tank`. Every file is stored on **two different drives**, so any single drive can die without losing anything. (The technical name is btrfs `raid1`.)

With three drives, it looks like this:

| | Drive A | Drive B | Drive C |
| --- | :---: | :---: | :---: |
| Photo 1 | copy | copy | |
| Photo 2 | copy | | copy |
| Photo 3 | | copy | copy |

The system runs from its own small drive, separate from `tank`.

## How much space you get

Half of the total, because everything is stored twice. The exception is one drive that's bigger than all the others together: its extra space has nowhere to put the second copy, so it stays unused.

| Drives | You can store | Unused |
| --- | --- | --- |
| 8 + 8 TB | 8 TB | – |
| 8 + 16 TB | 8 TB | 8 TB |
| 8 + 8 + 16 TB | 16 TB | – |
| 8 + 8 + 24 TB | 16 TB | 8 TB |

So different sizes work fine. Same-size drives are just the easiest, since nothing is ever wasted.

## What's on it

| Folder | Holds | Hourly snapshots and nightly backup |
| --- | --- | :---: |
| `git` | Git repositories | yes |
| `appdata` | App settings and databases | yes |
| `files` | The network drive: documents, photos | yes |
| `media` | Films, music | no |
| `downloads` | Downloads | no |

## What happens when…

### One drive dies

Nothing is lost, and everything keeps working from the other copies. The daily health check sends an alert to your phone. Replace the drive soon: until then, part of your data exists only once.

If the server restarts before you've replaced it, `tank` doesn't mount by itself. The server is still reachable, but Forgejo and the network drive stay down until you step in. See [A drive died](troubleshooting.md#a-drive-died).

### Two drives die at once

Data is lost, no matter how many drives there are. You restore `git`, `appdata` and `files` from the offsite backup; `media` and `downloads` have to be downloaded again.

### A drive starts to fail

Drives often give signs first, and the health check alerts you to them. Replace the drive while it still works: it's the safest moment, because both copies still exist.

### A drive gets unplugged and comes back

It missed everything written in the meantime. A scrub compares the copies and repairs the old ones. See [A drive dropped out and came back](troubleshooting.md#a-drive-dropped-out-and-came-back).

### A file goes bad on one drive

Every read is checked, so a damaged copy is noticed and replaced with the good one. The monthly scrub does this for all files, including ones you never open.

### The new drive has a different size

A replacement must be at least as big as the drive it replaces. If it's bigger, the extra space has to be switched on with one command, and the space rule above still applies.

### You add another drive

The space is added straight away, but old files stay where they are. A balance spreads them over all drives. See [Add a drive](maintenance.md#add-a-drive).

### It gets full

Saving files starts to fail, and a completely full `tank` is awkward to clean up. Keep about 10% free.

### You delete a file by accident

Two copies don't help here: both are deleted. That's what snapshots and the backup are for. See [I deleted a file](troubleshooting.md#i-deleted-a-file).

### The system drive dies

`tank` isn't affected. Reinstall the system and connect the same drives. The order and the ports don't matter, and it works in another computer too.

> [!WARNING]
> In a USB enclosure, drives can drop out without warning. Use one for test data only.
