"""Create MAS's own secrets once: mas_secrets.py <mas dir> <synapse dir>.

These are server-internal values that no person ever types, like Synapse's signing.key, so they are generated here
on the first deploy and kept with the data (nightly backup) instead of in OpenBao:

  <mas dir>/encryption      32 random bytes, hex; encrypts cookies and database fields. Never changes once written.
  <mas dir>/matrix-secret   shared secret MAS <-> Synapse (admin calls, token introspection)
  <mas dir>/keys/rsa.pem    RSA 3072 signing key (PKCS#8 PEM) for ID tokens
  <synapse dir>/mas_secret  copy of matrix-secret for Synapse's matrix_authentication_service.secret_path

Existing files are never overwritten. Exits non-zero if anything is missing afterwards.
"""
import os
import secrets
import sys
from pathlib import Path

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa


def write_once(path: Path, content: bytes) -> None:
    if path.exists():
        return
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, "wb") as fh:
        fh.write(content)
    print(f"created {path}")


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit("usage: mas_secrets.py <mas dir> <synapse dir>")
    mas, synapse = Path(sys.argv[1]), Path(sys.argv[2])
    for d in (mas, synapse):
        if not d.is_dir():
            sys.exit(f"{d} is not mounted")
    (mas / "keys").mkdir(mode=0o700, exist_ok=True)

    write_once(mas / "encryption", secrets.token_hex(32).encode())
    write_once(mas / "matrix-secret", secrets.token_urlsafe(48).encode())
    key_path = mas / "keys" / "rsa.pem"
    if not key_path.exists():
        key = rsa.generate_private_key(public_exponent=65537, key_size=3072)
        write_once(key_path, key.private_bytes(
            serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()))

    # Synapse's copy follows MAS's value; rewritten when it differs (same inode not needed: read at start only)
    shared = (mas / "matrix-secret").read_bytes()
    target = synapse / "mas_secret"
    if not target.exists() or target.read_bytes() != shared:
        fd = os.open(target, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "wb") as fh:
            fh.write(shared)
        print(f"wrote {target}")

    for p in (mas / "encryption", mas / "matrix-secret", key_path, target):
        if not p.is_file() or p.stat().st_size == 0:
            sys.exit(f"{p} missing or empty")


if __name__ == "__main__":
    main()
