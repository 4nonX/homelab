#!/bin/bash
# Installs the portable mail export on VM mail (as root, from a copy of infrastructure/mail/vm/mail-export/). Safe to re-run.
# Needs MAIL_EXPORT_PASSWORD in OpenBao kv/stacks/stalwart (and a deploy of the stalwart stack, which renders .env).
set -euo pipefail
cd "$(dirname "$0")"
command -v mbsync >/dev/null || DEBIAN_FRONTEND=noninteractive apt-get install -y -q isync
install -d -m 700 /etc/mail-export /srv/mail/export /srv/mail/export/dan   # mbsync does not create the store root
install -m 600 mbsyncrc /etc/mail-export/mbsyncrc
install -m 700 mail-export-pass /usr/local/sbin/mail-export-pass
install -m 644 mail-export.service mail-export.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now mail-export.timer
[ -n "$(/usr/local/sbin/mail-export-pass)" ] || echo "MAIL_EXPORT_PASSWORD is not in the stalwart .env yet (OpenBao, then deploy)" >&2
echo "installed; first run: systemctl start mail-export.service; journalctl -u mail-export -f"
