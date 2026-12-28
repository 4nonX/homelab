#!/bin/sh
# Keeps qBittorrent on the port Proton forwards, and bound to the VPN interface. Runs inside the protonvpn container
# (see its entrypoint in compose.yaml): qBittorrent shares that container's network, so it answers on 127.0.0.1, and
# requests from there need no password (qBittorrent setting "Bypass authentication for clients on localhost").
# Compares every 15 seconds and writes only on a difference, so a restart of either container needs no extra handling.
# While Proton has no port for us (file empty or missing) qBittorrent is left alone: it stays bound to proton0.
PORT_FILE=${PORT_FILE:-/config/forwarded_port}
QBT=${QBT:-http://127.0.0.1:8080}
INTERFACE=${INTERFACE:-proton0}
INTERVAL=${INTERVAL:-15}

while :; do
  sleep "$INTERVAL"
  port=$(cat "$PORT_FILE" 2>/dev/null)
  case $port in '' | *[!0-9]*) continue ;; esac
  prefs=$(curl -fsS -m 10 "$QBT/api/v2/app/preferences" 2>/dev/null) || continue # not started yet
  case $prefs in
    *"\"current_network_interface\":\"$INTERFACE\""*)
      case $prefs in *"\"listen_port\":$port,"* | *"\"listen_port\":$port}"*) continue ;; esac ;;
  esac
  if curl -fsS -m 10 -o /dev/null "$QBT/api/v2/app/setPreferences" --data-urlencode \
    "json={\"listen_port\":$port,\"current_network_interface\":\"$INTERFACE\",\"random_port\":false,\"upnp\":false}"; then
    echo "[port-sync] qBittorrent now listens on port $port ($INTERFACE)"
  else
    echo "[port-sync] qBittorrent refused port $port, trying again"
  fi
done
