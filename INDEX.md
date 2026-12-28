# Index

Map of every file in this repository. Stacks and legacy files are grouped by folder.

---

## Top level

| File | Description |
|---|---|
| [.gitignore](.gitignore) | Ignores rendered .env files and local state |
| [.gitleaks.toml](.gitleaks.toml) | Secret-scan configuration |
| [INDEX.md](INDEX.md) | This file |
| [README.md](README.md) | Overview: architecture, deployment, security, service matrix, storage |

---

## Docs - `docs/`

| File | Description |
|---|---|
| [docs/INDEX.md](docs/INDEX.md) | Overview of the documents in this folder |
| [docs/architecture.md](docs/architecture.md) | Host, guests, storage, network and routing |
| [docs/data-protection.md](docs/data-protection.md) | Datasets, snapshot policy, off-site backups (homelab and VPS), restores, what is not covered yet |
| [docs/gitops-pipeline.md](docs/gitops-pipeline.md) | Komodo, OpenBao rendering, Renovate, Trivy, health checks, adding a stack |
| [docs/security.md](docs/security.md) | Security layers and deliberate non-decisions |
| [docs/monitoring.md](docs/monitoring.md) | Metrics, logs and alerts: parts, decisions, lessons |
| [docs/resilience.md](docs/resilience.md) | Hanging apps, memory limits, lessons from the rollout |
| [docs/memory-limits.md](docs/memory-limits.md) | The limit of every app and why, and what has none on purpose |
| [docs/media-stack.md](docs/media-stack.md) | Arr suite + Emby notes |
| [docs/productivity-services.md](docs/productivity-services.md) | Files, notes, passwords, chat (Matrix), planning: what each stack is, sign-in, clients |
| [docs/nextcloud-update-guide.md](docs/nextcloud-update-guide.md) | Post-update steps, failure diagnosis |

---

## Stacks - `stacks/`

Each folder: `compose.yaml` (sanitized, pinned images) and `.env.example` (keys only, values in OpenBao).

| Stack | Files |
|---|---|
| [affine](stacks/affine/) | [.env.example](stacks/affine/.env.example), [compose.yaml](stacks/affine/compose.yaml), [render/config.json](stacks/affine/render/config.json), [render/render-config.mjs](stacks/affine/render/render-config.mjs) |
| [authentik](stacks/authentik/) | [.env.example](stacks/authentik/.env.example), [README.md](stacks/authentik/README.md), [blueprints/access.yaml](stacks/authentik/blueprints/access.yaml), [blueprints/grafana.yaml](stacks/authentik/blueprints/grafana.yaml), [blueprints/matrix-invites.yaml](stacks/authentik/blueprints/matrix-invites.yaml), [compose.yaml](stacks/authentik/compose.yaml) |
| [bentopdf](stacks/bentopdf/) | [.env.example](stacks/bentopdf/.env.example), [compose.yaml](stacks/bentopdf/compose.yaml) |
| [bookstack](stacks/bookstack/) | [.env.example](stacks/bookstack/.env.example), [compose.yaml](stacks/bookstack/compose.yaml) |
| [boox](stacks/boox/) | [.env.example](stacks/boox/.env.example), [bookkeep/fix-torrents.py](stacks/boox/bookkeep/fix-torrents.py), [compose.yaml](stacks/boox/compose.yaml) |
| [calendar-ce](stacks/calendar-ce/) | [.env.example](stacks/calendar-ce/.env.example), [compose.yaml](stacks/calendar-ce/compose.yaml) |
| [dan-portfolio](stacks/dan-portfolio/) | [.env.example](stacks/dan-portfolio/.env.example), [compose.yaml](stacks/dan-portfolio/compose.yaml) |
| [danvas](stacks/danvas/) | [.env.example](stacks/danvas/.env.example), [compose.yaml](stacks/danvas/compose.yaml) |
| [dockpeek](stacks/dockpeek/) | [.env.example](stacks/dockpeek/.env.example), [compose.yaml](stacks/dockpeek/compose.yaml) |
| [dplaneos-website2](stacks/dplaneos-website2/) | [.env.example](stacks/dplaneos-website2/.env.example), [compose.yaml](stacks/dplaneos-website2/compose.yaml) |
| [emby-arr](stacks/emby-arr/) | [.env.example](stacks/emby-arr/.env.example), [compose.yaml](stacks/emby-arr/compose.yaml), [protonvpn/port-sync.sh](stacks/emby-arr/protonvpn/port-sync.sh) |
| [forgejo](stacks/forgejo/) | [.env.example](stacks/forgejo/.env.example), [compose.yaml](stacks/forgejo/compose.yaml) |
| [homepage](stacks/homepage/) | [.env.example](stacks/homepage/.env.example), [compose.yaml](stacks/homepage/compose.yaml), [config/services.yaml](stacks/homepage/config/services.yaml), [config/settings.yaml](stacks/homepage/config/settings.yaml), [config/widgets.yaml](stacks/homepage/config/widgets.yaml), [config/custom.css](stacks/homepage/config/custom.css), [icons/](stacks/homepage/icons/) |
| [immich](stacks/immich/) | [.env.example](stacks/immich/.env.example), [compose.yaml](stacks/immich/compose.yaml) |
| [interlinea](stacks/interlinea/) | [.env.example](stacks/interlinea/.env.example), [compose.yaml](stacks/interlinea/compose.yaml) |
| [keeptrack](stacks/keeptrack/) | [.env.example](stacks/keeptrack/.env.example), [compose.yaml](stacks/keeptrack/compose.yaml) |
| [linkding](stacks/linkding/) | [.env.example](stacks/linkding/.env.example), [compose.yaml](stacks/linkding/compose.yaml) |
| [matrix](stacks/matrix/) | [.env.example](stacks/matrix/.env.example), [compose.yaml](stacks/matrix/compose.yaml), [invite.sh](stacks/matrix/invite.sh), [render/render.py](stacks/matrix/render/render.py), [render/mas_secrets.py](stacks/matrix/render/mas_secrets.py), [render/mas/mas.yaml.tmpl](stacks/matrix/render/mas/mas.yaml.tmpl), [render/element/config.json.tmpl](stacks/matrix/render/element/config.json.tmpl), [render/livekit/livekit.yaml.tmpl](stacks/matrix/render/livekit/livekit.yaml.tmpl), [render/synapse/homeserver.yaml.tmpl](stacks/matrix/render/synapse/homeserver.yaml.tmpl), [render/synapse/log.config.tmpl](stacks/matrix/render/synapse/log.config.tmpl), [render/web/config.json.tmpl](stacks/matrix/render/web/config.json.tmpl) |
| [memos](stacks/memos/) | [.env.example](stacks/memos/.env.example), [compose.yaml](stacks/memos/compose.yaml) |
| [monitoring](stacks/monitoring/) | [.env.example](stacks/monitoring/.env.example), [alloy/containers.alloy](stacks/monitoring/alloy/containers.alloy), [alloy/host.alloy](stacks/monitoring/alloy/host.alloy), [alloy/logs.alloy](stacks/monitoring/alloy/logs.alloy), [alloy/probes.alloy](stacks/monitoring/alloy/probes.alloy), [alloy/vps.alloy](stacks/monitoring/alloy/vps.alloy), [compose.yaml](stacks/monitoring/compose.yaml), [grafana/dashboards/](stacks/monitoring/grafana/dashboards/), [grafana/provisioning/](stacks/monitoring/grafana/provisioning/) |
| [monitoring-mail](stacks/monitoring-mail/) | [.env.example](stacks/monitoring-mail/.env.example), [alloy/containers.alloy](stacks/monitoring-mail/alloy/containers.alloy), [alloy/host.alloy](stacks/monitoring-mail/alloy/host.alloy), [alloy/logs.alloy](stacks/monitoring-mail/alloy/logs.alloy), [alloy/vps.alloy](stacks/monitoring-mail/alloy/vps.alloy), [compose.yaml](stacks/monitoring-mail/compose.yaml) |
| [navidrome](stacks/navidrome/) | [.env.example](stacks/navidrome/.env.example), [compose.yaml](stacks/navidrome/compose.yaml) |
| [netbox](stacks/netbox/) | [.env.example](stacks/netbox/.env.example), [compose.yaml](stacks/netbox/compose.yaml), [sso.py.example](stacks/netbox/sso.py.example) |
| [newt](stacks/newt/) | [.env.example](stacks/newt/.env.example), [compose.yaml](stacks/newt/compose.yaml) |
| [nextcloud](stacks/nextcloud/) | [.env.example](stacks/nextcloud/.env.example), [compose.yaml](stacks/nextcloud/compose.yaml) |
| [nextexplorer](stacks/nextexplorer/) | [.env.example](stacks/nextexplorer/.env.example), [compose.yaml](stacks/nextexplorer/compose.yaml) |
| [paperless-ngx](stacks/paperless-ngx/) | [.env.example](stacks/paperless-ngx/.env.example), [compose.yaml](stacks/paperless-ngx/compose.yaml) |
| [pinchflat](stacks/pinchflat/) | [.env.example](stacks/pinchflat/.env.example), [compose.yaml](stacks/pinchflat/compose.yaml) |
| [psono](stacks/psono/) | [.env.example](stacks/psono/.env.example), [compose.yaml](stacks/psono/compose.yaml) |
| [searxng](stacks/searxng/) | [.env.example](stacks/searxng/.env.example), [compose.yaml](stacks/searxng/compose.yaml) |
| [stremio](stacks/stremio/) | [.env.example](stacks/stremio/.env.example), [compose.yaml](stacks/stremio/compose.yaml) |
| [stremio-server](stacks/stremio-server/) | [compose.yaml](stacks/stremio-server/compose.yaml) |
| [sure](stacks/sure/) | [.env.example](stacks/sure/.env.example), [compose.yaml](stacks/sure/compose.yaml) |
| [swingmusic](stacks/swingmusic/) | [.env.example](stacks/swingmusic/.env.example), [compose.yaml](stacks/swingmusic/compose.yaml) |
| [tailscale](stacks/tailscale/) | [compose.yaml](stacks/tailscale/compose.yaml), [config/serve.json](stacks/tailscale/config/serve.json) |
| [traefik-internal](stacks/traefik-internal/) | [.env.example](stacks/traefik-internal/.env.example), [compose.yaml](stacks/traefik-internal/compose.yaml), [gen.py](stacks/traefik-internal/gen.py), [config/traefik.yml](stacks/traefik-internal/config/traefik.yml) |
| [trilium](stacks/trilium/) | [.env.example](stacks/trilium/.env.example), [compose.yaml](stacks/trilium/compose.yaml) |
| [typehaus](stacks/typehaus/) | [.env.example](stacks/typehaus/.env.example), [compose.yaml](stacks/typehaus/compose.yaml) |
| [vaultwarden](stacks/vaultwarden/) | [.env.example](stacks/vaultwarden/.env.example), [compose.yaml](stacks/vaultwarden/compose.yaml) |
| [wallos](stacks/wallos/) | [.env.example](stacks/wallos/.env.example), [compose.yaml](stacks/wallos/compose.yaml) |

Grafana dashboards and alert rules as code: [stacks/monitoring/grafana/](stacks/monitoring/grafana/) - explained in [docs/monitoring.md](docs/monitoring.md)

Route generator: [stacks/traefik-internal/gen.py](stacks/traefik-internal/gen.py) - Route table generator: one table decides authentik per app

---

## Platform - `platform/`

| File | Description |
|---|---|
| [platform/aws/openbao-unseal.yaml](platform/aws/openbao-unseal.yaml) | CloudFormation: KMS key, least-privilege IAM user, email on every key use |
| [platform/docker-vm/bao-render-env](platform/docker-vm/bao-render-env) | Render .env files from OpenBao (literal values, atomic writes, --check mode) |
| [platform/docker-vm/90-inotify.conf](platform/docker-vm/90-inotify.conf) | Kernel setting: more file watchers per user |
| [platform/docker-vm/container-heal](platform/docker-vm/container-heal) | Restart apps whose health check fails for 10 minutes, with limits against restart loops |
| [platform/docker-vm/container-heal.conf](platform/docker-vm/container-heal.conf) | The apps it may restart |
| [platform/docker-vm/container-heal.service](platform/docker-vm/container-heal.service) | Runs container-heal |
| [platform/docker-vm/container-heal.timer](platform/docker-vm/container-heal.timer) | Every minute |
| [platform/docker-vm/daemon.json](platform/docker-vm/daemon.json) | Docker daemon: log rotation, address pools off the LAN range |
| [platform/docker-vm/docker-block-bao.service](platform/docker-vm/docker-block-bao.service) | Firewall rule: containers cannot reach OpenBao |
| [platform/docker-vm/komodo-bao-watch](platform/docker-vm/komodo-bao-watch) | Redeploy stacks whose secrets changed in OpenBao |
| [platform/docker-vm/komodo-bao-watch.service](platform/docker-vm/komodo-bao-watch.service) | Runs komodo-bao-watch |
| [platform/docker-vm/komodo-bao-watch.timer](platform/docker-vm/komodo-bao-watch.timer) | Every 5 minutes |
| [platform/docker-vm/komodo-compose](platform/docker-vm/komodo-compose) | Compose wrapper that masks secret values in Komodo's logs |
| [platform/docker-vm/komodo-postdeploy](platform/docker-vm/komodo-postdeploy) | Komodo post_deploy: wait until all containers are running, healthy, stable |
| [platform/docker-vm/komodo-render-watch](platform/docker-vm/komodo-render-watch) | Komodo pre/post deploy hooks: restart containers whose rendered config files changed |
| [platform/docker-vm/komodo-predeploy](platform/docker-vm/komodo-predeploy) | Komodo pre_deploy: render the stack's .env from OpenBao |
| [platform/docker-vm/komodo-redact.py](platform/docker-vm/komodo-redact.py) | Masking used by komodo-compose |
| [platform/github/renovate.json](platform/github/renovate.json) | Renovate: pinned digests, grouped refreshes, DB majors blocked |
| [platform/github/scripts/scan-pr-images.sh](platform/github/scripts/scan-pr-images.sh) | Pairs old/new images, fails only on newly introduced CRITICAL CVEs |
| [platform/github/workflows/renovate.yml](platform/github/workflows/renovate.yml) | Weekly Renovate run (GitHub Actions) |
| [platform/github/workflows/trivy.yml](platform/github/workflows/trivy.yml) | Trivy check of changed images on PRs |
| [platform/komodo/compose.yaml](platform/komodo/compose.yaml) | Komodo Core + MongoDB |
| [platform/komodo/set-postdeploy.sh](platform/komodo/set-postdeploy.sh) | Add the post-deploy hook to every Komodo stack that lacks it |
| [platform/openbao/bao-roundtrip-check.sh](platform/openbao/bao-roundtrip-check.sh) | Verify rendered .env files match OpenBao |
| [platform/openbao/bao-snapshot](platform/openbao/bao-snapshot) | Daily Raft snapshot with a snapshot-only AppRole |
| [platform/openbao/bao-snapshot.service](platform/openbao/bao-snapshot.service) | Runs bao-snapshot |
| [platform/openbao/bao-snapshot.timer](platform/openbao/bao-snapshot.timer) | Daily |
| [platform/openbao/nftables.conf](platform/openbao/nftables.conf) | OpenBao LXC firewall |
| [platform/openbao/openbao.hcl](platform/openbao/openbao.hcl) | OpenBao config: Raft, TLS, AWS KMS auto-unseal, audit device |
| [platform/openbao/policies/admin.hcl](platform/openbao/policies/admin.hcl) | Policy for the admin user |
| [platform/openbao/policies/raft-snapshot.hcl](platform/openbao/policies/raft-snapshot.hcl) | Policy for the snapshot AppRole: Raft snapshots only |
| [platform/openbao/policies/stacks-read.hcl](platform/openbao/policies/stacks-read.hcl) | Policy for the Docker host: read stack secrets only |
| [platform/proxmox/sanoid.conf](platform/proxmox/sanoid.conf) | ZFS snapshot policy |
| [platform/proxmox/README.md](platform/proxmox/README.md) | Host settings: thin-pool autoextend, web UI certificate (ACME DNS-01), subscription notice, graphical VM consoles |
| [platform/proxmox/pve-nosub](platform/proxmox/pve-nosub) | Removes the subscription dialog; leaves the file alone if the code changed |
| [platform/proxmox/99pve-nosub](platform/proxmox/99pve-nosub) | apt hook: re-applies pve-nosub after package updates |
| [platform/access/README.md](platform/access/README.md) | Access LXC: second newt as fallback way in, design and lessons |
| [platform/access/create-access-lxc.sh](platform/access/create-access-lxc.sh) | Creates the LXC on the host (refuses taken IDs and addresses) |
| [platform/access/setup-inside.sh](platform/access/setup-inside.sh) | Installs newt (checksum-verified), firewall, automatic updates; reachability checks |
| [platform/access/nftables.conf](platform/access/nftables.conf) | Nothing in; out only DNS, the two admin UIs and the internet |
| [platform/access/newt.service](platform/access/newt.service) | Sandboxed newt, starts only with the firewall active |
| [platform/proxmox/backup/homelab-backup](platform/proxmox/backup/homelab-backup) | Off-site backup: consistent ZFS snapshots, read-only zvol clone, restic upload, retention, check |
| [platform/proxmox/backup/env.example](platform/proxmox/backup/env.example) | Backup settings; the target is one line |
| [platform/proxmox/backup/homelab-backup.service](platform/proxmox/backup/homelab-backup.service) | Backup run, mails on failure |
| [platform/proxmox/backup/homelab-backup.timer](platform/proxmox/backup/homelab-backup.timer) | Nightly |
| [platform/proxmox/backup/homelab-backup-check.service](platform/proxmox/backup/homelab-backup-check.service) | restic check reading a sample of the stored data |
| [platform/proxmox/backup/homelab-backup-check.timer](platform/proxmox/backup/homelab-backup-check.timer) | Weekly |
| [platform/proxmox/backup/homelab-backup-failed.service](platform/proxmox/backup/homelab-backup-failed.service) | Mail on failure only |
| [platform/proxmox/monitoring/config.alloy](platform/proxmox/monitoring/config.alloy) | Alloy on the host: metrics and journal to the monitoring stack |
| [platform/proxmox/monitoring/homelab-metrics](platform/proxmox/monitoring/homelab-metrics) | SMART values, ZFS pools, thin pool, disks of all guests, OpenBao sealed or not |
| [platform/proxmox/monitoring/homelab-metrics.service](platform/proxmox/monitoring/homelab-metrics.service) | Runs homelab-metrics |
| [platform/proxmox/monitoring/homelab-metrics.timer](platform/proxmox/monitoring/homelab-metrics.timer) | Every 5 minutes |
| [platform/proxmox/monitoring/install.sh](platform/proxmox/monitoring/install.sh) | Installs or updates the collectors |

---

## VPS edge - `infrastructure/`

| File | Description |
|---|---|
| [infrastructure/networking/pangolin/README.md](infrastructure/networking/pangolin/README.md) | The Pangolin edge: components, traffic flow, raw TCP/UDP resources, hardening, backup, lessons |
| [infrastructure/networking/traefik/README.md](infrastructure/networking/traefik/README.md) | The two Traefik layers (VPS edge and internal) and why there are two |
| [infrastructure/security/crowdsec/README.md](infrastructure/security/crowdsec/README.md) | CrowdSec on the VPS: engine, fail-open bouncer, CGNAT home allowlist, rollout |
| [infrastructure/networking/pangolin/vps/docker-compose.yml](infrastructure/networking/pangolin/vps/docker-compose.yml) | Compose file of the VPS: Pangolin, Gerbil, Traefik, CrowdSec |
| [infrastructure/networking/pangolin/vps/traefik-dynamic-crowdsec.yml](infrastructure/networking/pangolin/vps/traefik-dynamic-crowdsec.yml) | Bouncer middleware: stream mode, fail-open, no trusted forwarded headers |
| [infrastructure/networking/pangolin/vps/crowdsec-profiles.yaml](infrastructure/networking/pangolin/vps/crowdsec-profiles.yaml) | CrowdSec profiles: ban only, 4 hours |
| [infrastructure/networking/pangolin/vps/crowdsec-home.sh](infrastructure/networking/pangolin/vps/crowdsec-home.sh) | Keeps the home line (newt endpoint from Pangolin's DB) on the CrowdSec allowlist |
| [infrastructure/networking/pangolin/vps/fail2ban-10-local.conf](infrastructure/networking/pangolin/vps/fail2ban-10-local.conf) | Fail2Ban sshd jail with escalating ban times, Tailscale range exempt |
| [infrastructure/networking/pangolin/vps/sshd-10-hardening.conf](infrastructure/networking/pangolin/vps/sshd-10-hardening.conf) | SSH limits: auth tries, login grace time |
| [infrastructure/networking/pangolin/vps/logrotate-pangolin-traefik](infrastructure/networking/pangolin/vps/logrotate-pangolin-traefik) | Daily rotation of the Traefik access log |
| [infrastructure/networking/pangolin/vps/backup/pangolin-backup](infrastructure/networking/pangolin/vps/backup/pangolin-backup) | Hourly restic backup: consistent SQLite copy, quick_check, upload, retention, check |
| [infrastructure/networking/pangolin/vps/backup/env.example](infrastructure/networking/pangolin/vps/backup/env.example) | Backup settings; the target is one line |
| [infrastructure/networking/pangolin/vps/backup/pangolin-backup.service](infrastructure/networking/pangolin/vps/backup/pangolin-backup.service) | Backup run, mails on failure |
| [infrastructure/networking/pangolin/vps/backup/pangolin-backup.timer](infrastructure/networking/pangolin/vps/backup/pangolin-backup.timer) | Hourly |
| [infrastructure/networking/pangolin/vps/backup/pangolin-backup-check.service](infrastructure/networking/pangolin/vps/backup/pangolin-backup-check.service) | restic check reading all stored data |
| [infrastructure/networking/pangolin/vps/backup/pangolin-backup-check.timer](infrastructure/networking/pangolin/vps/backup/pangolin-backup-check.timer) | Weekly |
| [infrastructure/networking/pangolin/vps/backup/pangolin-backup-failed.service](infrastructure/networking/pangolin/vps/backup/pangolin-backup-failed.service) | Mails the journal excerpt when the backup or check fails |
| [infrastructure/networking/pangolin/vps/backup/mail-relay-setup.sh](infrastructure/networking/pangolin/vps/backup/mail-relay-setup.sh) | Local postfix relay (loopback only, TLS required) for failure mails |
| [infrastructure/networking/pangolin/vps/coturn/compose.yaml](infrastructure/networking/pangolin/vps/coturn/compose.yaml) | TURN relay for 1:1 Matrix calls |
| [infrastructure/networking/pangolin/vps/coturn/turnserver.conf](infrastructure/networking/pangolin/vps/coturn/turnserver.conf) | coturn settings: time-limited credentials, no relaying into private networks |
| [infrastructure/networking/pangolin/monitoring/config.alloy](infrastructure/networking/pangolin/monitoring/config.alloy) | Alloy on the VPS: metrics, journal and container logs, sent home through Tailscale |
| [infrastructure/networking/pangolin/monitoring/pangolin-vps-metrics](infrastructure/networking/pangolin/monitoring/pangolin-vps-metrics) | Container values, list of log files and tunnel state; spares Alloy the access to Docker |
| [infrastructure/networking/pangolin/monitoring/pangolin-vps-metrics.service](infrastructure/networking/pangolin/monitoring/pangolin-vps-metrics.service) | Runs pangolin-vps-metrics |
| [infrastructure/networking/pangolin/monitoring/pangolin-vps-metrics.timer](infrastructure/networking/pangolin/monitoring/pangolin-vps-metrics.timer) | Every minute |
| [infrastructure/networking/pangolin/monitoring/alloy-10-limits.conf](infrastructure/networking/pangolin/monitoring/alloy-10-limits.conf) | Memory limit and rights of Alloy |
| [infrastructure/networking/pangolin/monitoring/install.sh](infrastructure/networking/pangolin/monitoring/install.sh) | Installs or updates the collector |

---

## Mail - `infrastructure/mail/`

| File | Description |
|---|---|
| [infrastructure/mail/README.md](infrastructure/mail/README.md) | Self-hosted mail: design, encryption at rest, Stalwart as code, VPS, backup MX, webmail, DNS, backup and portable export, lessons |
| [infrastructure/mail/stalwart/compose.yaml](infrastructure/mail/stalwart/compose.yaml) | Stalwart, pinned, host network, data on the encrypted disk |
| [infrastructure/mail/stalwart/config.json](infrastructure/mail/stalwart/config.json) | Only the data store; everything else is in the plan |
| [infrastructure/mail/stalwart/plan.ndjson](infrastructure/mail/stalwart/plan.ndjson) | Declarative Stalwart settings, applied after every deploy |
| [infrastructure/mail/stalwart/.env.example](infrastructure/mail/stalwart/.env.example) | Keys only (OpenBao kv/stacks/stalwart) |
| [infrastructure/mail/stalwart/stalwart-postdeploy](infrastructure/mail/stalwart/stalwart-postdeploy) | Komodo post-deploy: apply the plan as a localhost-only service account, restart, wait |
| [infrastructure/mail/stalwart/scli](infrastructure/mail/stalwart/scli) | stalwart-cli wrapper for that account |
| [infrastructure/mail/bulwark/compose.yaml](infrastructure/mail/bulwark/compose.yaml) | Bulwark webmail (JMAP), no secrets |
| [infrastructure/mail/vps/haproxy.cfg](infrastructure/mail/vps/haproxy.cfg) | TCP pass-through per port, PROXY v2 to the tunnel address |
| [infrastructure/mail/vps/hostfw.nft](infrastructure/mail/vps/hostfw.nft) | VPS firewall in its own nftables table |
| [infrastructure/mail/vps/postfix-main.cf](infrastructure/mail/vps/postfix-main.cf) | Outbound-only Postfix: DANE, 5-day queue, fallback relay |
| [infrastructure/mail/vps/wg0.conf.template](infrastructure/mail/vps/wg0.conf.template) | WireGuard server side (home dials in) |
| [infrastructure/mail/vps/setup.sh](infrastructure/mail/vps/setup.sh) | Sets up the VPS (firewall, WireGuard, unbound, Postfix, HAProxy) |
| [infrastructure/mail/vps/postfix-10-wg.conf](infrastructure/mail/vps/postfix-10-wg.conf) | Postfix starts after the tunnel |
| [infrastructure/mail/vps/haproxy-10-wg.conf](infrastructure/mail/vps/haproxy-10-wg.conf) | HAProxy starts after the tunnel |
| [infrastructure/mail/vps/backup-mx/install.sh](infrastructure/mail/vps/backup-mx/install.sh) | Backup MX: firewall, certificate, Postfix maps and listener, HAProxy |
| [infrastructure/mail/vps/backup-mx/master.cf.snippet](infrastructure/mail/vps/backup-mx/master.cf.snippet) | Backup-MX listener on 127.0.0.1:2525, hand-off transport home, copy pipe |
| [infrastructure/mail/vps/backup-mx/recipients](infrastructure/mail/vps/backup-mx/recipients) | The only addresses the backup MX accepts |
| [infrastructure/mail/vps/backup-mx/transport](infrastructure/mail/vps/backup-mx/transport) | Queued mail goes home through HAProxy; copies to the pipe |
| [infrastructure/mail/vps/backup-mx/bcc](infrastructure/mail/vps/backup-mx/bcc) | Which recipients get a copy to the second mailbox |
| [infrastructure/mail/vps/backup-mx/backup-mx-copy](infrastructure/mail/vps/backup-mx/backup-mx-copy) | Wraps the original as an attachment: "[via backup] <subject>" |
| [infrastructure/mail/vps/gatus/compose.yaml](infrastructure/mail/vps/gatus/compose.yaml) | Gatus: watches the homelab from outside |
| [infrastructure/mail/vps/gatus/config/config.yaml](infrastructure/mail/vps/gatus/config/config.yaml) | What Gatus checks and when it mails |
| [infrastructure/mail/vps/gatus/install.sh](infrastructure/mail/vps/gatus/install.sh) | Installs or updates Gatus |
| [infrastructure/mail/vps/monitoring/config.alloy](infrastructure/mail/vps/monitoring/config.alloy) | Alloy on the mail VPS: metrics and journal, sent home through WireGuard |
| [infrastructure/mail/vps/monitoring/mail-vps-metrics](infrastructure/mail/vps/monitoring/mail-vps-metrics) | Postfix queue, WireGuard handshake, HAProxy's view of the mail server |
| [infrastructure/mail/vps/monitoring/mail-vps-metrics.service](infrastructure/mail/vps/monitoring/mail-vps-metrics.service) | Runs mail-vps-metrics |
| [infrastructure/mail/vps/monitoring/mail-vps-metrics.timer](infrastructure/mail/vps/monitoring/mail-vps-metrics.timer) | Every 5 minutes |
| [infrastructure/mail/vps/monitoring/alloy-10-limits.conf](infrastructure/mail/vps/monitoring/alloy-10-limits.conf) | Memory limit of Alloy |
| [infrastructure/mail/vps/monitoring/install.sh](infrastructure/mail/vps/monitoring/install.sh) | Installs or updates the collector |
| [infrastructure/mail/vm/setup.sh](infrastructure/mail/vm/setup.sh) | Inside VM mail: data disk, WireGuard, Docker, hooks, Periphery |
| [infrastructure/mail/vm/wg0.conf.template](infrastructure/mail/vm/wg0.conf.template) | WireGuard client side, keepalive through CGNAT |
| [infrastructure/mail/vm/docker-10-mailmount.conf](infrastructure/mail/vm/docker-10-mailmount.conf) | Docker refuses to start without /srv/mail mounted |
| [infrastructure/mail/vm/fstab.snippet](infrastructure/mail/vm/fstab.snippet) | Mount of the encrypted data disk |
| [infrastructure/mail/vm/daemon.json](infrastructure/mail/vm/daemon.json) | Docker daemon settings |
| [infrastructure/mail/vm/periphery.config.toml](infrastructure/mail/vm/periphery.config.toml) | Komodo Periphery (outbound mode) |
| [infrastructure/mail/vm/periphery.service](infrastructure/mail/vm/periphery.service) | Periphery unit |
| [infrastructure/mail/vm/mail-export/install.sh](infrastructure/mail/vm/mail-export/install.sh) | Nightly portable Maildir export: isync, folders, timer |
| [infrastructure/mail/vm/mail-export/mbsyncrc](infrastructure/mail/vm/mail-export/mbsyncrc) | Pull-only IMAP → Maildir, never deletes |
| [infrastructure/mail/vm/mail-export/mail-export-pass](infrastructure/mail/vm/mail-export/mail-export-pass) | Reads the export app password from the rendered stack .env |
| [infrastructure/mail/vm/mail-export/mail-export.service](infrastructure/mail/vm/mail-export/mail-export.service) | One run of mbsync |
| [infrastructure/mail/vm/mail-export/mail-export.timer](infrastructure/mail/vm/mail-export/mail-export.timer) | 02:30, before the off-site backup |
| [infrastructure/mail/proxmox/create-mail-storage.sh](infrastructure/mail/proxmox/create-mail-storage.sh) | Creates the encrypted dataset, stores the key in OpenBao, AppRoles |
| [infrastructure/mail/proxmox/create-mail-vm.sh](infrastructure/mail/proxmox/create-mail-vm.sh) | Creates VM 105 (cloud-init, data disk on the encrypted storage) |
| [infrastructure/mail/proxmox/provision-mail-vm.sh](infrastructure/mail/proxmox/provision-mail-vm.sh) | Pushes the VM files in through the guest agent and runs setup.sh |
| [infrastructure/mail/proxmox/mail-unlock](infrastructure/mail/proxmox/mail-unlock) | Boot: key from OpenBao into zfs load-key, then start the VM |
| [infrastructure/mail/proxmox/mail-unlock.service](infrastructure/mail/proxmox/mail-unlock.service) | Runs mail-unlock after the other guests |
| [infrastructure/mail/proxmox/mail-unlock-failed.service](infrastructure/mail/proxmox/mail-unlock-failed.service) | Mail on failure |
| [infrastructure/mail/proxmox/mail-user.yaml](infrastructure/mail/proxmox/mail-user.yaml) | cloud-init for VM mail |
| [platform/openbao/policies/mail-unlock.hcl](platform/openbao/policies/mail-unlock.hcl) | AppRole of the host: read the mail dataset key only |
| [platform/openbao/policies/mail-host.hcl](platform/openbao/policies/mail-host.hcl) | AppRole of VM mail: read the secrets of its own stacks only |

---

## Repository tooling

| File | Description |
|---|---|
| [.github/workflows/secret-scan.yml](.github/workflows/secret-scan.yml) | gitleaks on every push and PR |

---

## Legacy - `legacy/`

Previous setups and designs, not deployed. See [legacy/README.md](legacy/README.md), which also lists the earlier
Pangolin and remote-access guides with a note on each.

- [legacy/.env.example](legacy/.env.example)
- [legacy/README.md](legacy/README.md)
- [legacy/docs/DOCKER-SERVICES.md](legacy/docs/DOCKER-SERVICES.md)
- [legacy/docs/EXECUTIVE_SUMMARY.md](legacy/docs/EXECUTIVE_SUMMARY.md)
- [legacy/docs/INDEX.md](legacy/docs/INDEX.md)
- [legacy/docs/NIXOS-MIGRATION.md](legacy/docs/NIXOS-MIGRATION.md)
- [legacy/docs/PORTFOLIO.md](legacy/docs/PORTFOLIO.md)
- [legacy/docs/architecture-diagram.html](legacy/docs/architecture-diagram.html)
- [legacy/docs/dataflow-diagram.html](legacy/docs/dataflow-diagram.html)
- [legacy/docs/docker-infrastructure.md](legacy/docs/docker-infrastructure.md)
- [legacy/docs/hardware-specs.md](legacy/docs/hardware-specs.md)
- [legacy/docs/homelab-complete-journey.md](legacy/docs/homelab-complete-journey.md)
- [legacy/docs/homelab-dashboard-guide.md](legacy/docs/homelab-dashboard-guide.md)
- [legacy/docs/network-remote-access.md](legacy/docs/network-remote-access.md)
- [legacy/docs/network-security.md](legacy/docs/network-security.md)
- [legacy/docs/nextcloud-optimization-guide.md](legacy/docs/nextcloud-optimization-guide.md)
- [legacy/docs/pangolin-configurations.md](legacy/docs/pangolin-configurations.md)
- [legacy/docs/pangolin-deployment-guide.md](legacy/docs/pangolin-deployment-guide.md)
- [legacy/docs/pangolin-ha-setup.md](legacy/docs/pangolin-ha-setup.md)
- [legacy/docs/pangolin-infrastructure.md](legacy/docs/pangolin-infrastructure.md)
- [legacy/docs/pangolin-traefikdashboard-guide.md](legacy/docs/pangolin-traefikdashboard-guide.md)
- [legacy/docs/pangolin-upgrade-guide.md](legacy/docs/pangolin-upgrade-guide.md)
- [legacy/docs/pangolin-vps-relay-guide.md](legacy/docs/pangolin-vps-relay-guide.md)
- [legacy/docs/pangolin-z-performance-tuning.md](legacy/docs/pangolin-z-performance-tuning.md)
- [legacy/docs/security-diagram.html](legacy/docs/security-diagram.html)
- [legacy/docs/why-dplaneos.md](legacy/docs/why-dplaneos.md)
- [legacy/infrastructure/monitoring](legacy/infrastructure/monitoring)
- [legacy/infrastructure/networking](legacy/infrastructure/networking)
- [legacy/infrastructure/pangolin-terraform](legacy/infrastructure/pangolin-terraform)
- [legacy/infrastructure/security](legacy/infrastructure/security)
- [legacy/infrastructure/storage](legacy/infrastructure/storage)
- [legacy/scripts](legacy/scripts)
- [legacy/services](legacy/services)
