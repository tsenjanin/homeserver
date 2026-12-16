# CLAUDE.md

Rules for Claude and any other AI agent working in this repo, plus the handoff log between sessions. Read this whole file at the start of every session, and update **Session handoff** before ending one, following rule 7.

## What this repo is

The spec and implementation for a private home server. `SPEC.md` is the source of truth for what gets built and why. Implementations (compose files, host configs, scripts, systemd units) follow it. If an implementation needs to differ from the spec, say so and propose the spec change; never diverge silently.

## Rules

### 1. The owner does everything

The owner runs, deploys and changes everything. Agents only write files in this repo: markdown and implementation files.

Agents never connect to, start, stop or modify the owner's VMs, the server, or any other machine of theirs, and never deploy, install or apply anything. Don't commit or push unless asked.

### 2. Containers are tested in temporary containers only

All container testing happens in temporary containers created for the test, never in containers, volumes or networks the owner created.

- Name everything with a `claude-test-` prefix, e.g. `docker compose -p claude-test-gitea up -d`.
- Don't publish ports the real stack uses, and don't mount real data paths (`/tank`, the owner's home) or the owner's `.env` files. Use temporary folders and test values.

### 3. Never run anything on the owner's machine

Don't start the stack, the apps or the scripts on the host, and don't change host settings (packages, services, firewall, SELinux, fstab, sysctl, users). The owner runs everything. Temporary test containers under rule 2 are the only exception.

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

## Session handoff

Newest first. Keep each entry short: what changed, what was tested, what's open, what's next. New entries are added through rule 7.

### 2026-12-16

- **Done:** spec drafted and exported to `SPEC.md` (Fedora Server, btrfs raid1, Gitea, Tailscale-only access). Repo created with `README.md`, `SPEC.md`, `CLAUDE.md`. No implementation files yet.
- **Phase:** 1, a Fedora Server VM on the main PC.
- **To verify before implementing:** the Gitea image tag `docker.gitea.com/gitea:1.26`; the `dnf5-automatic` keys in `/etc/dnf/automatic.conf`; the snapper `set-config` timeline keys; the `RequiresMountsFor=/tank` drop-in behaviour together with `nofail`.
- **Open questions for the owner:** remote desktop (RDP) on the server, or Cockpit only.
- **Next:** implement `host/` and the `gitea/` stack per the spec.
