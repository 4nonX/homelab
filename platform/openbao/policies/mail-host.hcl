# VM mail (bao-render-env, komodo-bao-watch): read the secrets of its own stacks only
path "kv/data/stacks/stalwart" { capabilities = ["read"] }
path "kv/metadata/stacks/stalwart" { capabilities = ["read"] }
path "kv/data/stacks/monitoring-mail" { capabilities = ["read"] }
path "kv/metadata/stacks/monitoring-mail" { capabilities = ["read"] }
