#!/bin/bash
# Runs once on the Proxmox host, after create-mail-storage.sh: creates VM mail (ID 105, 192.0.2.21).
#   system disk  12 GB  on mainpool-vm   (unencrypted, snapshotted with mainpool/vm like the other guests)
#   data disk     1 TB  on mainpool-mail (encrypted, thin: only what is stored uses space)
# RAM: 4 GB max, ballooning down to 2 GB under host pressure (Stalwart itself needs ~0.3 GB; headroom for imports and search).
# Debian 13 *generic* cloud image (standard kernel: the graphical console works, see platform/proxmox/README.md).
# onboot is off: mail-unlock.service starts the VM after loading the key. Then it pushes infrastructure/mail/vm/ and the
# mail-host AppRole into the VM and runs infrastructure/mail/vm/setup.sh there.
# Stops without changing anything if the ID or the address are taken.
set -euo pipefail
VMID=105; IP=192.0.2.21; DIR=$(cd "$(dirname "$0")" && pwd)
VMFILES=$DIR/../../mail-vm; [ -d "$VMFILES" ] || VMFILES=$DIR/mail-vm
IMG_URL=https://cloud.debian.org/images/cloud/trixie/latest
IMG=debian-13-generic-amd64.qcow2; CACHE=/var/lib/vz/template/cache
[ ! -e /etc/pve/qemu-server/$VMID.conf ] && [ ! -e /etc/pve/lxc/$VMID.conf ] || { echo "ID $VMID is already in use"; exit 1; }
if ping -c 2 -W 1 "$IP" >/dev/null 2>&1; then echo "$IP already answers on the network"; exit 1; fi
[ "$(zfs get -H -o value keystatus mainpool/mail)" = available ] || { echo "mainpool/mail is locked: run mail-unlock first"; exit 1; }
[ -s /root/mail-host-approle/role_id ] || { echo "/root/mail-host-approle missing: run create-mail-storage.sh first"; exit 1; }
[ -f "$VMFILES/setup.sh" ] || { echo "mail-vm files not found next to this script"; exit 1; }

# image, checked against Debian's SHA512SUMS
mkdir -p "$CACHE"; cd "$CACHE"
curl -fsSLO "$IMG_URL/$IMG"; curl -fsSL "$IMG_URL/SHA512SUMS" | grep " $IMG\$" | sha512sum -c -

install -m 644 "$DIR/../cloud-init/mail-user.yaml" /var/lib/vz/snippets/mail-user.yaml 2>/dev/null ||
  install -m 644 "$DIR/mail-user.yaml" /var/lib/vz/snippets/mail-user.yaml

qm create $VMID --name mail --description "Mail (Stalwart). Data disk on encrypted mainpool/mail, started by mail-unlock.service. infra/mail/ in the repo." \
  --ostype l26 --machine q35 --bios ovmf --cpu host --cores 2 --memory 4096 --balloon 2048 --agent enabled=1 \
  --scsihw virtio-scsi-single --net0 virtio,bridge=vmbr0 --serial0 socket --vga std --onboot 0
qm set $VMID --efidisk0 mainpool-vm:0,efitype=4m,pre-enrolled-keys=0
qm set $VMID --scsi0 "mainpool-vm:0,import-from=$CACHE/$IMG,discard=on,iothread=1,ssd=1"
qm resize $VMID scsi0 12G
qm set $VMID --scsi1 mainpool-mail:1024,discard=on,iothread=1
qm set $VMID --ide2 mainpool-vm:cloudinit --cicustom user=local:snippets/mail-user.yaml \
  --ipconfig0 ip=$IP/24,gw=192.0.2.1 --nameserver 192.0.2.1 --searchdomain lan --boot order=scsi0
qm start $VMID

echo "waiting for the guest agent (cloud-init installs it on first boot)"
for i in $(seq 1 60); do qm agent $VMID ping >/dev/null 2>&1 && break; sleep 10; done
qm agent $VMID ping >/dev/null
qm guest exec $VMID --timeout 600 -- cloud-init status --wait >/dev/null || true

bash "$DIR/provision-mail-vm.sh"
