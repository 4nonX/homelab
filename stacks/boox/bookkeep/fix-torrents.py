#!/usr/bin/env python3
"""Corrects bugs in BookKeep 1.6.2 that keep every torrent download from reaching Grimmory. Runs before BookKeep starts.

1. Prowlarr names a hit's link "magnetUrl" when the source only has magnet links; BookKeep only reads "downloadUrl".
2. Prowlarr's link can lead to a magnet link; BookKeep expects a .torrent file behind it.
3. qBittorrent 5.2 and newer no longer answers "Ok." when a torrent was added.
4. qBittorrent 5 says "stopped" instead of "paused", so a download that stops at its share limit never counts as done.
5. Some sources drop the dash between title and author, so titles of one or two words never match.
6. BookKeep runs as root, so Grimmory (user 1000) can't move the copied files out of its bookdrop folder.
7. Without a torrent's hash, BookKeep takes any torrent with its own tag and can import the wrong book. Such a hit is
   refused before it is added, and the download shows as failed.

Every replacement needs the exact original text. After an update that changes it, that one is skipped with a line in the
log, and BookKeep starts with its own code.
"""

from pathlib import Path

DOWNLOADS = Path("/app/backend/app/downloads")

FIXES = [
    (
        "prowlarr/source.py",
        'url = result.get("downloadUrl", "")',
        'url = result.get("downloadUrl") or result.get("magnetUrl") or ""',
    ),
    (
        "prowlarr/source.py",
        'download_url = prowlarr_result.get("downloadUrl", "")',
        'download_url = prowlarr_result.get("downloadUrl") or prowlarr_result.get("magnetUrl") or ""',
    ),
    (
        "clients/qbittorrent.py",
        """        # --- Phase 1: Extract hash BEFORE adding ---
""",
        """        if url and not magnet:
            # Prowlarr answers with a redirect to the magnet link when the source has no .torrent file
            try:
                target = requests.get(url, timeout=60, allow_redirects=False, stream=True)
                location = target.headers.get("Location", "")
                target.close()
                if location.startswith("magnet:"):
                    magnet = location
            except requests.RequestException as e:
                logger.warning("qbittorrent_redirect_check_failed", error=type(e).__name__)

        # --- Phase 1: Extract hash BEFORE adding ---
""",
    ),
    (
        "clients/qbittorrent.py",
        "        # --- Phase 2: Add torrent to qBittorrent ---\n",
        """        if not info_hash:
            logger.error("qbittorrent_refused_without_hash")
            return None

        # --- Phase 2: Add torrent to qBittorrent ---
""",
    ),
    (
        "clients/qbittorrent.py",
        '            if result != "Ok.":\n',
        """            # 5.2 and newer: counts of added, pending and failed torrents
            accepted = result == "Ok." or (
                hasattr(result, "get")
                and (result.get("success_count", 0) + result.get("pending_count", 0)) > 0
            )
            if not accepted:
""",
    ),
    (
        "clients/qbittorrent.py",
        '            "pausedUP": DownloadState.PAUSED,\n',
        """            "pausedUP": DownloadState.PAUSED,
            "stoppedDL": DownloadState.PAUSED,
            "stoppedUP": DownloadState.SEEDING,
            "forcedMetaDL": DownloadState.DOWNLOADING,
""",
    ),
    (
        "prowlarr/utils.py",
        "    # Remove file extensions\n    normalized = re.sub(",
        """    # Three or more spaces are a dropped dash between title and author
    title = re.sub(r"\\s{3,}", " - ", title)

    # Remove file extensions
    normalized = re.sub(""",
    ),
    (
        "orchestrator.py",
        "            # Mark import as successful\n",
        """            # Give the copy to the owner of the destination folder
            owner = os.stat(dest_base)
            for item in [dest_path, *dest_path.rglob("*")]:
                os.chown(item, owner.st_uid, owner.st_gid)

            # Mark import as successful
""",
    ),
]


def main() -> None:
    for name, old, new in FIXES:
        path = DOWNLOADS / name
        label = f"{name}: {old.strip().splitlines()[0]}"
        try:
            text = path.read_text(encoding="utf-8")
            if new in text:
                continue
            if text.count(old) != 1:
                print(f"fix-torrents: skipped, text changed in this version ({label})", flush=True)
                continue
            path.write_text(text.replace(old, new), encoding="utf-8")
            print(f"fix-torrents: applied ({label})", flush=True)
        except OSError as error:
            print(f"fix-torrents: skipped, {error} ({label})", flush=True)


if __name__ == "__main__":
    main()
