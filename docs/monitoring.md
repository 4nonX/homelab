# Monitoring

State: December 2026. Metrics, logs and alerts for the whole lab: the Proxmox host, the Docker VM with every container, the mail VM and
both VPS. This page describes the design; the stack's files are not mirrored here yet.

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

## Lessons

- **Grafana's SQLite on slow disks** logged "database is locked" about 26 times an hour, even with WAL. `_synchronous=NORMAL` in the
  connection settings brought it to zero.
- **One mail per container.** Grouped alerts repeat every old entry whenever one container changes.
- **Leave the collector's read positions out of file backups.** Alloy rewrites `positions.yml` all the time. The backup reads a frozen
  snapshot, but caught the file half written in it and counted the whole run as failed.
- **Watch the watcher from outside.** Alerts for "no data" run in Grafana, so they are silent when Grafana is. That is what Gatus is for.
