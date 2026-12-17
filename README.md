# homeserver

Private repo for my home server/NAS: Fedora Server, btrfs raid1, Docker Compose, reachable only over Tailscale.

## What's here

- `SPEC.md`: the spec. What the server is and why: hardware, storage, services, backups, maintenance, hardening.
- `CLAUDE.md`: rules for AI agents working in this repo, and the handoff log between sessions.
- `host/`: host configuration (fstab, systemd units, scripts), copied into place by hand.
- `gitea/`, `downloads/`: one Docker Compose stack each.
- `vm/`: step-by-step guide for phase 1, the whole server in a VMware Workstation VM.

## Status

Phase 1: Fedora Server VM in VMware Workstation. Follow `vm/README.md`. See the Phases section in `SPEC.md`.

## Secrets

Real `.env` files are never committed. In each folder, copy `.env.example` to `.env` and fill it in.

## Install order

1. Install Fedora Server on the boot SSD, with root taking the whole SSD.
2. Base system: updates, Docker, Tailscale, firewalld, sysctl, Docker drop-in.
3. Data drives: burn-in, create `tank`, subvolumes, fstab entry.
4. Snapshots and timers: snapper, scrub, health check, backup.
5. Stacks: `gitea` first, then `downloads`.
6. Go through the hardening checklist.

The spec says what each step needs; how each one is implemented is documented separately.
