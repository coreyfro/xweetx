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
- **XO-1 image boot-tested in QEMU** (`scripts/qemu-test-xo1.sh`): real root filesystem, test-only kernel,
  SSE-less `pentium2` CPU, 256 MB. **Found and fixed 4 bugs that would have hit the real XO-1:**
  1. **udev failed with ENOSYS:** the lean (allnoconfig) kernel dropped the 32-bit-time syscalls,
     which musl still uses. Fixed with `CONFIG_COMPAT_32BIT_TIME=y` and verified in QEMU (0 errors).
  2. **zram swap never started:** BusyBox `swapon` has no `-p`. The script now falls back.
  3. **`/boot` and `/home` would not mount:** BusyBox `mount` can't resolve `LABEL=`. Now uses util-linux `mount`.
  4. **iwd and NetworkManager both started** and would fight over the Wi-Fi. iwd is no longer started at boot.
  * After fix 1: every service starts (udev, D-Bus, NetworkManager, Xorg, dropbear) with no illegal
    instructions on an SSE-less CPU. Fixes 2-4 take effect at the next image build.
  * Note: QEMU's `pentium` model lacks CMOV, which the real Geode LX has (kernel `X86_CMOV` includes
    `MGEODE_LX`). Use `pentium2`, as the script does.
- **XO-1 image built** (2026-11-07 15:24 UTC): `bzImage` 5.2 MB (6.18.60, lean config), `rootfs.ext4` 1.5 GB,
  Libertas Wi-Fi firmware, `olpc_dcon.ko`. Base system only, no Sugar yet. Not booted on hardware yet.
  - **No-SSE check passed:** all 236 ELF files were disassembled. The only SSE code is in libgcc's
    `_Float16`/`bfloat16` helpers, and no binary on the image imports them. So nothing on the XO-1 image
    should hit an illegal instruction on the SSE-less Geode.
- **Python 2.7.18 (host) builds and runs** with GCC 13 (`hashlib` md5 and `zlib` OK). GTK2 2.24.33 and GConf 3.2.6
  recipes revived and resolving in Buildroot 2026.02 (renamed or rewired around three 2026 legacy markers).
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
  - XO-1 done; **XO-4 build started 15:24 UTC**.
  - **Lesson: this cloud container pauses while the session is idle**, and worker restarts kill background
    jobs (4 so far). The XO-1 build sat dead from about 05:00 to 15:21. Long builds belong on the Strix Halo
    (Hermes), as planned. This container is for development and checks.
  - Disk: one build is about 14 GB. `build-both.sh` now deletes each board's intermediate `build/` directory
    after success, keeping `images/` and `host/`.

## Queued
- WP-07 first legacy recipes (Python 2.7, GTK2)
