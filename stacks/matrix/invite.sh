#!/usr/bin/env bash
# Invites for the Matrix server: registration tokens in the Matrix Authentication Service (MAS,
# account.password_registration_token_required). A token lets someone create a Matrix-only account (username +
# password, no authentik account) on https://account.example.com/register. It has a number of uses and an expiry; MAS
# checks both on every registration.
# Run on the Docker VM (needs the matrix-mas and matrix-postgres containers):
#   bash invite.sh new [uses] [days]   new token, default 1 use, valid 7 days
#   bash invite.sh list                all tokens with uses, expiry and state
#   bash invite.sh revoke <token>      revoke a token (accounts already made with it stay)
# "new" uses MAS's own CLI (mas-cli manage issue-user-registration-token). "list" and "revoke" read and update MAS's
# table user_registration_tokens directly (revoke sets revoked_at, as MAS's admin API does), so no admin token is
# needed. MAS reads the table on every registration: changes apply at once.
set -euo pipefail

SERVER="matrix.example.com"
REGISTER="https://account.example.com/register"
DB=(docker exec -i matrix-postgres psql -U synapse -d mas -v ON_ERROR_STOP=1 -X -q)

usage() { sed -n '6,9p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }

is_int() { [[ "$1" =~ ^[0-9]+$ ]] && (( "$1" >= 1 )); }

case "${1:-}" in
  new)
    uses="${2:-1}"
    days="${3:-7}"
    is_int "$uses" || { echo "uses must be a whole number >= 1" >&2; exit 2; }
    is_int "$days" || { echo "days must be a whole number >= 1" >&2; exit 2; }
    (( days <= 365 )) || { echo "at most 365 days" >&2; exit 2; }
    # 24 characters from 18 random bytes, letters and digits only: easy to copy, nothing to escape
    token="$(head -c 18 /dev/urandom | base64 | tr '+/' 'kq')"
    # mas-cli logs to the terminal; show its output only when it fails
    if ! out="$(docker exec matrix-mas mas-cli manage issue-user-registration-token --config /mas/mas.yaml \
                --token "$token" --usage-limit "$uses" --expires-in $(( days * 86400 )) 2>&1)"; then
      printf '%s\n' "$out" >&2; exit 1
    fi
    # confirm from the table that MAS stored it
    stored="$("${DB[@]}" -t -A -c "select to_char(expires_at at time zone 'Europe/Berlin', 'YYYY-MM-DD HH24:MI')
                                   from user_registration_tokens where token = '${token}';")"
    [[ -n "$stored" ]] || { echo "MAS did not store the token" >&2; exit 1; }
    cat <<EOF
Invite token: ${token}
Uses: ${uses}, valid until ${stored} (Berlin)

What the invited person does:
  1. Open ${REGISTER}, choose a username and a password, enter the token when asked for it.
  2. Sign in with any Matrix app, server ${SERVER}: Element X (phone), Element Web (https://element.example.com),
     WizardChat (https://chat.example.com or wizardchat.org/download). The app opens the sign-in page of
     account.example.com; sign in there with the new username and password.
  3. Set up key backup right away (Settings, Security / Encryption) and keep the recovery key.
Then invite them to the space: @<username>:${SERVER}
EOF
    ;;
  list)
    "${DB[@]}" -P pager=off -c "
      select token,
             coalesce(usage_limit::text, 'unlimited') as uses_allowed,
             times_used as used,
             coalesce(to_char(expires_at at time zone 'Europe/Berlin', 'YYYY-MM-DD HH24:MI'), 'never') as expires,
             case when revoked_at is not null then 'revoked'
                  when expires_at is not null and expires_at < now() then 'expired'
                  when usage_limit is not null and times_used >= usage_limit then 'used up'
                  else 'valid' end as state
      from user_registration_tokens order by created_at;"
    ;;
  revoke)
    token="${2:-}"
    [[ "$token" =~ ^[A-Za-z0-9._~-]{1,64}$ ]] || { echo "revoke needs a token" >&2; exit 2; }
    n="$("${DB[@]}" -t -A -c "with r as (update user_registration_tokens set revoked_at = now()
                                         where token = '${token}' and revoked_at is null returning 1)
                             select count(*) from r;")"
    if [[ "$n" == "1" ]]; then echo "revoked ${token}"; else echo "no such valid token: ${token}" >&2; exit 1; fi
    ;;
  *) usage ;;
esac
