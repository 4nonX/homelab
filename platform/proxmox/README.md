# Proxmox host: host-level settings

Settings on the host itself, outside any guest. Snapshots: [sanoid.conf](sanoid.conf). Off-site backup:
[backup/](backup/). Second way in: [../access/](../access/README.md).

## Thin pool for the guest system disks: autoextend

The guests' system disks live on an LVM thin pool on the host's SSD. The disks promised to guests (about 64 GB) are
larger than the pool (54 GB). Thin provisioning is fine while usage stays low, but a pool that really fills up freezes
or errors every guest on it at once. The volume group has about 15 GB free, enough to cover every promised disk in full.

LVM therefore grows the pool by itself: at 80 % use it extends by 20 % from the free space in the volume group,
watched by `dmeventd` (`lvm2-monitor`). One line in `/etc/lvm/lvm.conf`, section `activation`:

    thin_pool_autoextend_threshold = 80     # default 100 = never
    thin_pool_autoextend_percent = 20       # Debian default, unchanged

Check:

    lvmconfig activation/thin_pool_autoextend_threshold activation/thin_pool_autoextend_percent
    lvs -o lv_name,lv_size,data_percent,metadata_percent pve

Once the volume group's free space is used up, autoextend has nothing left to give: then add disk space or shrink the
promises.

## Web UI certificate (Let's Encrypt via ACME DNS-01)

The web UI on port 8006 has a Let's Encrypt certificate for `pve.example.com` in addition to the self-signed one, so
browsers that refuse self-signed certificates (for example an embedded app browser) can open
https://pve.example.com:8006. The self-signed certificate (`pve-ssl.pem`, for `pve`, `pve.lan`, the LAN address)
stays for the cluster tools.

| Part | Setting |
|---|---|
| ACME account | Datacenter → ACME → Accounts: `default`, an admin address, Let's Encrypt V2 |
| Challenge plugin | Datacenter → ACME → Challenge Plugins: `cloudflare` (Cloudflare Managed DNS), `CF_Token` + `CF_Account_ID` + `CF_Zone_ID`; the token is its own (`pve-acme`, Zone DNS Edit on `example.com` only), not the one Traefik uses |
| Domain | node `pve` → System → Certificates → ACME: `pve.example.com`, type DNS, plugin `cloudflare` |
| Name in the LAN | DNS rewrite `pve.example.com` → 192.0.2.16 (AdGuard). No public DNS record: the DNS challenge does not need one, and the public wildcard points to the VPS |

Renewal is automatic (`pve-daily-update`, 30 days before expiry). Check: node → System → Certificates, file
`pveproxy-ssl.pem`, or `openssl s_client -connect 192.0.2.16:8006 -servername pve.example.com </dev/null | openssl x509 -noout -issuer -enddate`.

## Subscription notice in the web UI

[pve-nosub](pve-nosub) makes `checked_command` in the web UI's JavaScript run the action directly instead of showing
the "No valid subscription" dialog first. [99pve-nosub](99pve-nosub) is an apt hook that re-applies it after every
package change, because updates restore the file.

It only patches when the expected line exists exactly once. If Proxmox changes the code, the script leaves the file
alone and the dialog simply comes back, instead of a broken UI. The original stays next to the file. Undo: remove the
hook and the script, `apt install --reinstall proxmox-widget-toolkit`.

## Graphical console for the VMs

The VMs boot from Debian cloud images with a serial console. That is enough day to day, but not as a fallback: the
cloud kernel has no graphics driver at all, so a virtual graphics card shows a scrambled or black picture. (The card
ran at 800x600 under OVMF while the kernel's EFI framebuffer assumed 1280x800; a screenshot taken through the QEMU
monitor showed the mismatch.)

The fix, per VM:

1. `qm set <vmid> --vga std`, keeping `serial0`, so the serial console still works.
2. A root password for the console only (`qm guest passwd <vmid> root`). SSH stays key-only.
3. Debian's standard kernel with the `bochs` DRM driver. Booted once with `grub-reboot` while the cloud kernel stayed
   the default, so a failed boot would have fallen back by itself; only after a successful graphical login were the
   cloud kernel packages removed.

Done on both VMs (Komodo VM, then the Docker VM with the [access LXC](../access/README.md) as the way in while it
restarted). Pitfalls on the way:

- `grub-reboot` only works with `GRUB_DEFAULT=saved`. Set it for the test boot (`grub-set-default 0` keeps the cloud
  kernel as the fallback), then back to `GRUB_DEFAULT=0` once the cloud kernels are gone.
- `bochs` is not in the initramfs even with `MODULES=most` (that covers disk, filesystem and network drivers). It loads
  from the root filesystem a moment later, which is enough for the console. What has to be in the initramfs is the
  disk driver (`virtio_scsi` / `virtio_blk`): check with `lsinitramfs` before the test boot.
- A cold start of the Docker VM with all stacks takes about 10 minutes.
