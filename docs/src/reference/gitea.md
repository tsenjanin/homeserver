# Gitea stack

Set up in [step 1.9](../vm/09-gitea.md). The database and settings live in `/tank/appdata/gitea`, the repositories in `/tank/git/gitea`.

## Settings

`gitea/.env` starts as a copy of `gitea/.env.example`. Compose refuses to start while a variable is missing.

| Variable | Value |
| --- | --- |
| `TS_IP` | The server's Tailscale IP, `100.x.y.z` |
| `TS_DOMAIN` | Its MagicDNS name, `nas.<tailnet>.ts.net` |
| `USER_UID`, `USER_GID` | The user the container runs as, from `id` |
| `GITEA_SECRET_KEY` | Generated once; encrypts secrets in the database |

## Compose file

`gitea/compose.yaml`

```yaml
{{#include ../../../gitea/compose.yaml}}
```
