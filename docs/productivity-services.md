# Productivity services

The non-media stacks on the Docker VM: files, documents, notes, passwords, chat and planning. Every one is reached
the same way (internal Traefik, publicly through Pangolin, see [architecture.md](architecture.md)), keeps its state
under `/srv/appdata/<stack>` on the Docker VM's data disk (snapshots and off-site backup:
[data-protection.md](data-protection.md)) and gets its secrets from OpenBao `kv/stacks/<stack>`
([gitops-pipeline.md](gitops-pipeline.md)). Image versions below are the pinned ones at the time of writing; the
compose files are authoritative.

"Sign-in" is the class of the app's route in the internal Traefik's route table ([gen.py](../stacks/traefik-internal/gen.py);
the public copy shows the format with example routes): **own** = the app does its own login (OIDC through authentik where the app supports it, otherwise local accounts or its sync clients),
**forward-auth** = authentik sits in front of the app.

## Files, photos, documents

| Stack | What it is | Containers | Sign-in |
|---|---|---|---|
| [nextcloud](../stacks/nextcloud/) | Files, calendar, contacts, Talk | Nextcloud 35 (app, cron, notify_push), PostgreSQL 14, Redis, Talk high-performance backend (signaling + NATS), office document server, whiteboard | own |
| [immich](../stacks/immich/) | Photo library with mobile upload, face and object search | server, machine learning, Valkey, PostgreSQL 14 with VectorChord | own |
| [paperless-ngx](../stacks/paperless-ngx/) | Scanned documents with OCR and full-text search | Paperless-ngx, PostgreSQL 16, Redis, Gotenberg, Tika | own |
| [bentopdf](../stacks/bentopdf/) | PDF tools in the browser (nothing leaves the client) | BentoPDF | forward-auth |

## Notes and knowledge

| Stack | What it is | Containers | Sign-in |
|---|---|---|---|
| [trilium](../stacks/trilium/) | Hierarchical personal knowledge base | TriliumNext | own |
| [memos](../stacks/memos/) | Quick notes, timeline | Memos (SQLite) | own |
| [bookstack](../stacks/bookstack/) | Wiki (books, chapters, pages) | BookStack, MariaDB | own |
| [affine](../stacks/affine/) | Docs, whiteboards and databases in one workspace | AFFiNE server, one-shot migration job, PostgreSQL 16 with pgvector, Redis | own (authentik OIDC) |
| [linkding](../stacks/linkding/) | Bookmarks with tags, browser extension | linkding (SQLite) | own (authentik OIDC, local superuser as fallback) |

AFFiNE reads its OIDC settings from a config file; a one-shot job renders it from
[render/config.json](../stacks/affine/render/config.json) plus the client secret before the server starts, so the
secret stays out of git. The authentik provider needs the grant types `authorization_code` and `refresh_token`.

## Passwords

| Stack | What it is | Containers | Sign-in |
|---|---|---|---|
| [psono](../stacks/psono/) | Team password manager | psono-combo (server, web client, admin portal), cleanup sidecar, PostgreSQL 16 | own |
| [vaultwarden](../stacks/vaultwarden/) | Bitwarden-compatible server for the Bitwarden apps and browser extensions | Vaultwarden (SQLite) | own |

Vaultwarden runs with signups closed and without the admin panel; a new account is made by allowing its mail domain
for the time of the signup. Mail (verification, new-device notices) goes out through the self-hosted mail server
([infrastructure/mail/](../infrastructure/mail/README.md)) with an app password that may only send.

## Chat and calls

[matrix](../stacks/matrix/) replaces Discord: text channels, live voice and video channels with screen sharing,
desktop, mobile and web clients.

```mermaid
flowchart LR
  subgraph clients["Clients"]
    EX["Element X (phone)"]
    EW["Element Web / Desktop"]
    WC["WizardChat (web, desktop, phone)"]
    ADM["Browser: Element Admin"]
  end

  subgraph vps["Pangolin VPS (public entry, no open ports at home)"]
    PG["Pangolin + Traefik<br/>HTTPS resources"]
    RAW["raw resources<br/>7881/tcp, 7882/udp"]
  end

  subgraph home["VM docker (behind CGNAT, reached through newt)"]
    TR["internal Traefik :443"]
    AK["authentik<br/>forward auth + OIDC"]
    subgraph stack["stack matrix"]
      SYN["Synapse<br/>matrix.example.com"]
      MAS["MAS<br/>account.example.com"]
      WEB["WizardChat web<br/>chat.example.com"]
      ELW["Element Web<br/>element.example.com"]
      EAD["Element Admin<br/>matrix-admin.example.com"]
      JWT["lk-jwt-service<br/>rtc.example.com"]
      LK["LiveKit SFU<br/>sfu.example.com"]
      PGDB[("PostgreSQL<br/>DBs synapse, mas")]
      RND["matrix-render (one-shot)<br/>configs + MAS secrets"]
    end
  end

  BAO["OpenBao kv/stacks/matrix"]
  STW["Stalwart (mail VM)<br/>mail.example.com:587"]
  PUSH["push gateways<br/>(app vendors)"]

  clients -->|HTTPS| PG
  clients -->|call media| RAW
  PG -->|newt tunnel| TR
  RAW -->|newt tunnel| LK
  TR -->|"client API, federation"| SYN
  TR -->|"sign-in pages, OAuth 2.0, admin API<br/>+ login, logout, refresh of older clients"| MAS
  TR --> WEB
  TR --> ELW
  TR -->|"after authentik check"| EAD
  TR --> JWT
  TR --> LK
  TR -.->|forward auth| AK
  SYN <-->|"token introspection, provisioning<br/>(shared secret)"| MAS
  MAS -->|"upstream sign-in (OIDC)"| AK
  MAS -->|"codes, password reset (SMTP)"| STW
  SYN --> PGDB
  MAS --> PGDB
  JWT -->|"LiveKit tokens"| LK
  SYN -->|"push notifications"| PUSH
  BAO -.->|".env via komodo-predeploy"| RND
  RND -.->|"homeserver.yaml, mas.yaml,<br/>livekit.yaml, config.json"| stack
```

| Container | Role |
|---|---|
| `postgres` | PostgreSQL 16: database `synapse` and database `mas` |
| `db-dump` | nightly dumps of both databases, kept 7 days: the clean way to restore them |
| `mas-db-init` | one-shot job: creates the database `mas` if it is missing |
| `matrix-render` | one-shot job: renders `homeserver.yaml`, `livekit.yaml`, `mas.yaml` and the web clients' `config.json` from [render/](../stacks/matrix/render/) and the secrets in `.env`, generates Synapse's signing key and MAS's own secrets once ([mas_secrets.py](../stacks/matrix/render/mas_secrets.py)) |
| `synapse` | homeserver (`matrix.example.com`): client API, federation over 443 (`.well-known`); accounts and sign-in delegated to MAS |
| `mas` | Matrix Authentication Service (`account.example.com`): sign-in page, local passwords, authentik as upstream provider, sessions, invite tokens, and the compatibility layer for clients without OAuth 2.0 |
| `web` | WizardChat web client (`chat.example.com`), a Discord-like Matrix client; its desktop and mobile apps use the same homeserver |
| `element` | Element Web (`element.example.com`), the reference client; Element X on phones signs in through MAS as well |
| `admin` | Element Admin (`matrix-admin.example.com`, behind the forward-auth proxy): web admin panel for invite tokens, users and rooms; signs in at MAS with the `urn:mas:admin` and `urn:synapse:admin:*` scopes |
| `livekit` | SFU for calls (MatrixRTC); signalling through the internal Traefik (`sfu.example.com`), media on 7881/tcp and 7882/udp |
| `lk-jwt` | lk-jwt-service (`rtc.example.com`): turns a Matrix OpenID token into a LiveKit token, only for users of this homeserver |

- **End-to-end encryption everywhere:** `encryption_enabled_by_default_for_room_type: all`, so every new room and
  direct message is encrypted. Keep the recovery key of each account; it is the only way to read old messages on a
  new device when no other session is left to verify it.
- **Classic 1:1 calls** use a TURN relay on the VPS
  ([coturn](../infrastructure/networking/pangolin/README.md#turn-coturn-classic-11-calls-of-the-matrix-stack)).
- **Call media without open ports at home:** LiveKit runs in single-port mode and advertises the Pangolin VPS as its
  address; two Pangolin raw resources forward 7881/tcp and 7882/udp through the tunnel
  ([Pangolin edge](../infrastructure/networking/pangolin/README.md#raw-tcpudp-resources-call-media-of-the-matrix-stack)).
- **One sign-in service for every client:** Synapse delegates accounts to MAS (`matrix_authentication_service`).
  OAuth 2.0 clients (Element X, Element Web) open MAS's page, which offers the local password and authentik; older
  clients (WizardChat) keep their password and SSO login through MAS's compatibility layer, because the internal
  Traefik sends `/_matrix/client/*/login`, `logout` and `refresh` to MAS
  ([gen.py](../stacks/traefik-internal/gen.py), `PATHS`). Existing accounts were imported with `mas-cli syn2mas`
  (passwords, authentik links, devices).
- **Invites without authentik accounts:** self-registration on MAS needs a registration token, created, listed and
  revoked in Element Admin or with [invite.sh](../stacks/matrix/invite.sh) (number of uses, expiry). The invited
  person chooses "Create account" in Element X or Element Web, which opens MAS. Invited accounts are Matrix only
  (password, zxcvbn score at least 3 of 4, an email address confirmed with a code) and get no access to any other
  app. An
  authentik sign-in never takes over an account it did not create (`on_conflict: fail`).
- **Invites by email from the authentik GUI:** Directory > Invitations > flow `matrix-invite` > "Send via Email".
  The blueprint [matrix-invites.yaml](../stacks/authentik/blueprints/matrix-invites.yaml) creates the invitation-only
  enrollment flow: the person picks username and password, becomes an External authentik user in `matrix-users`,
  and gets the Matrix account at the first "Sign in with authentik". Because authentik opens every application
  without a policy binding to every user, [access.yaml](../stacks/authentik/blueprints/access.yaml) binds all other
  applications to the admin group; Matrix is bound to the admins and `matrix-users`.
- **Mail from MAS** through the mail server's submission port (STARTTLS, send-only app password in `.env`):
  confirmation codes at registration and password reset, so people recover their account without an admin.
- **Calls are found two ways:** `matrix_rtc.transports` (Synapse's `/_matrix/client/v1/rtc/transports`, which
  current Element X and Element Call ask first; empty means `MISSING_MATRIX_RTC_TRANSPORT`) and the older
  `.well-known` `rtc_foci` for other clients. **Sign in with a QR code** needs Synapse's rendezvous endpoints
  (`msc4108_enabled`, `msc4388_mode`), which only work with MAS.
- **Phone notifications** go through each app's push gateway (WizardChat: its own gateway to Google or Apple; the
  F-Droid build uses UnifiedPush with a distributor app such as ntfy). `push.include_content: false`, so only room
  ID, event ID and unread count leave the server; the app fetches and decrypts the message itself. Sideloaded iOS
  builds get no push (re-signed bundle ID).
- **Rendered config reaches the running services:** Synapse and LiveKit read their files only at start;
  [komodo-render-watch](../platform/docker-vm/komodo-render-watch) restarts them after a deploy that changed them.
- **Keep `signing.key` and MAS's secrets:** `signing.key` is the server's federation identity
  (`/srv/appdata/matrix/synapse`); `/srv/appdata/matrix/mas/encryption` encrypts fields in MAS's database. Both are
  created once and never overwritten; everything else in those folders is rendered on every deploy.
- Log redaction ([komodo-redact.py](../platform/docker-vm/komodo-redact.py)) masks the values of `*KEY*` variables, so
  `LIVEKIT_KEY` must not be a word that appears elsewhere in the logs (a key called `matrix` would mask every mention
  of the stack).

## Planning and money

| Stack | What it is | Containers | Sign-in |
|---|---|---|---|
| [sure](../stacks/sure/) | Personal finance (accounts, budgets) | Sure web and worker, PostgreSQL 16, Redis | own (authentik OIDC) |
| [wallos](../stacks/wallos/) | Subscription tracker | Wallos (SQLite) | forward-auth |
| [calendar-ce](../stacks/calendar-ce/) | Calendar (own project, image built locally from its repository) | calendar | own |

## Own projects

| Stack | What it is | Containers | Sign-in |
|---|---|---|---|
| [interlinea](../stacks/interlinea/) | Team server of Interlinea, an open-source CAT tool: shared termbases, translation memories, projects, web app | Interlinea server, PostgreSQL 16 | own (authentik OIDC, one local administrator as fallback) |

## Mobile and desktop clients

| Service | Client |
|---|---|
| Nextcloud | Nextcloud Files, Talk; CalDAV/CardDAV for calendars and contacts |
| Immich | Immich app (background upload) |
| Paperless-ngx | web app; third-party apps through the API |
| Vaultwarden | Bitwarden apps and browser extensions |
| Psono | Psono apps and browser extensions |
| Matrix | WizardChat desktop and mobile apps (any Matrix client works; calls need MatrixRTC support) |
| linkding | browser extension |
