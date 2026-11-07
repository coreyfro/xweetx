# Status: read this first when you're back

*Updated by Claude while you were away (from 2026-11-07). Newest entries at the top of each section.*

## Needs you (when you have a minute; none of it is urgent)
1. **Create an empty GitHub repo and send me `owner/repo`.** This project exists only inside the cloud
   container, which can be reclaimed while the session is idle. Nothing is safe until it's pushed.
2. Still open from before, no rush: always reboot into Sugar, or remember the last interface?

## Done while you were away
- **WP-12 activity interface spec v0.1** (`docs/ACTIVITY-INTERFACE.md`), extracted from the
  Sugar 0.94 and 0.122 sources. Findings:
  - 0.122 is a strict superset of 0.94, so one core can serve old and new activities.
  - The Journal on-disk format (layout v6) is unchanged, so a shared `/home` works across versions.
  - **New blocker found:** upstream Sugar 0.94 uses NetworkManager 0.8's API, which was removed in 2011.
    Its Wi-Fi code must be backported from Sugar 0.96 or later. Added to WP-07.
  - Two dead dependencies for 0.94: **hippo-canvas** and **python-wnck**. Both have to be packaged from
    old sources.

## In progress
- **Buildroot builds** (`scripts/build-both.sh`): XO-1, then XO-4, then the combined SD image.
  Progress log: `/home/user/src/build-logs/progress.txt`.
  - A session worker restart killed the first run at 04:14 UTC. It was relaunched at 04:15 and
    picks up where it stopped. I check on it periodically.

## Queued
- WP-05 DCON driver port (compile-tested only, no hardware)
- WP-04 serial broker with firmware allowlist (tested against a fake serial port)
- WP-07 first legacy recipes (Python 2.7, GTK2)
