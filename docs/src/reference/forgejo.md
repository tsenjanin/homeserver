# Forgejo stack

Set up in [step 1.9](../vm/09-forgejo.md). The database and settings live in `/tank/appdata/forgejo`, the repositories in `/tank/git/forgejo`.

## Settings

`forgejo/.env` starts as a copy of `forgejo/.env.example`. Compose refuses to start while a variable is missing.

| Variable | Value |
| --- | --- |
| `TS_IP` | The server's Tailscale IP, `100.x.y.z` |
| `TS_DOMAIN` | Its MagicDNS name, `nas.<tailnet>.ts.net` |
| `USER_UID`, `USER_GID` | The user the container runs as, from `id` |
| `FORGEJO_SECRET_KEY` | Generated once; encrypts secrets in the database |

## Compose file

`forgejo/compose.yaml`

```yaml
{{#include ../../../forgejo/compose.yaml}}
```
