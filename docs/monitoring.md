# Monitoring

State: December 2026. Metrics, logs and alerts for the whole lab: the Proxmox host, the Docker VM with every container, the mail VM and
both VPS. Files: [stacks/monitoring/](../stacks/monitoring/), [stacks/monitoring-mail/](../stacks/monitoring-mail/) and the collectors below.

```
Docker VM      Alloy ─────────────────────────────┐
Proxmox host   Alloy + a script (SMART, ZFS, ...) ─┤     VictoriaMetrics (metrics, 1 year)
Mail VM        Alloy ─────────────────────────────┼───> VictoriaLogs    (logs, 30 days)  ───> Grafana ───> alerts by mail
Mail VPS       Alloy ── WireGuard ── mail VM ─────┤
Pangolin VPS   Alloy ── Tailscale ── Docker VM ───┘

Mail VPS       Gatus: looks at the public sites from outside
```

| Part | Task |
|---|---|
| Grafana | dashboards (overview, containers, disks, logs, mail, edge), log search, alerts |
| VictoriaMetrics, VictoriaLogs | the databases |
| Grafana Alloy | the collector on every machine: host and container metrics, container logs, journal, and an HTTP check of every app |
| A small script on the Proxmox host | SMART and SSD wear, ZFS pools, thin pool, disks of all guests, whether OpenBao is sealed |
| Gatus | the only part that still reports when the house, the tunnel or Grafana is down |

## Decisions

- **VictoriaMetrics and VictoriaLogs instead of Prometheus and Loki.** Less memory and fewer writes, which matters on hard disks.
  VictoriaMetrics answers like Prometheus, so ready-made dashboards work. The price: Loki dashboards do not.
- **Few writes.** One value a minute, up to a minute kept in memory, and only the container metrics that are used. The databases sit on the
  hard disk pool, because the SSD is worn.
- **The VPS hold no password for home.** They hand their data to a collector at home through an existing tunnel, and that one signs in to the
  databases. A stolen VPS can send wrong numbers, but not read anything.
- **Docker API only through a read-only socket proxy,** as everywhere else in this lab.
- **Alert mails do not go through the own mail server,** or they would be missing exactly when it is down.
- **Dashboards and alert rules come from git** and are read-only in Grafana.

- **Every app is asked directly at its port,** past Traefik and authentik, so an alert names the app that fails and not the way to it.

## Files outside the stacks

Komodo only reaches the two Docker VMs. The other machines get their part by hand; each folder has an `install.sh` that checks the
machine first, can be run again and is also the way to roll out a change.

| Folder | Machine | What |
|---|---|---|
| [platform/proxmox/monitoring/](../platform/proxmox/monitoring/) | Proxmox host | Alloy and `homelab-metrics`: SMART, ZFS, thin pool, guest disks, OpenBao |
| [infrastructure/mail/vps/monitoring/](../infrastructure/mail/vps/monitoring/) | mail VPS | Alloy and `mail-vps-metrics`: Postfix queue, tunnel, HAProxy |
| [infrastructure/networking/pangolin/monitoring/](../infrastructure/networking/pangolin/monitoring/) | Pangolin VPS | Alloy and `pangolin-vps-metrics`: containers, tunnel |
| [infrastructure/mail/vps/gatus/](../infrastructure/mail/vps/gatus/) | mail VPS | Gatus |

## Setting it up

1. Secrets: `kv/stacks/monitoring` needs the values of its [.env.example](../stacks/monitoring/.env.example), generated once;
   `kv/stacks/monitoring-mail` gets a copy of `METRICS_PASSWORD`.
2. Deploy `monitoring`, then `monitoring-mail` and `tailscale`. The sign-in comes from an authentik blueprint
   ([grafana.yaml](../stacks/authentik/blueprints/grafana.yaml)): a public client with PKCE, so there is no client secret.
3. Run `install.sh` on the Proxmox host (it asks for `METRICS_PASSWORD`), then on both VPS.
4. Send a test mail from Grafana's contact point.

A new app needs an entry in [probes.alloy](../stacks/monitoring/alloy/probes.alloy). Its container values and logs arrive without one.

## Lessons

- **Grafana's SQLite on slow disks** logged "database is locked" about 26 times an hour, even with WAL. `_synchronous=NORMAL` in the
  connection settings brought it to zero.
- **One mail per container.** Grouped alerts repeat every old entry whenever one container changes.
- **Leave the collector's read positions out of file backups.** Alloy rewrites `positions.yml` all the time. The backup reads a frozen
  snapshot, but caught the file half written in it and counted the whole run as failed.
- **Watch the watcher from outside.** Alerts for "no data" run in Grafana, so they are silent when Grafana is. That is what Gatus is for.
