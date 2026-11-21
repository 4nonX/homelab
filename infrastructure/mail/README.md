# Self-hosted mail: Stalwart at home, a small VPS as the public face

Sanitized version of the runbook for the mail setup that went into production in November 2026: one domain, one
mailbox, everything self-hosted except the public IP. Addresses use placeholders: `example.com` (mail domain),
`192.0.2.x` (LAN, last octet as on the real network), `198.51.100.25` / `2001:db8::25` (mail VPS),
`203.0.113.10` (Pangolin VPS). The files in this folder are the ones that run, with those values replaced.

## Why it looks like this

- **Mail data stays at home.** The mailbox lives on the Proxmox host, on the only encrypted ZFS dataset in the pool.
  The VPS never stores mail: it passes connections through and sends outgoing mail.
- **The home line is behind carrier-grade NAT** and has no usable IP for port 25 anyway. A VPS with a clean IP,
  reverse DNS and port 25 open is the public face; a WireGuard tunnel dialled *from home* connects the two.
- **TLS ends at Stalwart, not at the VPS.** HAProxy on the VPS is a pure TCP pass-through with PROXY protocol v2, so
  the VPS holds no certificate and sees only ciphertext, while Stalwart still sees the real client address (SPF,
  rate limits, its own fail2ban-like blocking).
- **GitOps like every other service.** Stalwart 1.x keeps its settings in its data store; the desired state is a
  declarative plan ([stalwart/plan.ndjson](stalwart/plan.ndjson)) applied after every deploy. Secrets come from
  OpenBao, never from git.

## Picture

```
INBOUND   sender ─▶ 198.51.100.25:25 HAProxy (TCP, PROXY v2) ─▶ WireGuard ─▶ 10.200.0.2:25 Stalwart ─▶ mailbox
CLIENTS   outside: mail.example.com:465/587/993/4190/443 ─▶ HAProxy ─▶ 10.200.0.2:<same port>
          LAN:     mail.example.com ─(DNS rewrite)─▶ 192.0.2.21:465/587/993/4190/443 directly
OUTBOUND  Stalwart (DKIM) ─▶ 10.200.0.1:25 Postfix on the VPS ─▶ receiver's MX (DANE / TLS)
                                                             └▶ if unreachable or 4xx: transactional relay (fallback)
WEBMAIL   browser ─▶ webmail.example.com (Pangolin, SSO) ─▶ newt ─▶ 192.0.2.21:3000 Bulwark
          browser JMAP ─▶ https://mail.example.com (outside via VPS:443, LAN directly)
```

| Piece | Where | Files |
|---|---|---|
| Encrypted dataset, unlock at boot, VM creation | Proxmox host `192.0.2.16` | [proxmox/](proxmox/) |
| VM `mail` (ID 105): Docker, Komodo Periphery, WireGuard client | `192.0.2.21`, tunnel `10.200.0.2` | [vm/](vm/) |
| Stalwart 1.1.1 (SMTP, IMAP, JMAP, ManageSieve, WebUI) | VM mail | [stalwart/](stalwart/) |
| Bulwark (webmail, JMAP) | VM mail, `:3000` | [bulwark/](bulwark/) |
| HAProxy, Postfix (outbound only), WireGuard server, unbound, nftables | mail VPS `198.51.100.25` | [vps/](vps/) |
| OpenBao policies (AppRoles `mail-unlock`, `mail-host`) | OpenBao | [platform/openbao/policies/](../../platform/openbao/policies/) |
| Backup of the mail disk | Proxmox host | [platform/proxmox/backup/](../../platform/proxmox/backup/) (`MAIL_ZVOL`), [sanoid.conf](../../platform/proxmox/sanoid.conf) |

The scripts reference each other by relative paths of the private repository; here they are grouped by machine.

## Encryption at rest, only for mail

`mainpool/mail` is `aes-256-gcm` with a raw key (`keylocation=prompt`). The key lives in OpenBao
(`kv/infra/mail-zfs`) and in a password manager; nothing else in the pool is encrypted.

At boot, [`mail-unlock.service`](proxmox/mail-unlock.service) runs after the other guests: it waits for OpenBao, logs
in with an AppRole that is bound to the host's IP and may read only that one secret, pipes the key into
`zfs load-key` (never to disk) and starts the VM. The VM has `onboot: 0`, because without the key its data disk does
not exist; Docker inside refuses to start until `/srv/mail` is mounted
([docker-10-mailmount.conf](vm/docker-10-mailmount.conf)), so mail can never land on the unencrypted system disk.
This protects against stolen or returned disks and pool copies, not against someone holding the running host.

Unlock by hand (OpenBao down): `base64 -d <<<'<key>' | zfs load-key mainpool/mail && qm start 105`.

## Stalwart as code

- [compose.yaml](stalwart/compose.yaml): image pinned to version and digest, `network_mode: host` (the listeners bind
  to the tunnel and LAN addresses), data on `/srv/mail/stalwart/data`.
- [config.json](stalwart/config.json) only names the data store (RocksDB). Everything else is in the plan.
- [plan.ndjson](stalwart/plan.ndjson): one operation per line (`upsert` with `matchOn`, `update` for singletons):
  Cloudflare as DNS provider (token from the environment), Let's Encrypt with DNS-01, the domain with automatic DKIM
  (Ed25519 + RSA, rotated every 90 days) and automatic TLSA publishing, listeners, the relay route to the VPS, HTTP
  access rules, MTA-STS, DNS resolver, accounts without credentials.
- [stalwart-postdeploy](stalwart/stalwart-postdeploy): Komodo post-deploy hook. Applies the plan with
  `stalwart-cli apply` as a service account that may only log in from localhost, restarts, waits until healthy.
- [scli](stalwart/scli): `stalwart-cli` with that account, for `describe`, `get`, `snapshot`, `apply --dry-run`.

Change a setting: `scli describe <Object>` for the fields, `scli snapshot <Object>` for the current value as a plan
line, edit the plan, `scli apply --dry-run --file /dev/stdin < plan.ndjson`, PR, merge, deploy.

Accounts: the user mailbox; `postmaster` (admin, password + TOTP, WebUI); `gitops` (admin, for the deploy hook only,
password in OpenBao, accepted only from `127.0.0.1`/`::1`). No recovery admin in normal operation: Stalwart accepts
it for password logins whenever the variable is set, so it is added to the compose file only in an emergency and
removed again right after.

## The VPS

- [hostfw.nft](vps/hostfw.nft): own nftables table (the provider's agent runs Docker; a global `flush ruleset` would
  break it). In: SSH, the mail ports, 443, 80 (ACME for the backup MX), WireGuard. Postfix accepts only from the tunnel peer.
- [haproxy.cfg](vps/haproxy.cfg): one frontend per port, bound to the public addresses only, `send-proxy-v2` to the
  same port on `10.200.0.2`. Stalwart trusts PROXY headers only from `10.200.0.1`.
- [postfix-main.cf](vps/postfix-main.cf): outbound relay only, DANE with a local validating resolver (unbound),
  5 days of retries. A **fallback relay** is appended to every destination: normal mail goes out directly from the
  VPS IP; only when a receiver is unreachable or answers 4xx does Postfix hand the message to a transactional mail
  service (EU), over verified TLS. Credentials only in `/etc/postfix/sasl_passwd` on the VPS.
- [wg0.conf.template](vps/wg0.conf.template): the VPS only listens; home dials in and keeps the tunnel alive.

## Backup MX

Inbound mail must not bounce just because home is down (power cut, ISP outage, a reboot that waits for a key).
HAProxy's SMTP backend has a second server that is only used while Stalwart's health check fails (3 × 30 s):

```
backend smtp
    server stalwart 10.200.0.2:25 send-proxy-v2 check check-send-proxy inter 30s
    server backup-mx 127.0.0.1:2525 send-proxy-v2 backup
```

That is a dedicated Postfix listener on the VPS ([backup-mx/](vps/backup-mx/), installed by
[install.sh](vps/backup-mx/install.sh)):

- **Accepts only real addresses** ([recipients](vps/backup-mx/recipients), `+tag` allowed), checks two RBLs and the
  sender domain, offers STARTTLS with its own Let's Encrypt certificate. The certificate comes from the same
  intermediate as Stalwart's, so the published TLSA `2 1 1` records still match and DANE senders accept it.
- **Queues the original for home** (up to 5 days): transport `relayhome:[127.0.0.2]:25` → a small HAProxy
  `listen` → PROXY v2 → Stalwart's tunnel listener on port 25. When home is back the queue drains by itself.
- **Sends a copy to a second mailbox** at an ordinary provider: a new message `[via backup] <subject>` with the
  original attached unchanged ([backup-mx-copy](vps/backup-mx/backup-mx-copy)). The wrapper is the domain's own mail
  (passes SPF/DMARC without SRS), the original keeps its DKIM signature. Mail stays readable during a long outage,
  and a `[via backup]` mail in that mailbox doubles as a downtime alarm.

The trade-off, accepted on purpose: during an outage the VPS handles mail in plain text, and the copy sits at a
third-party provider. Failover test without stopping anything, through HAProxy's admin socket:

```sh
hs(){ python3 -c "import socket,sys;s=socket.socket(socket.AF_UNIX);s.connect('/run/haproxy/admin.sock');s.sendall((sys.argv[1]+'\n').encode());print(s.recv(65536).decode())" "$1"; }
hs "set server smtp/stalwart state maint"    # now send a mail from outside
journalctl -u haproxy -f | grep ' smtp '     # smtp/backup-mx
hs "set server smtp/stalwart state ready"    # always switch back
```

## Webmail

[Bulwark](https://github.com/bulwarkmail/webmail) talks JMAP to Stalwart **from the browser**, so Stalwart's HTTPS
has to be reachable wherever the browser is: a second HTTPS listener on the tunnel address, passed through on 443
like the mail ports. On that public listener the admin WebUI path answers 404:

```json
{"@type":"update","object":"Http","value":{"usePermissiveCors":true,
 "allowedEndpoints":{"match":{"0":{"if":"listener == 'https-vps' && split(path, '/')[1] == 'admin'","then":"404"}},"else":"200"}}}
```

Administration stays LAN-only; `/account` (2FA, app passwords) stays public behind the account login. Bulwark itself
has no secrets (its session secret is generated into its data folder on the encrypted disk) and sits behind Pangolin
with SSO; the Bulwark admin dashboard is reached by signing in as a Stalwart admin.

## DNS

| Name | Type | Value |
|---|---|---|
| `mail` | A / AAAA | `198.51.100.25` / `2001:db8::25` (reverse DNS of both = `mail.example.com`) |
| `@` | MX | `10 mail.example.com`, **nothing else** |
| `@` | TXT | `v=spf1 ip4:198.51.100.25 ip6:2001:db8::25 include:<relay service> ~all` |
| `_dmarc` | TXT | `v=DMARC1; p=quarantine` |
| DKIM selectors, `_25._tcp.mail` etc. (TLSA) | TXT / TLSA | published and rotated by Stalwart; DNSSEC on |
| `_submissions._tcp`, `_submission._tcp`, `_imaps._tcp`, `_jmap._tcp` | SRV | `0 1 465/587/993/443 mail.example.com` |
| `autoconfig`, `mta-sts` | CNAME | `mail.example.com` (Stalwart serves both; names are in its certificate) |
| `_mta-sts` | TXT | `v=STSv1; id=<timestamp>` (policy `testing` first, `enforce` after clean reports) |
| `_smtp._tls` | TXT | `v=TLSRPTv1; rua=mailto:user@example.com` |
| `webmail` | A | the Pangolin VPS |

The zone has a wildcard pointing at the Pangolin VPS, so every mail name needs its own record. In the LAN a DNS
rewrite sends `mail.example.com` straight to `192.0.2.21`.

## Backup and restore

- **Snapshots:** sanoid on `mainpool/mail` (48 hourly, 30 daily, 6 monthly), only while the key is loaded.
- **Off-site:** the nightly `homelab-backup` snapshots the mail zvol at the same moment as every other dataset,
  clones it read-only *inside the encrypted dataset*, mounts it `ro,noload` and lets restic (encrypted) back up
  `stalwart/`, `bulwark/` and `export/`. It refuses to run when the dataset is locked.
- **Portable copy:** the backup holds Stalwart's database, which only Stalwart can read. So every night at 02:30
  `mbsync` also pulls the whole mailbox over IMAP into a plain Maildir on the encrypted disk
  ([vm/mail-export/](vm/mail-export/)): one file per message, attachments included, readable by any mail client
  or importable into any server. Pull-only (never changes the server, never deletes locally), with an app password
  limited to IMAP read rights. That folder goes off-site with everything else.
- **Restore of the whole store:** restore the folder with restic (or mount a snapshot clone read-only), stop the VM,
  mount its data zvol on the host, move the broken folder aside, copy, `chown 2000:2000` (Stalwart's uid), unmount,
  start the VM, deploy (the plan is applied again). Single commands, a safety snapshot first.

## Health check

```sh
# host
zfs get -H -o value keystatus mainpool/mail         # available
qm status 105                                       # running
# VM mail
docker ps --format '{{.Names}} {{.Status}}'         # stalwart, bulwark: healthy
wg show wg0 latest-handshakes                       # recent
# VPS
systemctl is-active haproxy postfix wg-quick@wg0 unbound
postqueue -p | tail -1                              # queue empty
# outside
dig +short MX example.com                           # only mail.example.com
echo QUIT | openssl s_client -starttls smtp -connect mail.example.com:25 -servername mail.example.com 2>/dev/null | grep 'Verify return'
```

## Lessons from going live

- **Ports through a tunnel.** Stalwart's default rules require AUTH on every SMTP port except 25. Remapping the
  tunnel listeners to other port numbers (10025, 10465, ...) made inbound mail on "25" demand AUTH. Keep the real
  port numbers end to end.
- **Plan format.** Sets are objects (`{"x": true}`), lists are `{"0": ...}`. Write the plan against the server's own
  schema (`stalwart-cli describe`), always `--dry-run` first.
- **Negative DNS caching.** Stalwart first resolved through the home router, which cached "no such record" answers
  while ACME challenges were still propagating: every new certificate name waited about 20 minutes. Stalwart now
  resolves through a public resolver over TLS.
- **A second MX sneaks in.** When the old provider's domain was re-added there (to keep old mail readable), its
  setup also put its MX records back. With equal priority, half of the inbound mail went to the old provider and
  bounced. Rule: the MX record set is exactly one entry; never add MX records a service suggests (the relay service
  suggests one too).
- **New IP, cautious receivers.** The first mail to one provider was greylisted, and its firewall then refused the
  new VPS IP for about half an hour. No blocklist entry was involved. The fallback relay covers such cases without
  routing all mail through a third party.
- **Backup MX hand-off.** Postfix handing queued mail home first got "503 You must authenticate": the PROXY header
  carried the listener's own port, and Stalwart demands AUTH on every port but 25. The hand-off now goes through a
  local HAProxy listener on `127.0.0.2:25`. Next, Postfix refused with "loops back to myself" (it saw its own name
  in Stalwart's greeting): the hand-off transport has its own `myhostname`. And never let the hand-off use the
  fallback relay, which would deliver straight back to the domain's own MX.
- **Secrets pasted blind.** A secret pasted into `read -s` ended up twice in the credentials file. Check the length
  of what you stored (without printing it) before blaming the service.
