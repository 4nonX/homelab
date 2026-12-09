// render-config.mjs <template> <target>: writes AFFiNE's config.json from the committed template (no secrets) plus
// the authentik client ID and secret from the environment (.env, rendered from OpenBao kv/stacks/affine).
// AFFiNE reads OAuth providers only from config.json. Runs in the affine_migration container on every deploy,
// before the server starts; the target is replaced atomically and readable by its owner only.
import { readFileSync, renameSync, writeFileSync } from 'node:fs';

const [template, target] = process.argv.slice(2);
if (!template || !target) {
  console.error('usage: node render-config.mjs <template> <target>');
  process.exit(2);
}

const missing = ['AFFINE_OIDC_CLIENT_ID', 'AFFINE_OIDC_CLIENT_SECRET'].filter(name => !process.env[name]);
if (missing.length > 0) {
  console.error(`render-config: missing ${missing.join(', ')}`);
  process.exit(1);
}

const config = JSON.parse(readFileSync(template, 'utf8'));
const oidc = config.oauth?.['providers.oidc'];
if (!oidc?.issuer) {
  console.error('render-config: template has no oauth."providers.oidc".issuer');
  process.exit(1);
}
oidc.clientId = process.env.AFFINE_OIDC_CLIENT_ID;
oidc.clientSecret = process.env.AFFINE_OIDC_CLIENT_SECRET;

const tmp = `${target}.tmp`;
writeFileSync(tmp, `${JSON.stringify(config, null, 2)}\n`, { mode: 0o600 });
renameSync(tmp, target);
console.log(`render-config: wrote ${target}`);
