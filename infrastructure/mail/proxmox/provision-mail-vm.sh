#!/bin/bash
# Runs on the Proxmox host (called by create-mail-vm.sh, safe to run again): pushes infrastructure/mail/vm/, the hooks from
# platform/docker-vm/, the OpenBao CA and (once) the mail-host AppRole into VM 105 through the guest agent, then runs
# infrastructure/mail/vm/setup.sh inside. Files travel base64-encoded (the agent API chokes on non-ASCII text otherwise).
set -euo pipefail
VMID=105; DIR=$(cd "$(dirname "$0")" && pwd)
VMFILES=$DIR/../../mail-vm; [ -d "$VMFILES" ] || VMFILES=$DIR/mail-vm
DVM=$DIR/../../docker-vm
qm agent $VMID ping >/dev/null || { echo "guest agent of VM $VMID not reachable"; exit 1; }
push() {  # local file, path in the VM; CRs stripped (a working copy from Windows has CRLF, Linux cannot run that)
  pvesh create /nodes/$(hostname)/qemu/$VMID/agent/file-write --file "$2" --content "$(tr -d '\r' < "$1" | base64 -w0)" --encode 0 >/dev/null
}
gexec() { qm guest exec $VMID --timeout "${T:-60}" -- "$@" | python3 -c 'import json,sys; d=json.load(sys.stdin); sys.stdout.write(d.get("out-data","")); sys.stderr.write(d.get("err-data","")); sys.exit(d.get("exitcode",1))'; }

gexec install -d -m 700 /root/mail-vm-files /root/mail-vm-files/docker-vm /etc/bao-render
for f in "$VMFILES"/*; do push "$f" "/root/mail-vm-files/$(basename "$f")"; done
for f in bao-render-env komodo-predeploy komodo-compose komodo-redact.py komodo-postdeploy komodo-bao-watch \
         komodo-bao-watch.service komodo-bao-watch.timer docker-block-bao.service komodo-github.gitconfig periphery-10-github.conf; do
  push "$DVM/$f" "/root/mail-vm-files/docker-vm/$f"
done
push /etc/mail-unlock/bao-ca.crt /root/mail-vm-files/openbao-ca.crt
if [ -s /root/mail-host-approle/role_id ]; then
  push /root/mail-host-approle/role_id   /etc/bao-render/role_id
  push /root/mail-host-approle/secret_id /etc/bao-render/secret_id
  gexec chmod 600 /etc/bao-render/role_id /etc/bao-render/secret_id
  rm -rf /root/mail-host-approle
fi
gexec sh -c 'chmod 600 /root/mail-vm-files/* /root/mail-vm-files/docker-vm/* 2>/dev/null; true'
T=900 gexec bash /root/mail-vm-files/setup.sh
echo "VM $VMID provisioned. Next: infrastructure/mail/README.md, step 4 (mail VPS) and 5 (Komodo)."
