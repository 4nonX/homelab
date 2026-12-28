#!/bin/bash
# Installs the collector on the mail VPS. Run there as root from a copy of infrastructure/mail/vps/monitoring/. Safe to run
# again: that is also the way to roll out a change of these files. Changes nothing about Postfix, HAProxy or WireGuard.
set -euo pipefail
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
[ -e /sys/class/net/wg0 ] || { echo "no WireGuard interface wg0: this is not the mail VPS, or the tunnel is off" >&2; exit 1; }
if ! systemctl is-active -q alloy; then
  free=$(awk '/MemAvailable/ {print int($2 / 1024)}' /proc/meminfo)
  [ "$free" -ge 450 ] || { echo "only $free MB of memory available, 450 needed" >&2; exit 1; }
  disk=$(df --output=avail -m / | tail -1)
  [ "$disk" -ge 1500 ] || { echo "only $disk MB of disk space free, 1500 needed" >&2; exit 1; }
fi
curl -sS -o /dev/null -m 5 http://10.200.0.2:8312/ ||
  { echo "VM mail does not answer on 10.200.0.2:8312: deploy the stack monitoring-mail first" >&2; exit 1; }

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
apt-get install -y -q alloy

echo "== mail-vps-metrics"
install -m 755 mail-vps-metrics /usr/local/sbin/mail-vps-metrics
install -m 644 mail-vps-metrics.service mail-vps-metrics.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now mail-vps-metrics.timer
systemctl start mail-vps-metrics.service || echo "mail-vps-metrics reports a problem: journalctl -u mail-vps-metrics -n 20" >&2

echo "== configuration"
install -d /etc/systemd/system/alloy.service.d
install -m 644 alloy-10-limits.conf /etc/systemd/system/alloy.service.d/10-limits.conf
usermod -aG adm,systemd-journal alloy
[ ! -e /etc/alloy/config.alloy ] || cmp -s config.alloy /etc/alloy/config.alloy || cp -a /etc/alloy/config.alloy "/etc/alloy/config.alloy.before-$(date +%Y%m%d%H%M%S)"
install -m 644 config.alloy /etc/alloy/config.alloy
alloy validate /etc/alloy/config.alloy
systemctl daemon-reload
systemctl enable alloy
systemctl restart alloy
sleep 5
systemctl is-active alloy
echo "done. Grafana, dashboard \"Mail server\", shows data after about two minutes."
