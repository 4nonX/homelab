# Memory limits

The Docker VM has 22 GB of memory for about 100 containers. A limit stops one faulty app from taking the memory of all
the others. It is a safety net, not a diet: every value lies well above what the app has needed so far.

## Rules

- **Value:** the larger of the maker's recommendation and about twice the measured peak (memory plus swap). Peaks are from
  Grafana, 72 hours up to 2026-12-28. Rare heavy work (large imports, long scans) may not have happened in that time.
- **`memswap_limit`** is always the limit plus 512 MB. Without it Docker allows as much swap again as the limit, and a
  runaway app would first fill the swap file and slow everything down instead of being stopped.
- **At the limit** the kernel ends the largest process in that container. If that is the main process, Docker restarts the
  container. Grafana mails "Process killed for lack of memory". Then the value is too low and gets raised.
- **Java, Node and .NET** size their own memory from the limit (Java: `MaxRAMPercentage`, Node: about half, .NET: three
  quarters). Without a limit they count with the whole VM.

Active since December 2026. How the rollout went: [resilience.md](resilience.md). Grafana and nextExplorer are in the table, but their
stacks are not mirrored in this repository yet.

## With a limit

Peak = highest working memory / highest swap, in MB.

| App | Peak | Limit | Why this value |
|---|---|---|---|
| nextcloud | 562 / 71 | 6 GB | Nextcloud recommends 512 MB per process, and `PHP_MEMORY_LIMIT` allows 2 GB for one request: room for three such requests at once. At the limit only the largest request ends, Apache keeps running (tested) |
| nextcloud-cron | 161 / 0 | 2 GB | runs one background job at a time |
| euro-office | 840 / 1114 | 4 GB | maker's minimum: 4 GB |
| immich-server | 557 / 129 | 3 GB | videos and previews during imports |
| immich-machine-learning | 1080 / 111 | 3 GB | loads several models at once during imports; Immich asks for 6 GB for everything together |
| emby | 798 / 596 | 4 GB | users report 8 GB and more until a restart; room for transcoding |
| flaresolverr | 1818 / 129 | 2.5 GB | starts a whole Chrome per request |
| qbittorrent | 69 / 17 | 2 GB | libtorrent 2 maps files into memory, large downloads otherwise fill the cache of the whole VM |
| lidarr | 658 / 36 | 1.5 GB | .NET, see above |
| sonarr, radarr, prowlarr | 318 / 50 | 1 GB | .NET, see above |
| bazarr, maintainerr, seerr | 243 / 108 | 1 GB | twice the peak or more |
| recyclarr | 179 / 122 | 512 MB | short nightly job |
| grimmory | 1040 / 22 | 2 GB | Java may use 60 %: 1.2 GB now, before that 11 GB |
| readmeabook | 584 / 187 | 1.5 GB | twice the peak |
| audiobookshelf | 211 / 44 | 1.5 GB | joins audio files with ffmpeg |
| bookkeep | 258 / 70 | 1 GB | three times the peak |
| authentik server | 548 / 170 | 2 GB | maker's requirement for the whole installation: 2 GB; every sign-in depends on it, so generous |
| authentik worker | 187 / 50 | 1.5 GB | as above |
| paperless webserver | 434 / 214 | 3 GB | text recognition of large scans |
| tika | 29 / 176 | 2 GB | Java uses a quarter: 512 MB for documents. 1 GB would leave only 256 MB |
| gotenberg | 13 / 0 | 1.5 GB | maker: at least 512 MB, 1 GB recommended; idle until used |
| affine | 271 / 45 | 3 GB | maker: 2 GB, 4 GB with very long documents; merging one can take 1 GB |
| sure web, worker | 429 / 323 | 1.5 GB each | Rails; Sidekiq's guide calls 1 to 2 GB not unusual |
| netbox | 527 / 267 | 1.5 GB | one worker since 2026-12-26 |
| netbox-worker | 145 / 244 | 1 GB | imports |
| synapse | 140 / 82 | 2 GB | joining large rooms needs much more for a short time |
| forgejo | 229 / 13 | 2 GB | git repacks large repositories in memory |
| pinchflat | 101 / 172 | 2 GB | yt-dlp and ffmpeg |
| navidrome, swingmusic | 252 / 95 | 1 GB | library scans |
| linkding | 178 / 204 | 1 GB | twice the peak |
| nextexplorer | 93 / 36 | 1 GB | previews |
| stremio, stremio-server | 24 / 43 | 1.5 GB each | transcoding, hardly used so far |
| grafana | 722 / 4 | 1 GB | was 768 MB and close to it |

`calendar`, `homepage`, VictoriaMetrics, VictoriaLogs and the collectors had limits before and keep them.

## Without a limit, on purpose

- **All databases (PostgreSQL, MariaDB).** If the kernel ends one of their processes, the database drops every connection and
  goes through crash recovery. Immich asks for at least 2 GB for its database if limits are used; it peaks at 162 MB.
- **Redis, Valkey.** They hold up to 23 MB, and Nextcloud's Redis already limits itself (`--maxmemory 512mb`).
- **The way in from outside:** newt, Traefik, Tailscale. If one of them is stopped, the server can't be reached.
- **protonvpn.** qBittorrent runs in its network; a restart cuts that off.
- **Passwords:** Vaultwarden, Psono. Small, steady, and needed when something else is broken.
- **Calls:** LiveKit and the signaling server. Small, and an end would drop calls.
- **The mail VM.** Three apps on a VM of their own; Stalwart peaks at 281 MB.
- **Everything small and steady,** with a peak under about 250 MB together with swap and no heavy work.

## Sources

[Docker](https://docs.docker.com/engine/containers/resource_constraints/),
[Nextcloud](https://docs.nextcloud.com/server/stable/admin_manual/installation/system_requirements.html),
[Euro-Office](https://docs.nextcloud.com/server/stable/admin_manual/office/euro-office/installation.html),
[Immich](https://docs.immich.app/docs/install/requirements),
[authentik](https://docs.goauthentik.io/install-config/install/Docker-compose/),
[AFFiNE](https://docs.affine.pro/self-host-affine/install/requirements),
[Gotenberg](https://gotenberg.dev/docs/getting-started/installation),
[Tika](https://tika.apache.org/docs/4.0.x/pipes/cpu-sizing.html),
[Sidekiq](https://sidekiq.org/wiki/Memory),
[Emby forum](https://emby.media/community/topic/141305-emby-memory-usage-is-too-high-under-docker),
[qBittorrent](https://ryansouthgate.com/fixing-qbitorrent-in-docker-oom/).
For the other apps no figure from the maker was found; their value rests on the measurement.
