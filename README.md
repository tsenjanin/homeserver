# homeserver

Private repo for my home server/NAS: Fedora Server, btrfs raid1, Docker Compose, reachable only over Tailscale.

## What's here

- `docs/`: the documentation as a book ([mdBook](https://rust-lang.github.io/mdBook/)): the step-by-step setup guides, storage explained, the configuration files, maintenance and troubleshooting.
- `SPEC.md`: the spec. What the server is and why: hardware, storage, services, backups, maintenance, hardening.
- `CLAUDE.md`: rules for AI agents working in this repo, and the handoff log between sessions.
- `host/`: host configuration (fstab, systemd units, scripts), copied into place by hand.
- `forgejo/`, `downloads/`: one Docker Compose stack each.

## Read the docs

With mdBook installed (`cargo install mdbook --locked`), from the repo root:

```bash
mdbook serve docs --open
```

The guides can also be read on GitHub, starting from [`docs/src/SUMMARY.md`](docs/src/SUMMARY.md).

## Status

Now: the virtual machine. Follow [its guide](docs/src/vm/index.md). Next: the test machine (spare laptop), then the real machine (tower).

## Secrets

Real `.env` files are never committed. In each folder, copy `.env.example` to `.env` and fill it in.

## Install order

1. Install Fedora Server on the boot SSD, with root taking the whole SSD.
2. Base system: updates, Docker, Tailscale, firewalld, sysctl, Docker drop-in.
3. Data drives: burn-in, create `tank`, subvolumes, fstab entry.
4. Snapshots and timers: snapper, scrub, health check, backup.
5. Stacks: `forgejo` first, then `downloads`.
6. Go through the hardening checklist.

The spec says what each step needs; how each one is implemented is documented separately.
