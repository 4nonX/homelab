#!/bin/bash
# Installs or updates Gatus on the mail VPS. Run there as root from a copy of infrastructure/mail/vps/gatus/. Safe to run again: that
# is also the way to roll out a new image or a change of the configuration.
set -euo pipefail
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "docker compose is missing on this server" >&2; exit 1; }
ss -ltn | grep -q '127.0.0.1:25 ' || { echo "Postfix does not listen on 127.0.0.1:25, alerts could not be sent" >&2; exit 1; }
if ss -ltnp | grep '127.0.0.1:8080 ' | grep -qv gatus; then echo "port 8080 is taken by another program" >&2; exit 1; fi
free=$(awk '/MemAvailable/ {print int($2 / 1024)}' /proc/meminfo)
[ "$free" -ge 200 ] || { echo "only $free MB of memory available, 200 needed" >&2; exit 1; }

install -d -m 755 /opt/gatus /opt/gatus/config
install -d -m 750 -o 65534 -g 65534 /opt/gatus/data
install -m 644 compose.yaml /opt/gatus/compose.yaml
install -m 644 config/config.yaml /opt/gatus/config/config.yaml
cd /opt/gatus
docker compose pull -q
docker compose up -d --force-recreate
for _ in $(seq 1 30); do
  curl -fsS -o /dev/null http://127.0.0.1:8080/health && { echo "Gatus is running."; exit 0; }
  sleep 1
done
docker logs --tail 20 gatus >&2
exit 1
