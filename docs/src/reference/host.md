# Host settings

## Security updates

`host/dnf/automatic.conf`

```ini
{{#include ../../../host/dnf/automatic.conf}}
```

## sysctl

`host/sysctl.d/99-homeserver.conf`

```ini
{{#include ../../../host/sysctl.d/99-homeserver.conf}}
```

## Mounting `tank`

`host/fstab.tank`

```text
{{#include ../../../host/fstab.tank}}
```

## Docker

`host/docker/daemon.json`

```json
{{#include ../../../host/docker/daemon.json}}
```

`host/docker.service.d/override.conf`

```ini
{{#include ../../../host/docker.service.d/override.conf}}
```

## Laptop lid (test machine only)

`host/logind.conf.d/lid.conf`

```ini
{{#include ../../../host/logind.conf.d/lid.conf}}
```
