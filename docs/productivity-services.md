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

| Container | Role |
|---|---|
| `postgres` | PostgreSQL 16 for Synapse |
| `matrix-render` | one-shot job: renders `homeserver.yaml`, `livekit.yaml` and the web client's `config.json` from [render/](../stacks/matrix/render/) and the secrets in `.env`, generates the signing key once |
| `synapse` | homeserver (`matrix.example.com`): client API, federation over 443 (`.well-known`), sign-in through authentik with one local fallback administrator, self-registration only with an invite token |
| `web` | WizardChat web client (`chat.example.com`), a Discord-like Matrix client; its desktop and mobile apps use the same homeserver |
| `livekit` | SFU for calls (MatrixRTC); signalling through the internal Traefik (`sfu.example.com`), media on 7881/tcp and 7882/udp |
| `lk-jwt` | lk-jwt-service (`rtc.example.com`): turns a Matrix OpenID token into a LiveKit token, only for users of this homeserver |

- **End-to-end encryption everywhere:** `encryption_enabled_by_default_for_room_type: all`, so every new room and
  direct message is encrypted. Keep the recovery key of each account; it is the only way to read old messages on a
  new device when no other session is left to verify it.
- **Call media without open ports at home:** LiveKit runs in single-port mode and advertises the Pangolin VPS as its
  address; two Pangolin raw resources forward 7881/tcp and 7882/udp through the tunnel
  ([Pangolin edge](../infrastructure/networking/pangolin/README.md#raw-tcpudp-resources-call-media-of-the-matrix-stack)).
- **Invites without authentik accounts:** registration is on but needs a registration token
  ([invite.sh](../stacks/matrix/invite.sh) creates, lists and revokes them, with a number of uses and an expiry).
  Invited accounts are Matrix only (password login, at least 12 characters) and get no access to any other app.
  `allow_existing_users` is off, so an authentik sign-in never lands in a self-registered account of the same name.
- **Phone notifications** go through each app's push gateway (WizardChat: its own gateway to Google or Apple; the
  F-Droid build uses UnifiedPush with a distributor app such as ntfy). `push.include_content: false`, so only room
  ID, event ID and unread count leave the server; the app fetches and decrypts the message itself. Sideloaded iOS
  builds get no push (re-signed bundle ID).
- **Rendered config reaches the running services:** Synapse and LiveKit read their files only at start;
  [komodo-render-watch](../platform/docker-vm/komodo-render-watch) restarts them after a deploy that changed them.
- **Keep `signing.key`:** it is the server's federation identity and lives next to the database in
  `/srv/appdata/matrix/synapse`; everything else in that folder is rendered on every deploy.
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
