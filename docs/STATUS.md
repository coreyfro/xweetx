# Status: read this first when you're back

*Updated by Claude while you were away (from 2026-11-07). Newest entries at the top of each section.*

## Needs you (when you have a minute; none of it is urgent)
1. **Proposal: build Sugar 0.96.3 instead of 0.94.** (Nothing is blocked while you decide.)
   * 0.96 is still Python 2 + PyGTK/GTK2 (checked: no `gi.repository` imports; the same import mix as 0.94),
     so the XO-1 footprint and all the legacy recipes are the same.
   * But 0.96 already speaks the NetworkManager 0.9+ API, and its state constants are identical to
     Sugar 0.122's, which runs on today's NetworkManager. **That removes the Wi-Fi backport** that
     0.94 needs, because 0.94 targets NetworkManager 0.8's API, which was removed in 2011.
   * Matching releases exist: `sugar v0.96.3`, `sugar-toolkit v0.96.3`, `sugar-datastore v0.96.0`.
   * Same 0.94-era dependencies: gobject, gconf, hippo-canvas, telepathy.
   * Recommendation: yes. Reply "0.96 ok" and I'll update the spec.
2. Still open from before, no rush: always reboot into Sugar, or remember the last interface?

## Done while you were away
- **Raspberry Pi 5 side of the robot client** (`tools/pi5/`, untested, no Pi here):
  - `setup-hotspot.sh`: XO-1-compatible hotspot (2.4 GHz, WPA2-CCMP, PMF off, power save off).
  - `setup-x2go-kiosk.sh`: a `robot` account, X2Go server and a 1200x900 Chromium kiosk on the
    CoderBot UI. Logins are key-only (`add-xo-key.sh`).
  - All packages confirmed in Debian 12 and 13 (Raspberry Pi OS base). The same versions are the
    targets for the XO side (WP-09): nx-libs 3.5.99.27, python-x2go 0.6.1.4, pyhoca-cli 0.6.1.3.
- **WP-04 serial broker ready for the null-modem cable** (`tools/xo_serial_broker.py` + `xo_serial_client.py`):
  - At the firmware prompt every word is checked against an allowlist, so flashing, security and
    memory-poke words can't get through even inside an expression; the M0 test commands are allowed.
  - At a Linux shell it blocks writes to the internal eMMC/NAND and firmware updates (best effort).
  - Timestamped log of everything, including refusals. Survives the cable being unplugged and replugged.
  - 9 tests (policy + end-to-end on a fake serial port) pass, plus a daemon/socket end-to-end run.
  - To start it tomorrow: `tools/xo_serial_broker.py --port /dev/ttyUSB0 --log-dir serial-logs`
- **Project pushed to GitHub:** https://github.com/coreyfro/xweetx (branch `main`). Every commit from
  now on gets pushed there.
- **WP-05 DCON driver ported to 6.18** (`package/olpc-dcon/`), for both XOs:
  - backlight `dcon-bl` (0-15, 0 = off), `monochrome` sunlight mode, DCON `sleep` via the EC;
  - same sysfs paths as the old driver (`/sys/devices/platform/dcon/...`), so OLPC tools keep working;
  - `freeze` is experimental and off by default (`enable_freeze=1`);
  - compiles cleanly for both XOs with extra warnings on, and every kernel symbol it uses
    is exported by 6.18. **Not tried on hardware yet.**
  - Added to the shared package list.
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
  - Session worker restarts keep killing background jobs (3 so far). Each time I relaunch it, and it
    picks up where it stopped. I check on it periodically.

## Queued
- WP-07 first legacy recipes (Python 2.7, GTK2)
