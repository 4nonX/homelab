"""Render the stack's config files: render.py <template dir> <output dir>.

Every <template dir>/<part>/<name>.tmpl becomes <output dir>/<part>/<name>, with ${VAR} replaced by the environment
variable VAR. A missing or empty variable is an error, so a half-rendered file never reaches a service. Files are
written in place (same inode), so single-file mounts of the output stay current. homeserver.yaml and mas.yaml hold
secrets: 600, the rest 644.
"""
import os
import re
import sys
from pathlib import Path

SECRET_FILES = {"homeserver.yaml", "mas.yaml"}
TOKEN = re.compile(r"\$\{([A-Z][A-Z0-9_]*)\}")


def render(text: str, source: Path) -> str:
    missing = sorted({name for name in TOKEN.findall(text) if not os.environ.get(name)})
    if missing:
        sys.exit(f"{source}: missing or empty variables: {', '.join(missing)}")
    return TOKEN.sub(lambda m: os.environ[m.group(1)], text)


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit("usage: render.py <template dir> <output dir>")
    src, out = Path(sys.argv[1]), Path(sys.argv[2])
    templates = sorted(src.glob("*/*.tmpl"))
    if not templates:
        sys.exit(f"no templates in {src}")
    # render everything first: one failure writes nothing
    rendered = []
    for tmpl in templates:
        target = out / tmpl.parent.name / tmpl.stem
        if not target.parent.is_dir():
            sys.exit(f"{target.parent} is not mounted")
        rendered.append((target, render(tmpl.read_text(encoding="utf-8"), tmpl)))
    for target, content in rendered:
        fd = os.open(target, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600 if target.name in SECRET_FILES else 0o644)
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            fh.write(content)
        os.chmod(target, 0o600 if target.name in SECRET_FILES else 0o644)
        print(f"rendered {target}")


if __name__ == "__main__":
    main()
