# Virtual machine

A throwaway Fedora Server VM in VMware Workstation that runs the whole server: `tank` (btrfs raid1 on two virtual disks), snapshots, health checks, Forgejo, a network drive, and access to all of it from your PC and phone over Tailscale only. Follow it top to bottom. It takes an afternoon.

## What you need

- VMware Workstation, installed.
- The Fedora Server 45 DVD ISO (x86_64).
- A Tailscale account, and the Tailscale app on your phone and on the PC you work from.
- The ntfy app on your phone.
- Access to this repo on GitHub. Commit and push the repo before you start; the VM clones it.

## How to read the commands

Every command runs in a terminal on the VM unless it says otherwise. From [step 1.4](04-base-system.md) on, run them from the repo folder `~/homeserver`. Lines like `<your-user>` are placeholders: replace them, including the angle brackets.

## VMware snapshots

Take one (VM › Snapshot › Take Snapshot) before each step marked 📸. If a step goes wrong, revert and try again.
