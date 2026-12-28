# Resilience

State: December 2026. What keeps the lab running when something hangs, fills up or restarts, and what the rollout taught.

| Problem | What handles it |
|---|---|
| An app exits | Docker restarts it (`restart: unless-stopped`) |
| An app hangs: it runs, but its health check fails | [container-heal](../platform/docker-vm/container-heal) restarts it after 10 minutes |
| An app takes too much memory | 39 apps have a limit: [memory-limits.md](memory-limits.md) |
| "too many open files" from file watchers | [`fs.inotify.max_user_instances`](../platform/docker-vm/90-inotify.conf) 1024 instead of 128 |
| The Docker VM or its tunnel is down | a second way in through its own LXC: [platform/access](../platform/access/README.md) |
| Everything at home is down | an outside check on a VPS reports it: [monitoring.md](monitoring.md) |
| Data is lost | snapshots and the nightly off-site backup: [data-protection.md](data-protection.md) |

## Restarting apps that hang

Docker marks a container "unhealthy" and then does nothing about it. One app here hung like that for 23 hours.
[container-heal](../platform/docker-vm/container-heal) is a small Python script without dependencies, run every minute by a
[systemd timer](../platform/docker-vm/container-heal.timer). The point is less the restart than the cases in which it does not restart:

- **Only listed apps** ([container-heal.conf](../platform/docker-vm/container-heal.conf)). Databases are left out, because a restart in the
  middle of a recovery makes things worse. So is the VPN container, because another container lives in its network.
- **Only after 10 minutes without a break,** and never in the first 15 minutes after a start.
- **At most 2 restarts in 6 hours per app.** After that a person has to look.
- **None while 3 or more apps are unhealthy at once.** Then the cause is shared, such as busy disks, and restarts add to it.
- The alert for unhealthy containers waits 15 minutes, so a mail only comes when the restart did not help.

It can only see apps that have a health check.

## Memory limits

The Docker VM runs about 100 containers, and most had no limit, so one faulty app could have taken the memory of all others. The values come
from 72 hours of measurements and the makers' recommendations, not from a common default. The table, and the list of what has no limit on
purpose: [memory-limits.md](memory-limits.md).

## Lessons

- **Do not restart everything at once.** Setting the limits changed 18 stacks in one merge, and about 40 apps restarted within minutes. The
  hard disks were so busy that PostgreSQL inside two all-in-one images needed longer for its crash recovery than their start scripts wait.
  Both restarted several times before they came up. No data was lost, but smaller groups would have avoided it.
- **Your own intrusion protection can lock you out.** While apps restart, open browser tabs collect error answers, and that most likely
  looked like a scan to CrowdSec. The ban hit every public site at once. Know the command to lift a ban, and have a way to the edge
  server that does not go through it: [CrowdSec](../infrastructure/security/crowdsec/README.md#day-to-day).
- **Set `memswap_limit` too.** With `mem_limit` alone, Docker allows the same amount again as swap, and a runaway app slows down the whole VM
  before it is stopped.
- **Java's virtual threads can block each other.** With 8 cores there are 8 carrier threads. If all of them wait for a lock while loading
  classes from a packed Spring Boot jar, the app stands still for good. Turning virtual threads off fixed it: no freeze in 46 test
  starts, one in 23 before.
- **Check the VPN after every change to it or to the download client:** the exit address, a forced connection past the tunnel, and a
  disconnected tunnel, each over IPv4 and IPv6. Settings that look right are not proof.
