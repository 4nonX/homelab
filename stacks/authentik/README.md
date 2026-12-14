# authentik

Single sign-on for the homelab at https://auth.example.com (server port 7000 on VM `docker`, reached through the internal
Traefik and Pangolin). Secrets come from OpenBao `kv/stacks/authentik` (rendered to `.env` by `komodo-predeploy`;
names in `.env.example`).

## Mail

authentik sends mail (invitations, recovery) through Stalwart, the same way as MAS and Vaultwarden:
`mail.example.com:587` (LAN submission listener, STARTTLS), user `admin@example.com` with the app password **`authentik`**
(send only), sender `Homelab <admin@example.com>`. Settings are in `compose.yaml`, the password is
`AUTHENTIK_EMAIL__PASSWORD` in OpenBao.

The app password (Stalwart `/account` as admin@example.com > App passwords) needs both permissions **"Sign in to the
server"** and **"Email: Send emails"** (only the second gives `550 5.7.1`), and Allowed IPs `192.0.2.15` (VM
`docker`). Store it in LXC `bao` without it reaching the shell history:

    read -rs P   # paste, Enter
    printf %s "$P" | bao kv patch -mount=kv stacks/authentik AUTHENTIK_EMAIL__PASSWORD=-; unset P

`kv patch` keeps the other keys. Not `AUTHENTIK_EMAIL__PASSWORD=-` with the value typed directly (that stores the
final newline too).

## Blueprints (from Git)

`blueprints/` is mounted read-only at `/blueprints/custom` in server and worker; the worker applies every file there
and re-applies it when it changes. Komodo redeploys the stack when a blueprint in `config_files` changes.

### matrix-invites.yaml: Matrix invitations by email

Lets the admin invite someone to Matrix from the authentik GUI only:

1. Admin > **Directory > Invitations > New Invitation**: flow **`matrix-invite`**, **Single use** on, an expiry,
   optionally custom attributes to pre-fill (`name: Jane Doe`, `email: jane@example.com`).
2. In the invitation's details: **Send via Email**, the person's address, template "Invitation".
3. The person opens the link, chooses username, display name, email and password (zxcvbn score at least 3 of 4 plus
   a breach check, the same bar as MAS), and is created as an **External** user under `users/matrix` in the group
   **`matrix-users`**, signed in and sent to https://chat.example.com.
4. There "Sign in with authentik": MAS creates the Matrix account `@username:matrix.example.com` at the first sign-in
   (no invite token, `registration_token_required: false` for the authentik provider).

Without a valid invitation the flow stops at its first stage, so it can't be used for open sign-up.

**Access:** these users get an authentik account, and authentik lets any user open an application that has no policy
binding. So `blueprints/access.yaml` binds every other application (including `forward-auth`, which covers all
services behind forward auth) to **authentik Admins**, and `matrix-invites.yaml` binds **matrix** to authentik Admins
plus `matrix-users`. **A new application must be added to `access.yaml`**, otherwise invited users can open it.

To remove someone: Directory > Users > deactivate (authentik), and in Element Admin deactivate the Matrix account.

## History

- 2026-12-14: mail through Stalwart; blueprint `matrix-invites.yaml` (email invitations for Matrix, group
  `matrix-users`, External users); `access.yaml`: until then no application had a binding (every authentik user
  could open all 21), now all are bound to authentik Admins (users then: the admin accounts, all in that group).
