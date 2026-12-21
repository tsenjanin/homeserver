# CLAUDE.md

Rules for Claude and any other AI agent working in this repo, plus the handoff log between sessions. Read this whole file at the start of every session, and update **Session handoff** before ending one, following rule 7.

## What this repo is

The concept and the implementation for a private home server. `SPEC.md` is the concept: what gets built and why, with example configs. Treat it as a starting point, not a blueprint; its examples can be wrong or out of date. The implementation files (compose files, host configs, scripts, systemd units, step-by-step guides) are what actually gets deployed. When an implementation differs from the spec, record the difference and the reason (in the handoff, and in the spec once the owner agrees); never diverge silently.

The documentation is an mdBook in `docs/`: a setup guide per machine, hardware, storage, the configuration files, maintenance and troubleshooting. The concept stays in `SPEC.md`, outside the book. `docs/README.md` explains how the book is put together.

### Where things run

This machine, where agents work, is only for writing the repo and for throwaway container tests. Phase 1 (a VMware Workstation VM) and the real server run on a separate, clean device. Guides must start from nothing: no files, tools or state from this machine; the repo reaches the server through `git clone`.

## Rules

### 1. The owner does everything

The owner runs, deploys and changes everything. Agents only write files in this repo: markdown and implementation files.

Agents never connect to, start, stop or modify the owner's VMs, the server, or any other machine of theirs, and never deploy, install or apply anything. Don't commit or push unless asked.

### 2. Containers are tested in temporary containers only

All container testing happens in temporary containers created for the test, never in containers, volumes or networks the owner created.

- Name everything with a `claude-test-` prefix, e.g. `docker compose -p claude-test-gitea up -d`.
- Don't publish ports the real stack uses, and don't mount real data paths (`/tank`, the owner's home) or the owner's `.env` files. Use temporary folders and test values.

### 3. Never run anything on the owner's machine

Don't start the stack, the apps or the scripts on the host, and don't change host settings (packages, services, firewall, SELinux, fstab, sysctl, users). Never install packages or run `dnf`, `cargo` or `mdbook` on the host; give the owner the commands instead. The owner runs everything. Temporary test containers under rule 2 are the only exception.

### 4. Test only in temporary containers, and clean up afterwards

Every test ends with the clean-up in rule 5, including tests that failed or were interrupted.

### 5. Clean-up

- `docker compose -p claude-test-<name> down -v` for both projects (`gitea` and `downloads`), and stop the transient unit if one was started for the test.
- Remove the test-only images: images pulled just for the test that weren't already on the machine. Never remove images the owner's stack uses.
- Confirm nothing is left: `docker ps -a --filter name=claude-test` and `docker volume ls --filter name=claude-test` return nothing.

### 6. Verify uncertain details

For config option names, environment variables, CLI flags and image tags, check upstream docs or the source instead of relying on memory, and test in temporary containers where you can. Record each result in the spec's **Tested in throwaway containers** section: date, what was tested (image and exact version, or the option), how, and the result, newest first. Anything that couldn't be verified is marked `UNVERIFIED:` in the implementation and listed in the handoff.

### 7. Changes to this file go through the owner

Agents can't edit `CLAUDE.md` directly; only the owner replaces it. When a session changes anything here, including the handoff entry:

1. Write the **complete** updated file, not just the changed lines, to the session's scratchpad (outside the repo), e.g. `/tmp/claude-scratch/CLAUDE.md`.
2. Give the owner the commands to review and apply it from the repo root:

```bash
diff -u CLAUDE.md /tmp/claude-scratch/CLAUDE.md
cp /tmp/claude-scratch/CLAUDE.md CLAUDE.md
```

3. Say in one or two lines what changed, so the owner knows what the diff should show.

## Conventions

- Follow the spec's ground rules: boring over clever, nothing exposed to the internet, a service only when it's actually used.
- Compose files: pinned minor version tags, ports bound to `${TS_IP}`, SELinux `:Z`/`:z` on every volume, non-root user, data under `/tank`.
- Secrets only in gitignored `.env` files; keep `.env.example` in sync with every variable used.
- Host scripts in Bash. Comments only where needed, explaining what a block does rather than each line.
- Documentation goes in `docs/src`, with every chapter listed in `docs/src/SUMMARY.md`. Other folders exist only for files that get deployed.
- Keep the book stupid simple: short, plain words, one way to do each thing. Add a diagram (a Mermaid code block) only if it explains something words don't. Don't explain the concept or organise by phases.
- One command per code block, so each copies with one click. A multi-line command (a `for` loop) stays in one block; comments and expected output go in the text, not the block.
- One numbered chapter per machine, with its steps as sub-chapters (1.1, 1.2, …): virtual machine, test machine (spare laptop), real machine (tower). `docs/src/vm/` is the first. Each guide can be followed top to bottom on its own, with copy-pasteable commands.
- Maintenance and Troubleshooting are always the last two chapters. When something breaks or gets fixed, add it to Troubleshooting.
- Chapters include config files instead of copying them, so there's one copy. Never include a `.env` file. Keep the `ANCHOR` comments around the hardware section in `SPEC.md`.

## Session handoff

Newest first. Keep each entry short: what changed, what was tested, what's open, what's next. New entries are added through rule 7.

### 2026-12-21 (spec: Gitea → Forgejo)

- **Done:** at the owner's request, `SPEC.md` now describes Forgejo instead of Gitea: the services table (`codeberg.org/forgejo/forgejo:17.0-rootless`, always the latest release), the version rule's example (`17.0`), the example compose (rootless, `2222:2222`, `/tank/appdata/forgejo` and `/tank/git/forgejo`), the SSH note, the repo layout, backups and the monthly update step (a new version about every three months). The Tested section is unchanged history.
- **Spec differences:** this resolves review finding 1 from 2026-12-16 (the `git` subvolume now holds the repos) and the image and folder parts of 2026-12-17 difference 1. The rest of difference 1 (registration off, sign-in required, `cap_drop: ALL`, admin made with the CLI) and differences 2–6 still wait for the owner's OK.
- **Next:** unchanged from 2026-12-18.

### 2026-12-21 (Forgejo confirmed, code blocks split)

- **Confirmed by the owner:** Forgejo works in the VM after switching it over with the one-off commands. This resolves the UNVERIFIED items in the entry below (SELinux labels, pushes over HTTP and SSH).
- **Done:** every code block in `maintenance.md` and `troubleshooting.md` now holds one command (the `for` loop excepted); `&&` chains and inline comments moved into separate blocks and text. Commands unchanged, checked by diffing the command lines; `ls -l /dev/disk/by-id/` in "Add a drive" moved from the text into a block. The whole book now follows the one-command convention.
- **Open:** the spec's concept still says Gitea; update it once the owner agrees.
- **Next:** unchanged from 2026-12-18.

### 2026-12-21 (Gitea → Forgejo)

- **Done:** at the owner's request, Forgejo replaces Gitea: `codeberg.org/forgejo/forgejo:17.0-rootless`. `gitea/` is now `forgejo/`; data in `/tank/appdata/forgejo` (one mount: the image keeps `app.ini` in `custom/conf/` under the data folder, there's no `/etc/gitea`) and repos in `/tank/git/forgejo`; `FORGEJO__*` variables and `FORGEJO_SECRET_KEY`. Book: step 1.9 and the reference page renamed, every Gitea mention replaced; Maintenance says to upgrade when a new version is out (about every three months). No Gitea-to-Forgejo migration in the book, as asked. The owner got one-off commands to switch the running VM.
- **Owner decision:** always the latest Forgejo release (pinned to its minor tag, like Gitea was), not the LTS.
- **Tested:** see the spec's Tested section, 2026-12-21. Clean-up done; no `claude-test` leftovers; test-only images removed.
- **`.env.example`:** written to the scratchpad and copied in by the owner (the `.env.*` deny rule); the owner removed `gitea/.env.example`.
- **Differences from the spec:** the spec's concept still says Gitea (services table, example compose, update note); update it once the owner agrees. Where older entries say `gitea/`, read `forgejo/`. The Gitea 28 mirror-proxy watch item no longer applies; check Forgejo's push mirrors when setting them up.
- **UNVERIFIED:** SELinux labels and pushes over HTTP and SSH with Forgejo; the owner checks them in the VM (steps 1.9 and 1.11).
- **Open:** splitting multi-command blocks in `maintenance.md` and `troubleshooting.md` (from the previous entry) is still open; this session only renamed things there.
- **Next:** unchanged from 2026-12-18.

### 2026-12-21 (one command per code block)

- **Done:** at the owner's request while following the VM guide, every code block in `docs/src/vm/` now holds one command (multi-line `for` loops excepted); inline comments moved into the text. Commands unchanged, except `id -u; id -g` is now `id`. Convention added above.
- **Found while following the VM guide:** on a repeat run, `tailscale up` failed with "device with nodekey … already exists" (the VM kept its Tailscale identity from the earlier run). Added to Troubleshooting, with a note in step 1.5 to delete the old `nas` first. **Confirmed by the owner:** `tailscale logout`, then `up` fixed it. UNVERIFIED: the fallback (remove `/var/lib/tailscale/tailscaled.state`), kept in Troubleshooting for when logout isn't enough.
- **Bug found in the VM (Samba):** Dolphin said `smb://nas…/files` "does not exist"; `log.smbd` showed `canonicalize_connect_path failed`, and AVCs showed `smbd_t` denied `search` on `unlabeled_t`, first `/tank`, then `/tank/files`. A fresh `mkfs.btrfs` root has no SELinux label and the subvolumes inherit that. `restorecon -v /tank` (→ `default_t`) got smbd past `/tank` in the owner's VM, so `default_t` is searchable. Fix: step 1.7 now runs a non-recursive `restorecon` on `/tank` and the five subvolumes; Troubleshooting entry added. Container tests can't catch this (no SELinux). **Confirmed by the owner:** after labelling the subvolumes the share opens and files can be created.
- **Gitea unreachable in the browser** after the Tailscale reset. **Cause (owner):** `.env` still had the old run's `TS_IP`; with `ip_nonlocal_bind` Docker binds it without error, so Gitea runs but is unreachable. Steps 1.5 and 1.9 now say not to reuse the IP, the `ss` check compares against `tailscale ip -4`, and the Tailscale troubleshooting entry points to updating `TS_IP`.
- **KDE:** step 1.11 now has Dolphin steps for the network drive.
- **Open:** `maintenance.md` and `troubleshooting.md` still have multi-command blocks; split them the same way when next touched.
- **Next:** unchanged from 2026-12-18.

### 2026-12-18 (documentation as a book)

- **Done:** `docs/`, an mdBook. `vm/README.md` moved to `docs/src/vm/`, one sub-chapter per step, commands unchanged; its step N is now step 1.N. `vm/` is gone: where older entries say `vm/README.md`, read `docs/src/vm/`. After the owner's review: concept chapters and most diagrams removed, guides per machine instead of per phase, storage rewritten as plain explanations, new maintenance and troubleshooting chapters. README, `.gitignore` (`docs/book/`) and the conventions above updated.
- **Decisions:** the owner installs mdBook with cargo. Mermaid 12.4.1 (MIT, 5.7 MB) is stored in `docs/assets/` so the book works offline. The differences from the spec are listed only in the 2026-12-17 entry; updating the spec still waits for the owner's OK.
- **Tested:** see the spec's Tested section, 2026-12-18. Clean-up done.
- **UNVERIFIED:** the troubleshooting procedures (dead drive, Gitea rollback, reinstall with existing `.snapshots`), to be tried in the VM.
- **Found:** `/etc/homeserver/host.env` and `gitea/.env` are in neither the repo nor the backup. The maintenance chapter says to keep copies in a password manager; the real-machine guide should make that a step.
- **Settings friction:** the `mdbook` deny rule also seems to block Bash commands that only contain an `mdbook …` line as text; use the file editing tools for those.
- **Open:** everything open in the 2026-12-17 entry, including what the owner checks while following the VM guide.
- **Next:** owner runs the VM guide and reports results; then the test machine and real machine guides (placeholders in `SUMMARY.md`) and `downloads/`.

### 2026-12-17 (VM implementation)

- **Done:** `.gitignore`; `host/` (fstab line, `dnf/automatic.conf`, sysctl, Docker drop-in, new `docker/daemon.json`, lid config, systemd units and timers incl. new `notify-failure@.service`, `bin/tank-health.sh`, `bin/tank-backup.sh`, `smb.conf`); `gitea/compose.yaml`; `vm/README.md` (step-by-step VMware guide, incl. the Samba network drive, phone/PC over Tailscale and practice runs); README status; spec's Tested section. The two `.env.example` templates were handed to the owner from the scratchpad: the `Read(.env.*)` deny rule also blocks agents from writing them.
- **Tested:** see the spec's Tested section, 2026-12-17 (Gitea 28.4-rootless stack, Samba 4.25.3 config, Fedora 45 packages/configs/repos, shellcheck, `systemd-analyze verify`). Clean-up done; no `claude-test` leftovers; test-only images removed.
- **Differences from the spec** (spec update waits for the owner's OK):
  1. Gitea: `docker.gitea.com/gitea:28.4-rootless` instead of `gitea:1.26` (rootless, per the owner's "proceed as per spec" and its non-root rule); config and data in `/tank/appdata/gitea/{config,data}`, repos in `/tank/git/gitea`; install locked, `SECRET_KEY` in `.env`, admin created with the CLI; registration off, sign-in required; `cap_drop: ALL`, `no-new-privileges`; `ROOT_URL` is plain http over the tailnet.
  2. `host/docker/daemon.json`: `"selinux-enabled": true` (without it `:Z` does nothing on Docker CE) and `journald` logging (default `json-file` never rotates).
  3. `tank-health.sh`: checks that `/tank` is mounted, reads member devices from `/sys/fs/btrfs/<fsid>/devices/`, `SMART_CHECK` and `SMARTCTL_ARGS` settings.
  4. Scrub and backup units notify through `OnFailure=notify-failure@%n.service`; backup sets `RESTIC_CACHE_DIR`; backup runs at 03:00.
  5. Host settings file: `/etc/homeserver/host.env`, from `host/.env.example`.
  6. Samba shares `/tank/files/share`, not `/tank/files` (keeps `samba_share_t` relabelling off snapper's read-only `.snapshots`). Tailnet-only through firewalld (`tailscale0` trusted, no samba service in the LAN zone), not Samba's `interfaces`/`bind interfaces only`, which would miss `tailscale0` at boot. NetBIOS off, port 445 only. Samba was added to the VM phase at the owner's request.
- **UNVERIFIED, the owner checks while following `vm/README.md`:** `selinux-enabled` working with docker-ce on Fedora 45 (`name=selinux`, `container_t`); VMware SATA disk by-id names; Gitea over HTTP and SSH from PC and phone; Samba from Windows/macOS/Linux/iOS/Android over Tailscale and blocked from the LAN; reboot order; the degraded-mount practice (does `LABEL=tank` resolve with a disk missing); `python3` on Fedora Server for the MagicDNS one-liner; Fedora 45 installer screens; VMware's guest OS list.
- **Defaults used for earlier open questions:** Cockpit only (no RDP); Tailscale name `nas`; NAT networking; backups optional, to a local practice repo. Owner to confirm rootless Gitea.
- **Settings friction:** `curl` deny blocks HTTP checks against test containers; `.env.*` deny blocks writing templates. The owner may narrow these (e.g. allow `curl http://127.0.0.1:*`, deny only `.env` and `.env.local`).
- **Watch:** Gitea 28 routes mirrors through an internal proxy with new egress rules; check when setting up push mirrors to Bitbucket or Azure Repos.
- **Next:** owner runs `vm/README.md` and reports results; record them, fix the guide; then the real-machine guide and `downloads/` (gluetun needs a root exception).

### 2026-12-16 (review session)

- **Done:** reviewed the repo; no repo files changed. Owner decisions: `SPEC.md` is a concept, not a blueprint; phase 1 runs in **VMware Workstation** on a separate, clean device; `docker` allowed in `.claude/settings.json`; `.gitignore` gets added when needed. A `claude-test-fedora` (`fedora:45`) run was interrupted before giving results; container and image removed.
- **Checked against upstream docs, not yet tested** (log in the spec's Tested section once tested):
  - Gitea dropped the `1.` prefix: 1.27.3 was followed by 28.0.0 (2026-09-30); current is 28.4.0 (2026-11-15). Docker Hub `gitea/gitea` has `28.4`, `28.4-rootless`, `28.4.0`, `latest`; `1.26` is stale (last 1.26.4, June 2026). Pin `28.4` / `28.4-rootless`, not `1.26`. Third-party write-ups list 28.0 breaking changes (`[server] DOMAIN` dropped in favour of `ROOT_URL`, self-registration off by default, Git ≥ 2.25); check the official changelog.
  - Gitea rootless image (docs, plus the `release/v1.26` app.ini template, recheck for 28.4): data `/var/lib/gitea`, config `/etc/gitea`, built-in SSH server only, repos `/var/lib/gitea/git/repositories`, LFS `/var/lib/gitea/git/lfs`, SQLite `/var/lib/gitea/data/gitea.db`. Runs as 1000:1000 by default or as `user:`; host folders must be owned by that UID. Rootless and rootful data layouts aren't interchangeable. UNVERIFIED: internal SSH port (believed 2222).
  - Docker docs: Fedora 43–45 supported; `dnf config-manager addrepo --from-repofile https://download.docker.com/linux/fedora/docker-ce.repo`; `dnf install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin`; `systemctl enable --now docker`.
  - UNVERIFIED: Tailscale's package page still shows the dnf4 form `dnf config-manager --add-repo .../stable/fedora/tailscale.repo`; on Fedora 45's dnf5 it should be `addrepo --from-repofile`.
- **Still to verify** (throwaway containers unless noted): `dnf5-automatic` config file location and keys; snapper `set-config` keys and timer names; `btrfs device stats --check`; Docker and Tailscale repos have Fedora 45 packages; `RequiresMountsFor=/tank` with `nofail` (systemd docs); whether `:Z` and `restorecon -R` fail on read-only snapper snapshots inside the labelled folder; VMware virtual disk `/dev/disk/by-id` names per controller type (SATA/SCSI/NVMe, `disk.EnableUUID`), which the owner checks in the VM.
- **Review findings to resolve during implementation:**
  1. The `git` subvolume is unused: the spec's Gitea example mounts only `/tank/appdata/gitea`, so repos land in `appdata`. Mount repos from a subfolder such as `/tank/git/gitea`, never a subvolume root (snapper's `.snapshots` lives there; see the relabel item above).
  2. Samba shares `/tank/files`, the subvolume root, so the same relabel problem applies; share a subfolder or keep `restorecon` off `.snapshots`.
  3. Non-root rule vs images: the standard Gitea image starts as root (s6 + OpenSSH) and runs only the app as `USER_UID`; `-rootless` runs everything as one UID. gluetun needs root plus `NET_ADMIN`; linuxserver images start as root, then drop to `PUID`. Proposal: rootless Gitea; rule becomes "the app process never runs as root; images that must start as root are listed as exceptions". Waiting on the owner.
  4. `tank-health.sh`: `ata-*` matches nothing in the VM or behind USB, so the literal glob reaches `smartctl` and triggers a false alert every day. Fix: `nullglob`, take devices from `/sys/fs/btrfs/<uuid>/devices/`, a `SMART_CHECK=no` switch for the VM, `-d sat` for USB.
  5. `.gitignore` is in the spec layout but missing; add it before any `.env` exists.
  6. Gitea database type isn't stated (assume SQLite). Samba is missing from the README's install order.
- **VM vs real machine:** the same `host/` and stack files serve both; only these steps differ, so `vm/README.md` is a standalone copy of the install guide with them swapped in:

  | Area | VMware VM (phase 1) | Real machine (phases 2–3) |
  | --- | --- | --- |
  | Machine | VM: Fedora 64-bit guest, about 2 vCPU, 4 GB RAM, 40 GB boot disk | Laptop, then tower |
  | Data drives | Two small virtual disks, no burn-in | Real drives, burn-in first |
  | Disk names | By-id names depend on the virtual controller; check `ls -l /dev/disk/by-id` | `ata-*` on SATA/HBA, `usb-*` in the enclosure |
  | SMART | Not available; health check skips it | On; `-d sat` behind USB bridges |
  | Extras | open-vm-tools; VMware snapshots before risky steps; practise a drive failure by removing a virtual disk | Lid and battery settings (laptop only) |
  | Network | NAT or bridged (Tailscale works with both) | Wired Ethernet |
  | Offsite backup | Optional, test bucket or skip | Required |
- **Open questions for the owner:** RDP or Cockpit only; rootless Gitea yes/no; the VM's Tailscale name (`nas`, deleted before phase 2, or `nas-vm`); VM network NAT or bridged; offsite backups in the VM or not; where the real-machine guide lives (e.g. `INSTALL.md`).
- **Next:** VM implementation: `.gitignore`, `host/`, `gitea/` (pinned 28.4), `vm/README.md` for VMware Workstation, the real-machine guide. Verify the items above in throwaway containers and log the results in the spec. `downloads/` and Samba come later.

### 2026-12-16

- **Done:** spec drafted and exported to `SPEC.md` (Fedora Server, btrfs raid1, Gitea, Tailscale-only access). Repo created with `README.md`, `SPEC.md`, `CLAUDE.md`. No implementation files yet.
- **Phase:** 1, a Fedora Server VM on the main PC.
- **To verify before implementing:** the Gitea image tag `docker.gitea.com/gitea:1.26`; the `dnf5-automatic` keys in `/etc/dnf/automatic.conf`; the snapper `set-config` timeline keys; the `RequiresMountsFor=/tank` drop-in behaviour together with `nofail`.
- **Open questions for the owner:** remote desktop (RDP) on the server, or Cockpit only.
- **Next:** implement `host/` and the `gitea/` stack per the spec.
