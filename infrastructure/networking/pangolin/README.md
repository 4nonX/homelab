# Pangolin edge (VPS)

Everything that is reachable from the internet goes through one small cloud VPS running
[Pangolin](https://github.com/fosrl/pangolin). The home line sits behind the ISP's carrier-grade NAT and has no open
port at all; the homelab dials out to the VPS and the VPS hands requests back through that tunnel.

Config files that run on the VPS, sanitized: [vps/](vps/). Related pages: [Traefik](../traefik/README.md) (both proxy
layers), [CrowdSec](../../security/crowdsec/README.md) (blocking on the VPS).

## Components

| Container | Image | Role |
|---|---|---|
| `pangolin` | `fosrl/pangolin` (EE, SQLite) | control plane: resources, sites, users, SSO, generates Traefik's routes |
| `gerbil` | `fosrl/gerbil` | WireGuard endpoint for sites (51820/udp) and clients (21820/udp); owns the public ports |
| `traefik` | `traefik:v3` | TLS (Let's Encrypt), HTTP/3, middlewares; runs in Gerbil's network namespace |
| `crowdsec` | `crowdsecurity/crowdsec` | reads Traefik's access log, decides bans; Traefik enforces them |

Published on the VPS: **80/tcp, 443/tcp+udp, 51820/udp, 21820/udp**, the four ports Pangolin documents as required,
plus **7881/tcp and 7882/udp** for the call media of the matrix stack ([raw resources](#raw-tcpudp-resources-call-media-of-the-matrix-stack))
and the ports of coturn ([TURN](#turn-coturn-classic-11-calls-of-the-matrix-stack)).
Pangolin's own ports (3000-3002) stay on the Docker network, as in the official installer; Traefik and Gerbil reach
Pangolin by container name. Compose file: [vps/docker-compose.yml](vps/docker-compose.yml).

## Traffic flow

```
client ──HTTPS──> VPS :443  Traefik
                            ├─ crowdsec middleware     banned IP? -> 403 (fail-open if CrowdSec is down)
                            ├─ security headers        HSTS (2 years, preload), nosniff, referrer policy
                            └─ badger (Pangolin auth)  resource policy: public / Pangolin SSO / country rules
                     │
                     │  WireGuard (Gerbil <-> newt), opened from home, outbound
                     ▼
Docker VM: newt ──HTTPS──> traefik-internal :443 (hostname as TLS server name)
                            └─ authentik forward-auth where gen.py says so -> app
```

**One target for every resource.** Each Pangolin resource points at the internal Traefik with the public hostname as
TLS server name. The internal Traefik serves the LAN with the same routes, so an app behaves the same from the sofa
and from a hotel; which apps get authentik in front is decided once, in
[gen.py](../../../stacks/traefik-internal/gen.py). Pangolin's own SSO (with 2FA) sits additionally in front of the
few admin resources (hypervisor UI, deployment UI, design tool). Apps with native mobile or sync clients
(Nextcloud, Immich, Emby, Audiobookshelf, ...) stay without Pangolin SSO on purpose: those clients cannot complete a
browser login, and the apps have their own (OIDC) login.

**newt** runs as the stack [newt](../../../stacks/newt/) on the Docker VM. A second newt in LXC `access` is a site of its
own and carries only a fallback resource for the Proxmox UI ([platform/access/](../../../platform/access/README.md)). Because the home line is behind CGNAT, its
public address is shared and changes without notice; nothing depends on it except the CrowdSec allowlist, which reads
newt's current endpoint from Pangolin's database ([CrowdSec](../../security/crowdsec/README.md#the-home-line)).

## Raw TCP/UDP resources (call media of the matrix stack)

LiveKit media ([matrix](../../../stacks/matrix/)) cannot go through an HTTP route, so two raw resources forward it
from the VPS through newt to the Docker VM. Only these two ports; every other public route stays HTTP through the
internal Traefik. They are not filtered by the CrowdSec bouncer (it is an HTTP middleware); LiveKit only accepts media
for sessions that a signed-in user opened through `sfu.example.com`.

| Protocol | Public port on the VPS | Target (site of the Docker VM) |
|---|---|---|
| TCP | 7881 | `192.0.2.15:7881` |
| UDP | 7882 | `192.0.2.15:7882` |

The public port must equal the target port: LiveKit advertises its own port numbers to the clients, together with the
VPS address (`LIVEKIT_NODE_IP` in `stacks/matrix/compose.yaml`; update it if the VPS address changes).

On the VPS (`/opt/pangolin`), keep a copy of every file before editing it:

1. `config/config.yml`, under `flags:`: `allow_raw_resources: true` (without it the dashboard offers no TCP/UDP resources).
2. `config/traefik/traefik_config.yml`, under `entryPoints:`:

       tcp-7881:
         address: ":7881/tcp"
       udp-7882:
         address: ":7882/udp"

3. `docker-compose.yml`, service `gerbil` (Traefik shares its network), under `ports:`:

       - 7881:7881/tcp
       - 7882:7882/udp

   Then update the snapshot [vps/docker-compose.yml](vps/docker-compose.yml) the same way.
4. `docker compose up -d` (recreates gerbil and traefik: every public route is down for a few seconds).
5. Allow 7881/tcp and 7882/udp in the provider's cloud firewall of the VPS, if one is active.
6. In Pangolin create the two resources from the table (resource type TCP / UDP, site of the Docker VM).

Check from outside (mobile data): `nc -vz pangolin.example.com 7881` connects once the matrix stack runs; UDP shows up
as a working call (`docker logs matrix-livekit` on the Docker VM lists the ICE candidate pair).

## TURN (coturn, classic 1:1 calls of the matrix stack)

Classic 1:1 calls (the phone button in a direct chat of clients without Element Call) are peer to peer and need a TURN relay when
either side sits behind NAT. Synapse hands out the address and time-limited credentials. coturn runs on the VPS directly, **not**
behind a raw resource: newt rewrites the source address of every packet, and TURN checks peer permissions by source address, so
relayed media would be dropped. Group calls use LiveKit (above) and do not need it.

Files: [vps/coturn/](vps/coturn/), the secret is a placeholder. It is a compose project of its own, so it never recreates gerbil or traefik.

| Port on the VPS | Protocol | Use |
|---|---|---|
| 3478 | UDP and TCP | TURN (clients connect here) |
| 49160-49199 | UDP | relay ports (about 20 calls at once) |

1. Store `SYNAPSE_TURN_SHARED_SECRET` (`openssl rand -hex 32`) in OpenBao `kv/stacks/matrix` before deploying the matrix stack.
2. Copy both files to `/opt/coturn` on the VPS, put the same secret into `turnserver.conf`, set its mode to 600, `docker compose up -d`.
3. Open the ports in the provider's cloud firewall, if one is active.

`turnserver.conf` refuses to relay into private, loopback and other special networks: a TURN server must not become a way into the VPS's
own networks.

## Security headers

The headers middleware applies to every public site, so it must not set `contentSecurityPolicy`: Traefik would replace an app's own policy
with it, and Nextcloud, Vaultwarden and others would lose their protection against injected scripts. It sets `X-Frame-Options` instead.
A site that others may embed gets its rule in `FRAMED_BY` in [gen.py](../../../stacks/traefik-internal/gen.py); browsers ignore
`X-Frame-Options` when a `frame-ancestors` rule is present.

## VPS hardening

| Area | Setting | File |
|---|---|---|
| SSH | Fail2Ban `sshd` jail on the journal: 10 failures in 10 min, ban 10 min doubling per repeat up to 1 week (`bantime.increment`); the Tailscale range is never banned | [vps/fail2ban-10-local.conf](vps/fail2ban-10-local.conf) |
| SSH | `MaxAuthTries 3`, `LoginGraceTime 20`, in a drop-in that sorts before cloud-init's | [vps/sshd-10-hardening.conf](vps/sshd-10-hardening.conf) |
| Ways in | Tailscale on the VPS and the provider's web console, independent of public SSH | |
| Memory | 2 GB swap file, `vm.swappiness=10` (Pangolin alone takes ~0.7 GB of 2 GB RAM) | |
| Logs | Traefik access log rotated daily, 7 kept (Pangolin's documented logrotate config) | [vps/logrotate-pangolin-traefik](vps/logrotate-pangolin-traefik) |
| Exposure | only the ports listed above published | |

## Monitoring

The collector on the VPS ([monitoring/](monitoring/)) sends its values home through Tailscale, not through Pangolin's own tunnel, so they keep
coming when the tunnel is what broke. Overview: [docs/monitoring.md](../../../docs/monitoring.md).

## Backup

Hourly restic run on the VPS ([vps/backup/](vps/backup/)), to its own SFTP sub-account on the same off-site
storage box as the homelab backup, but with its own key, folder and repository password: a compromised VPS cannot
reach the homelab's backup.

- **Consistent database.** `sqlite3 .backup` copies the live database through SQLite's online backup API while
  Pangolin keeps running, `PRAGMA quick_check` verifies the copy, and only the copy is backed up.
- **What:** the Pangolin folder (compose file, `config.yml`, Traefik config, certificates, CrowdSec config, GeoIP
  data) plus the database copy. **Not:** the live database files, the access log.
- **Retention** 24 hourly, 7 daily, 4 weekly, 6 monthly; weekly `restic check` that reads all stored data (the
  repository is about 70 MB). A failed run or check mails the journal excerpt through a local postfix relay
  ([vps/backup/mail-relay-setup.sh](vps/backup/mail-relay-setup.sh)); successful runs stay silent.
- **Verified** after the first run: full read-back without errors, and the database copy on the box hashes
  identical to the one on the VPS.

This replaced Litestream replicating the database to object storage. Two reasons: Litestream 0.5 dropped client-side
encryption, so the database (users, password hashes, sessions) sat unencrypted in the bucket; and it had been failing
every five minutes for about seven weeks without anybody noticing, because nothing alerted on it. The new job alerts on
the first failure.

## Lessons from running it

- **Swap on small VPSes.** Without swap, a package install plus a container recreate pushed the 2 GB VPS into
  page-cache thrashing: 90 % I/O wait, Docker unresponsive, only a reboot helped. A 2 GB swap file ends that class of
  problem and leaves room for CrowdSec.
- **Read the installer defaults.** Pangolin's CrowdSec template blocks *every* request when CrowdSec is unreachable
  (`live` mode, `updateMaxFailure: 0`, AppSec `...UnreachableBlock: true`), trusts forwarded headers from
  `0.0.0.0/0` and publishes the metrics port. The edge here fails open instead; details on the
  [CrowdSec page](../../security/crowdsec/README.md).
- **Monitor the backup, not just schedule it.** See Litestream above.

Earlier designs for this edge (two-VPS failover, a Raspberry Pi relay, Terraform with a MinIO state backend, upgrade
notes for Pangolin 1.14) are kept in [legacy/](../../../legacy/README.md#pangolin-and-remote-access-designs).
