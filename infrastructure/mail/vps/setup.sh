#!/bin/bash
# Runs once on the mail VPS (as root) with the files of infrastructure/mail/vps/ in the same folder.
# Needs: hostname mail.example.com, rDNS for both IPs, port 25 open (all done 2026-11-20), the WireGuard key from
# the first setup in /etc/wireguard/vps.key, and the public key of VM mail as argument.
#   bash setup.sh <public key of VM mail>
# Safe to run again.
set -euo pipefail
DIR=$(cd "$(dirname "$0")" && pwd); MAIL_PUB=${1:?usage: setup.sh <WireGuard public key of VM mail>}
log() { echo "== $*"; }

log "packages"
export DEBIAN_FRONTEND=noninteractive
debconf-set-selections <<<"postfix postfix/main_mailer_type select No configuration"
apt-get update -q && apt-get install -y -q nftables wireguard-tools unbound postfix haproxy fail2ban unattended-upgrades

log "firewall"
install -d /etc/nftables.d && install -m 644 "$DIR/hostfw.nft" /etc/nftables.d/hostfw.nft
printf '#!/usr/sbin/nft -f\ninclude "/etc/nftables.d/*.nft"\n' > /etc/nftables.conf
nft -f /etc/nftables.conf && systemctl enable nftables

log "WireGuard"
[ -s /etc/wireguard/vps.key ] || { umask 077; wg genkey > /etc/wireguard/vps.key; }
( umask 077; sed -e "s#__PRIVATE_KEY__#$(cat /etc/wireguard/vps.key)#" -e "s#__MAIL_VM_PUBLIC_KEY__#$MAIL_PUB#" \
    "$DIR/wg0.conf.template" > /etc/wireguard/wg0.conf )
systemctl enable wg-quick@wg0 && systemctl restart wg-quick@wg0
echo "VPS public key: $(wg pubkey < /etc/wireguard/vps.key)"

log "unbound (validating resolver for DANE)"
systemctl enable --now unbound
# the provider writes a static resolv.conf with its own resolvers; Postfix needs the validating one (AD flag) for DANE
if ! grep -q '^nameserver 127.0.0.1' /etc/resolv.conf; then
  cp -n /etc/resolv.conf /etc/resolv.conf.provider
  printf '# local validating resolver (unbound), needed for DANE in Postfix; provider original: /etc/resolv.conf.provider\nnameserver 127.0.0.1\nnameserver ::1\noptions edns0 trust-ad\n' > /etc/resolv.conf
fi

log "Postfix (outbound relay only)"
install -m 644 "$DIR/postfix-main.cf" /etc/postfix/main.cf
install -d /etc/systemd/system/postfix@-.service.d && install -m 644 "$DIR/postfix-10-wg.conf" /etc/systemd/system/postfix@-.service.d/10-wg.conf
systemctl daemon-reload && postfix check && systemctl restart postfix

log "HAProxy (mail ports -> Stalwart at home, PROXY protocol)"
install -m 644 "$DIR/haproxy.cfg" /etc/haproxy/haproxy.cfg
install -d /etc/systemd/system/haproxy.service.d && install -m 644 "$DIR/haproxy-10-wg.conf" /etc/systemd/system/haproxy.service.d/10-wg.conf
haproxy -c -f /etc/haproxy/haproxy.cfg && systemctl daemon-reload && systemctl enable haproxy && systemctl restart haproxy

log "unattended-upgrades"
systemctl enable --now unattended-upgrades >/dev/null 2>&1 || true
echo "done. Tunnel: wg show wg0 (handshake appears once VM mail is up)."
