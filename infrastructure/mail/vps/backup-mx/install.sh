#!/bin/bash
# Backup MX on the mail VPS. Run as root on the VPS from a copy of infrastructure/mail/vps/ (after setup.sh):
#   bash backup-mx/install.sh
# Safe to run again. What it does, in order:
#   1. firewall (port 80 for ACME) and HAProxy config from ../ (backup server in backend smtp, local listener 127.0.0.2:25)
#   2. certbot: Let's Encrypt certificate for mail.example.com via HTTP-01 (standalone on port 80), reload hook
#   3. Postfix: maps in /etc/postfix/backup-mx/, main.cf from ../, master.cf snippet (once), the copy script
#   4. checks: postfix check, haproxy -c, a test lookup
set -euo pipefail
cd "$(dirname "$0")"
B=/etc/postfix/backup-mx
STAMP=$(date +%Y%m%d%H%M)

echo "== 1. firewall + HAProxy"
cp -a /etc/nftables.d/hostfw.nft "/etc/nftables.d/hostfw.nft.pre-backupmx-$STAMP"
install -m 644 ../hostfw.nft /etc/nftables.d/hostfw.nft
nft -c -f /etc/nftables.d/hostfw.nft && nft -f /etc/nftables.d/hostfw.nft
cp -a /etc/haproxy/haproxy.cfg "/etc/haproxy/haproxy.cfg.pre-backupmx-$STAMP"
install -m 644 ../haproxy.cfg /etc/haproxy/haproxy.cfg.new
haproxy -c -f /etc/haproxy/haproxy.cfg.new
# HAProxy is reloaded only at the very end, once Postfix listens on 2525

echo "== 2. certificate"
command -v certbot >/dev/null || DEBIAN_FRONTEND=noninteractive apt-get install -y -q certbot
if [ ! -s /etc/letsencrypt/live/mail.example.com/fullchain.pem ]; then
  certbot certonly --standalone --non-interactive --agree-tos -m postmaster@example.com \
    --key-type ecdsa -d mail.example.com
fi
install -d /etc/letsencrypt/renewal-hooks/deploy
cat > /etc/letsencrypt/renewal-hooks/deploy/postfix-reload <<'H'
#!/bin/sh
systemctl reload postfix
H
chmod 755 /etc/letsencrypt/renewal-hooks/deploy/postfix-reload

echo "== 3. Postfix"
install -d -m 755 "$B"
for f in recipients transport bcc; do install -m 644 "$f" "$B/$f"; postmap "$B/$f"; done
install -m 755 backup-mx-copy /usr/local/sbin/backup-mx-copy
cp -a /etc/postfix/main.cf "/etc/postfix/main.cf.pre-backupmx-$STAMP"
cp -a /etc/postfix/master.cf "/etc/postfix/master.cf.pre-backupmx-$STAMP"
install -m 644 ../postfix-main.cf /etc/postfix/main.cf      # contains the backup-MX settings (relay_domains ...)
grep -q '^127.0.0.1:2525 ' /etc/postfix/master.cf || { echo; cat master.cf.snippet; } >> /etc/postfix/master.cf
postfix check
systemctl reload postfix
sleep 2
ss -ltn | grep -q '127.0.0.1:2525' || { echo "Postfix does not listen on 127.0.0.1:2525" >&2; exit 1; }

echo "== 4. HAProxy live"
mv /etc/haproxy/haproxy.cfg.new /etc/haproxy/haproxy.cfg
systemctl reload haproxy
postmap -q user@example.com "hash:$B/recipients" && postmap -q example.com "hash:$B/transport"
echo "backup MX installed"
