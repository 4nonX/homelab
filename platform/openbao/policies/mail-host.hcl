# VM mail (bao-render-env, komodo-bao-watch): read the secrets of the stalwart stack only
path "kv/data/stacks/stalwart" { capabilities = ["read"] }
path "kv/metadata/stacks/stalwart" { capabilities = ["read"] }
