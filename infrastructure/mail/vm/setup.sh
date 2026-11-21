#!/bin/bash
# Runs once inside VM mail as root (create-mail-vm.sh pushes the files to /root/mail-vm-files and starts it).
# Formats the 1 TB data disk (only if it is empty), mounts it at /srv/mail, installs Docker, the Komodo Periphery
# (server "mail") and the same OpenBao/Komodo hooks as VM docker. Safe to run again: every step checks first.
set -euo pipefail
F=/root/mail-vm-files; KOMODO_VERSION=v2.3.4
log() { echo "== $*"; }

log "data disk"
DEV=$(lsblk -dnbpo NAME,SIZE,TYPE | awk '$3 == "disk" && $2 > 500*1024^3 {print $1}')
[ "$(wc -w <<<"$DEV")" = 1 ] || { echo "expected exactly one disk > 500 GB, found: $DEV"; exit 1; }
case "$(blkid -o value -s LABEL "$DEV" || true)" in
  mail-data) echo "$DEV already formatted (mail-data)" ;;
  "") [ -z "$(blkid -o value -s TYPE "$DEV" || true)" ] || { echo "$DEV holds an unknown file system, not touching it"; exit 1; }
      mkfs.ext4 -q -L mail-data -m 0 "$DEV" ;;
  *)  echo "$DEV holds another file system, not touching it"; exit 1 ;;
esac
install -d -m 755 /srv/mail
grep -q 'LABEL=mail-data' /etc/fstab || cat "$F/fstab.snippet" >> /etc/fstab
systemctl daemon-reload; mountpoint -q /srv/mail || mount /srv/mail
install -d -m 755 /srv/mail/stalwart

log "WireGuard to the mail VPS"
command -v wg >/dev/null || apt-get install -y -q wireguard-tools
if [ ! -f /etc/wireguard/wg0.conf ]; then
  ( umask 077; K=$(wg genkey); sed "s#__PRIVATE_KEY__#$K#" "$F/wg0.conf.template" > /etc/wireguard/wg0.conf )
fi
systemctl enable --now wg-quick@wg0
WG_PUB=$(wg show wg0 public-key)

log "Stalwart data folder (image runs as uid/gid 2000)"
install -d -m 750 -o 2000 -g 2000 /srv/mail/stalwart/data

log "OpenBao CA"
install -m 644 "$F/openbao-ca.crt" /usr/local/share/ca-certificates/openbao.crt && update-ca-certificates >/dev/null

log "Docker"
if ! command -v docker >/dev/null; then
  install -d -m 755 /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
  echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian trixie stable" > /etc/apt/sources.list.d/docker.list
  apt-get update -q && apt-get install -y -q docker-ce docker-ce-cli containerd.io docker-compose-plugin
fi
install -m 644 "$F/daemon.json" /etc/docker/daemon.json
install -d /etc/systemd/system/docker.service.d && install -m 644 "$F/docker-10-mailmount.conf" /etc/systemd/system/docker.service.d/10-mailmount.conf
systemctl daemon-reload && systemctl restart docker

log "OpenBao and Komodo hooks (same files as VM docker)"
V=$F/docker-vm
install -m 755 "$V/bao-render-env" "$V/komodo-predeploy" "$V/komodo-compose" /usr/local/bin/
install -m 644 "$V/komodo-redact.py" /usr/local/lib/komodo-redact.py
install -m 755 "$V/komodo-bao-watch" /usr/local/sbin/komodo-bao-watch
install -m 644 "$V/komodo-bao-watch.service" "$V/komodo-bao-watch.timer" "$V/docker-block-bao.service" /etc/systemd/system/
systemctl daemon-reload && systemctl enable --now docker-block-bao.service
# bao-watch needs /etc/komodo/bao-watch.env (Komodo API key of service user bao-watch); timer enabled in the README step

log "Komodo git access (own read-only deploy key)"
install -d -m 700 /etc/komodo/github
install -m 644 "$V/komodo-github.gitconfig" /etc/komodo/github/gitconfig
[ -f /etc/komodo/github/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -C "komodo mail-vm (read-only)" -f /etc/komodo/github/id_ed25519
ssh-keyscan -t ed25519 github.com 2>/dev/null > /etc/komodo/github/known_hosts
ssh-keygen -lf /etc/komodo/github/known_hosts | grep -q 'SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU' ||
  { echo "GitHub host key fingerprint does not match the published one"; exit 1; }
install -d -m 700 /srv/local/komodo/repos

log "Komodo Periphery $KOMODO_VERSION"
if [ ! -x /usr/local/bin/periphery ]; then
  curl -fsSL -o /tmp/periphery "https://github.com/moghtech/komodo/releases/download/$KOMODO_VERSION/periphery-x86_64"
  echo "periphery sha256 (compare with the GitHub release): $(sha256sum /tmp/periphery | cut -d' ' -f1)"
  install -m 755 /tmp/periphery /usr/local/bin/periphery && rm /tmp/periphery
fi
install -m 644 "$F/periphery.config.toml" /etc/komodo/periphery.config.toml
install -m 644 "$F/periphery.service" /etc/systemd/system/periphery.service
install -d /etc/systemd/system/periphery.service.d && install -m 644 "$V/periphery-10-github.conf" /etc/systemd/system/periphery.service.d/10-github.conf
systemctl daemon-reload && systemctl enable periphery.service   # started in the README step, after the onboarding key

log "scli (stalwart-cli as gitops)"
install -m 700 "$F/scli" /usr/local/sbin/scli

log "unattended-upgrades"
systemctl enable --now unattended-upgrades >/dev/null 2>&1 || true

echo
echo "WireGuard public key of VM mail (goes into /etc/wireguard/wg0.conf on the VPS): $WG_PUB"
echo
echo "Deploy key for GitHub (<owner>/gitops-repo -> Settings -> Deploy keys, title 'komodo mail-vm', read-only):"
cat /etc/komodo/github/id_ed25519.pub
