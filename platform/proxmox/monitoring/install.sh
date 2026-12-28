#!/bin/bash
# Installs the collectors on the Proxmox host. Run as root on pve from a copy of platform/proxmox/monitoring/. Safe to run again:
# that is also the way to roll out a change of these files.
# Asks once for METRICS_PASSWORD (OpenBao kv/stacks/monitoring); an existing /etc/alloy/metrics-password is kept.
set -euo pipefail
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
command -v qm >/dev/null || { echo "this is not a Proxmox host" >&2; exit 1; }

echo "== Alloy (Grafana's signed apt repository)"
export DEBIAN_FRONTEND=noninteractive
if [ ! -s /etc/apt/sources.list.d/grafana.list ]; then
  install -d -m 755 /etc/apt/keyrings
  curl -fsSL -o /etc/apt/keyrings/grafana.asc https://apt.grafana.com/gpg-full.key
  chmod 644 /etc/apt/keyrings/grafana.asc
  echo "deb [signed-by=/etc/apt/keyrings/grafana.asc] https://apt.grafana.com stable main" > /etc/apt/sources.list.d/grafana.list
  # only Alloy may come from there
  printf 'Package: *\nPin: origin apt.grafana.com\nPin-Priority: -1\n\nPackage: alloy\nPin: origin apt.grafana.com\nPin-Priority: 500\n' > /etc/apt/preferences.d/grafana
fi
apt-get update -q
apt-get install -y -q alloy smartmontools

echo "== homelab-metrics"
install -m 755 homelab-metrics /usr/local/sbin/homelab-metrics
install -m 644 homelab-metrics.service homelab-metrics.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now homelab-metrics.timer
systemctl start homelab-metrics.service || echo "homelab-metrics reports a problem: journalctl -u homelab-metrics -n 20" >&2

echo "== configuration"
if [ ! -s /etc/alloy/metrics-password ]; then
  read -rsp "METRICS_PASSWORD: " P < /dev/tty; echo
  [ -n "$P" ] || { echo "empty password" >&2; exit 1; }
  (umask 077; printf %s "$P" > /etc/alloy/metrics-password); unset P
fi
chown alloy:alloy /etc/alloy/metrics-password; chmod 400 /etc/alloy/metrics-password
usermod -aG adm,systemd-journal alloy
[ ! -e /etc/alloy/config.alloy ] || cmp -s config.alloy /etc/alloy/config.alloy || cp -a /etc/alloy/config.alloy "/etc/alloy/config.alloy.before-$(date +%Y%m%d%H%M%S)"
install -m 644 config.alloy /etc/alloy/config.alloy
alloy validate /etc/alloy/config.alloy
systemctl enable alloy
systemctl restart alloy
sleep 5
systemctl is-active alloy
echo "done. Grafana, dashboard \"Disks and Proxmox\", shows data after about two minutes."
