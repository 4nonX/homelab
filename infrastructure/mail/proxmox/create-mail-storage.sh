#!/bin/bash
# Runs once on the Proxmox host. Creates the encrypted dataset mainpool/mail (the ONLY encrypted dataset on the host)
# and the Proxmox storage mainpool-mail on it. The key is generated here, stored in OpenBao (kv/infra/mail-zfs) and
# printed once for the password manager; it is never written to disk on pve.
# Also creates the AppRoles mail-unlock (pve reads the key at boot) and mail-host (VM mail reads kv/stacks/stalwart).
# Stops without changing anything if the dataset or the storage already exist.
# Needs: platform/openbao/policies/mail-*.hcl (repo layout, or copied next to this script; see infrastructure/mail/README.md).
set -euo pipefail
DIR=$(cd "$(dirname "$0")" && pwd)
DS=mainpool/mail; STORE=mainpool-mail; PVE_IP=192.0.2.16; MAIL_IP=192.0.2.21
BAO_ADDR=https://192.0.2.17:8200; D=/etc/mail-unlock
P=$DIR/../../openbao/policies; [ -d "$P" ] || P=$DIR    # repo layout, or all files copied into one folder
POL_UNLOCK=$P/mail-unlock.hcl; POL_HOST=$P/mail-host.hcl

zfs list -H "$DS" >/dev/null 2>&1 && { echo "$DS already exists"; exit 1; }
pvesm status --storage "$STORE" >/dev/null 2>&1 && { echo "storage $STORE already exists"; exit 1; }
[ -r "$POL_UNLOCK" ] && [ -r "$POL_HOST" ] || { echo "policy files missing next to this script"; exit 1; }
command -v jq >/dev/null || apt-get install -y jq

install -d -m 700 "$D" /root/mail-host-approle
pct pull 102 /opt/openbao/tls/ca.crt "$D/bao-ca.crt"
export CURL_CA_BUNDLE=$D/bao-ca.crt

read -rp "OpenBao user [dan]: " U; U=${U:-dan}
read -rsp "OpenBao password for $U: " P; echo
LOGIN=$(jq -n --arg p "$P" '{password: $p}' | curl -sS -X POST "$BAO_ADDR/v1/auth/userpass/login/$U" -d @-)
unset P
TOKEN=$(jq -r '.auth.client_token // empty' <<<"$LOGIN")
[ -n "$TOKEN" ] || { echo "OpenBao login failed: $(jq -r '.errors | join(", ")' <<<"$LOGIN" 2>/dev/null || echo "$LOGIN")"; exit 1; }
unset LOGIN
trap 'curl -fsS -o /dev/null -X POST -H "X-Vault-Token: $TOKEN" "$BAO_ADDR/v1/auth/token/revoke-self" || true' EXIT
api() { curl -fsS -H "X-Vault-Token: $TOKEN" "$@"; }

# 1. key -> OpenBao first: if that fails, nothing has been created yet
KEY=$(head -c 32 /dev/urandom | base64 -w0)
api -o /dev/null -X POST "$BAO_ADDR/v1/kv/data/infra/mail-zfs" -d "$(jq -n --arg k "$KEY" '{data: {key: $k}}')"
[ "$(api "$BAO_ADDR/v1/kv/data/infra/mail-zfs" | jq -r .data.data.key)" = "$KEY" ] || { echo "key read-back from OpenBao failed"; exit 1; }

# 2. policies and AppRoles (each bound to the address it may log in from)
api -o /dev/null -X PUT "$BAO_ADDR/v1/sys/policies/acl/mail-unlock" -d "$(jq -n --rawfile p "$POL_UNLOCK" '{policy: $p}')"
api -o /dev/null -X PUT "$BAO_ADDR/v1/sys/policies/acl/mail-host"   -d "$(jq -n --rawfile p "$POL_HOST" '{policy: $p}')"
role() {  # role name, policy, cidr, output dir
  api -o /dev/null -X POST "$BAO_ADDR/v1/auth/approle/role/$1" -d "$(jq -n --arg pol "$2" --arg c "$3" \
    '{token_policies: [$pol], token_ttl: "5m", token_max_ttl: "15m", secret_id_bound_cidrs: [$c], token_bound_cidrs: [$c]}')"
  ( umask 077
    api "$BAO_ADDR/v1/auth/approle/role/$1/role-id" | jq -j .data.role_id > "$4/role_id"
    api -X POST "$BAO_ADDR/v1/auth/approle/role/$1/secret-id" | jq -j .data.secret_id > "$4/secret_id" )
}
role mail-unlock mail-unlock "$PVE_IP/32"  "$D"
role mail-host   mail-host   "$MAIL_IP/32" /root/mail-host-approle

# 3. the dataset: encrypted with the raw 32-byte key, no mountpoint (it only holds zvols)
printf '%s' "$KEY" | base64 -d | zfs create -o encryption=aes-256-gcm -o keyformat=raw -o keylocation=prompt \
  -o mountpoint=none "$DS"
pvesm add zfspool "$STORE" --pool "$DS" --content images --sparse 1 --blocksize 16k

echo
echo "=== Put this key into the password manager NOW (entry \"mail zfs key\", base64 of the raw key) ==="
echo "$KEY"
echo "=== Without it AND without OpenBao, the mail and its backups are unreadable. ==="
unset KEY
zfs get -H -o property,value encryption,keyformat,keystatus "$DS"
echo "AppRole mail-host credentials for VM mail: /root/mail-host-approle (create-mail-vm.sh pushes and deletes them)"
