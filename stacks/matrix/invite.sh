#!/usr/bin/env bash
# Invites for the Matrix server: registration tokens (Synapse, registration_requires_token).
# A token lets someone create a Matrix-only account (username + password, no authentik account). It has a number of
# uses and an expiry; Synapse checks both on every registration.
# Run on the Docker VM (needs the matrix-postgres container):
#   bash invite.sh new [uses] [days]   new token, default 1 use, valid 7 days
#   bash invite.sh list                all tokens with uses and expiry
#   bash invite.sh revoke <token>      delete a token (accounts already made with it stay)
# Talks to Synapse's database directly (table registration_tokens, the same one the admin API writes), so it needs no
# admin access token. Synapse reads the table on every check: changes apply at once.
set -euo pipefail

SERVER="matrix.example.com"
WEB="https://chat.example.com"
DB=(docker exec -i matrix-postgres psql -U synapse -d synapse -v ON_ERROR_STOP=1 -X -q)

usage() { sed -n '5,8p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }

is_int() { [[ "$1" =~ ^[0-9]+$ ]] && (( "$1" >= 1 )); }

case "${1:-}" in
  new)
    uses="${2:-1}"
    days="${3:-7}"
    is_int "$uses" || { echo "uses must be a whole number >= 1" >&2; exit 2; }
    is_int "$days" || { echo "days must be a whole number >= 1" >&2; exit 2; }
    (( days <= 365 )) || { echo "at most 365 days" >&2; exit 2; }
    # 24 characters from 18 random bytes, letters and digits only (Synapse allows [A-Za-z0-9._~-], at most 64)
    token="$(head -c 18 /dev/urandom | base64 | tr '+/' 'kq')"
    expiry_ms=$(( ( $(date +%s) + days * 86400 ) * 1000 ))
    "${DB[@]}" -c "insert into registration_tokens (token, uses_allowed, pending, completed, expiry_time)
                   values ('${token}', ${uses}, 0, 0, ${expiry_ms});"
    until_date="$(date -d "@$(( expiry_ms / 1000 ))" '+%Y-%m-%d %H:%M %Z')"
    cat <<EOF
Invite token: ${token}
Uses: ${uses}, valid until ${until_date}

What the invited person does:
  1. Open ${WEB} (or the WizardChat app from wizardchat.org/download), choose "Register", server ${SERVER}.
  2. Pick a username and a password (at least 12 characters), then enter the token when asked for it.
  3. Set up key backup right away (Settings, Security) and keep the recovery key.
Then invite them to the space: @<username>:${SERVER}
EOF
    ;;
  list)
    "${DB[@]}" -P pager=off -c "
      select token,
             coalesce(uses_allowed::text, 'unlimited') as uses_allowed,
             completed as used, pending,
             case when expiry_time is null then 'never'
                  else to_char(to_timestamp(expiry_time / 1000), 'YYYY-MM-DD HH24:MI') end as expires,
             case when expiry_time is not null and expiry_time < extract(epoch from now()) * 1000 then 'expired'
                  when uses_allowed is not null and completed + pending >= uses_allowed then 'used up'
                  else 'valid' end as state
      from registration_tokens order by expiry_time nulls last;"
    ;;
  revoke)
    token="${2:-}"
    [[ "$token" =~ ^[A-Za-z0-9._~-]{1,64}$ ]] || { echo "revoke needs a token" >&2; exit 2; }
    n="$("${DB[@]}" -t -A -c "with d as (delete from registration_tokens where token = '${token}' returning 1)
                             select count(*) from d;")"
    if [[ "$n" == "1" ]]; then echo "revoked ${token}"; else echo "no such token: ${token}" >&2; exit 1; fi
    ;;
  *) usage ;;
esac
