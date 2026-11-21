# pve (mail-unlock.service): read the key of the encrypted dataset mainpool/mail, nothing else
path "kv/data/infra/mail-zfs" { capabilities = ["read"] }
