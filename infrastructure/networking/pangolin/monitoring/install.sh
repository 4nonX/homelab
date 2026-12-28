#!/bin/bash
# Installs the collector on the Pangolin VPS. Run there as root from a copy of infrastructure/networking/pangolin/monitoring/. Safe to run
# again: that is also the way to roll out a change of these files. Changes nothing about Pangolin, Docker or Tailscale.
set -euo pipefail
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
[ -e /opt/pangolin/config/db/db.sqlite ] || { echo "no Pangolin in /opt/pangolin: this is not the Pangolin VPS" >&2; exit 1; }
command -v python3 >/dev/null || { echo "python3 is missing" >&2; exit 1; }
[ -e /sys/fs/cgroup/cgroup.controllers ] || { echo "this system uses cgroup version 1, pangolin-vps-metrics reads version 2" >&2; exit 1; }
if ! systemctl is-active -q alloy; then
  free=$(awk '/MemAvailable/ {print int($2 / 1024)}' /proc/meminfo)
  [ "$free" -ge 400 ] || { echo "only $free MB of memory available, 400 needed" >&2; exit 1; }
  disk=$(df --output=avail -m / | tail -1)
  [ "$disk" -ge 1500 ] || { echo "only $disk MB of disk space free, 1500 needed" >&2; exit 1; }
fi
# the first connection through Tailscale can take a few seconds
curl -sS -o /dev/null --retry 3 --retry-all-errors -m 10 http://docker.tailnet.example:8314/ ||
  { echo "VM docker does not answer on docker.tailnet.example:8314: look at tailscale status, and the stacks tailscale and monitoring at home" >&2; exit 1; }

echo "== Alloy (Grafana's signed apt repository)"
# NEEDRESTART_SUSPEND: Ubuntu would otherwise restart services such as Docker, and with it every public site
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_SUSPEND=1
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

echo "== pangolin-vps-metrics"
install -m 755 pangolin-vps-metrics /usr/local/sbin/pangolin-vps-metrics
install -m 644 pangolin-vps-metrics.service pangolin-vps-metrics.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now pangolin-vps-metrics.timer
systemctl start pangolin-vps-metrics.service || echo "pangolin-vps-metrics reports a problem: journalctl -u pangolin-vps-metrics -n 20" >&2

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
echo "done. Grafana, dashboard \"Pangolin server\", shows data after about two minutes."
