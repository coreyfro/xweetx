# Hermes status

## Resume here

**Instruction 17 item 3b — BLOCKED on two owner decisions; escalation is this file (Signal channel down — see For the owner item 3). 2026-12-08 ~21:30 UTC.**
- **Attempt 14 build RUNNING**: smarty tmux `modern14` (started 21:05 UTC), `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`, log `~/Build/Apps/build-logs/xo1-modern14.log`; repo mirrored to 435b443 first (rule 3). FRESH was forced: the iopl fragment (435b443) changes the config, so build.sh's drift guard refuses any incremental build. Consequence: attempt 13's rootfs.tar was wiped (decision 2 below).
- **.152**: identity OK, lock free, chroot unmounted, 0 procs, X not running, no `/etc/X11/xorg.conf.d/` (10-fbdev.conf to be created on the host per Instruction 18 before any X start). Clean; nothing of mine left running.
- **USB drive /dev/sda (XOSUGAR): journal corrupt** — `JBD2: journal checksum error`, `e2fsck -fn` cannot proceed; all data reads fine `ro,norecovery`; no media errors in dmesg. Trees on it: classic (intact) + modern = attempt 12 (stale, no xml). **Classic tree backed up**: smarty `~/Build/Personal/usb-backup/trees-classic-2026-12-08.tar` sha256 `f4a4495d70971bfec0ca455fa2b183d404a998130cdb19f7bf210e02657eb652` (5244 entries) — the only off-drive copy; no classic rootfs.tar exists anywhere.
- **Attempt 13 rootfs.tar (`3e10be8a…190`) gone** (FRESH wipe; no copies on smarty or the Pi). The "before" numbers need a rebuild from ba51a73 (ancestor of HEAD; verified: no asyncio patch dir, no IOPL in linux.fragment; plus the current build.sh, sha256-identical to what built attempt 13) or an architect ruling.
- While waiting: the build runs; no other work is unblocked (.152 needs the drive decision; item 4 waits per the work order).
- **Prep done** (no blockers touched): 3b/3d runbook `reports/instr17-item3b-runbook.md` (X start via S40xorg, fbdev conf command, load/measure/stop commands, lock plan, traps); attempt-13 rebuild worktree ready on smarty (`~/Build/Personal/xweetx-a13` = ba51a73 + current build.sh, verified faithful); classic tree backed up; buildroot tree audited — all working-tree deltas are the recorded `patches/buildroot/` 0001+0002 (plus two inert artifacts: top-level COPYING deleted, stray `libwnck-43.0/COPYING` — noted, untouched, tree in use). Hello-window probes gone from the drive but the script is checked in (`reports/baseline-raw/hello-window-breakdown.py`). New-card factor for 3d: S90xweetx-session starts card-side Sugar at boot (baseline card predated it) — kill via `S90xweetx-session stop` after each reboot, no card writes.

## For the owner

**Three items need you — Signal is down (item 3), so this file is the channel.**

**1. The USB chroot drive (/dev/sda, label XOSUGAR) has a corrupt journal; it will not mount writable.**
`dmesg`: `JBD2: journal checksum error` + `EXT4-fs (sda): Could not load journal inode`; `e2fsck -fn`:
"Journal superblock is corrupt … Cannot proceed". All file data reads fine (`ro,norecovery` works; the classic
tree listed and tarred cleanly, TAR exit 0) and **dmesg shows no USB/media errors** — this looks like power loss
with the drive mounted (the ~17:00 UTC card swap), not a dying stick. Options:
- **A (recommended): `e2fsck -fy /dev/sda`** — repairs/recreates the journal, keeps both trees, ~1 minute.
  I need your OK: writing to a USB drive needs your confirmation of the device (rule).
- **B: reformat the drive** (`xo-sugar-chroot prepare /dev/sda --yes-erase-DEV`) — clean slate, but destroys
  trees/classic (backed up to smarty first — `trees-classic-2026-12-08.tar`, sha256 `f4a4495d…652`), trees/modern
  (attempt 12, stale anyway), `keep/` and the attempt10/11 tars.

**2. Attempt 13's rootfs.tar — the "before" artifact for the asyncio A/B — was wiped by my FRESH=1 build.**
Instruction 18 item 1 planned an incremental build (python-gobject-dirclean, no FRESH) so attempt 13 would
survive to be measured. But 435b443 (the iopl fragment) landed after that text and changes the kernel config, so
build.sh's drift guard now refuses any non-FRESH build; FRESH=1 was the only way through the guard. (The attempt's
own kernel is never used on .152 — the chroot runs the card's kernel — so the measurement itself is unaffected.)
FRESH deletes `output/xo1-modern` wholesale, and attempt 13's `rootfs.tar` (`3e10be8a…190`, check-elf PASS,
import probe OK, built 16:36 UTC) had no copies anywhere (checked smarty + Pi). Instruction 17 3b's "before"
numbers (home view, M2b, hello-window, LD_DEBUG) need that tree. Options:
- **A: rebuild attempt 13** from commit ba51a73 (its exact tree — verified no asyncio patch, no IOPL — plus the
  current build.sh), after attempt 14 finishes: one more full build (~1–1.5 h), save attempt 14's tar aside,
  load 13 → measure before → reload 14 → measure after. Complete, honest A/B.
- **B: rule the existing data the "before"** — `reports/apps-import-cost-2026-12-08.md` has the 1.77 s asyncio
  cost measured on the XO with the same unpatched python-gobject, and STATUS.md carries the 5.9 s hello-window
  figure from 2026-12-07; I then measure attempt 14 only. Faster, but the home-view/M2b "before" side stays
  unmeasured.
- **C: your alternative.**

Attempt 14 is building now either way (tmux `modern14`, log `~/Build/Apps/build-logs/xo1-modern14.log`).

**3. The Signal escalation channel is down: the signal-cli account is not registered.** I tried to send this to
Minions; the daemon exits with `User +165****7820 is not registered` (it had been crash-looping since Dec 7,
restart counter 64 — pre-existing). Re-registration needs your phone (a code I must never touch), so this status
file is the escalation. Service left stopped; say the word and I will start it again once you have re-registered.

## History — the card re-image and the flash steps (completed 2026-12-08; kept verbatim per Instruction 17)

**DONE 2026-12-08 ~17:30 UTC (owner): the card is back.** A **new** card, made by hand on smarty
(`docs/SDCARD-BY-HAND.md`), boots .152: `6.18.66-olpcmodern`, `/etc/passwd` 644 with `olpc` and `avahi`, new
host key `SHA256:PQv6xt1H…umSfY`, root login by key (smarty's). XO-4 partition empty, `/home` fresh. The **old
card is untouched** (old system, trial kernels): keep it as the fallback. The steps below are history.

**Classic rebuild DONE — all Instruction 15 checks PASS.** Full detail: `reports/xo1-classic-rebuild-2026-12-08.md`.
- **XO-1 rootfs to flash:** smarty `~/Build/Personal/buildroot/output/xo1-classic/images/rootfs.ext2`
  - sha256 `82238b648fecabc75603eee17d3a2235070cd6a881e6d89f07d3c3ffbec2e3a9` (181 MB on disk)
  - **Not to the whole card**: see "How to flash it" below.
- **⚠️ Confirm the artifact before dd.** The card is a *combined dual-XO image* (`genimage-sd.cfg`: boot + xo1-root + xo4-root + home), assembled by `scripts/mk-sdimage.sh` from xo1 **and** xo4. This build is xo1-only and there is **no xo4 tree** on smarty, so **no combined `olpc-modern-sd.img` was produced** — a full-card reimage needs an xo4 build + `mk-sdimage.sh` first. `rootfs.ext2` alone is correct only for the card's xo1-root partition.
- **No `rootfs.tar`** (classic defconfig leaves `BR2_TARGET_ROOTFS_TAR` off); only the `xo-sugar-chroot` USB-tree reload needs it.
- Checks: kernel **6.18.66** + ADM8513 Pegasus patch in source ✓ · `olpc`+`avahi` in image `/etc/passwd` mode **644** ✓ · check-elf strict **PASS** (467 ELF) ✓.

**How to flash it: onto partition 2 of the card, NOT the whole card** (architect, 2026-12-08 13:50 UTC).
`rootfs.ext2` is a filesystem image, not a card image: a dd onto `/dev/<DEVICE>` would overwrite the partition
table, the boot partition (kernels, `olpc.fth`), the XO-4 root and `/home`. The kernel must change too: the new
root has modules for 6.18.66 only. On the Pi, card in the reader:

1. Fetch and check: `rsync -S smarty:Build/Personal/buildroot/output/xo1-classic/images/{rootfs.ext2,bzImage} ~/Build/Personal/sdimage/`
   then `cd ~/Build/Personal/sdimage && sha256sum rootfs.ext2 bzImage` must give `82238b64…e3a9` and `d364ad5a…54eb`.
2. Find the card: `lsblk -o NAME,SIZE,LABEL,PARTUUID`: the device whose partitions are `4f4c5043-01` (XOBOOT) to
   `-04`. Partition 2 (`4f4c5043-02`, label xo1-root) is the target. Unmount any of its partitions the desktop mounted.
3. Size check: `stat -c %s rootfs.ext2` must be ≤ `sudo blockdev --getsize64 /dev/<DEVICE>2` (both 1536 MiB
   if the card was made since 2026-11-12). If partition 2 is smaller, stop: don't dd.
4. Root: `sudo dd if=rootfs.ext2 of=/dev/<DEVICE>2 bs=4M conv=fsync status=progress`, then
   `sudo e2fsck -f /dev/<DEVICE>2`.
5. Kernel (the files live in a `boot` folder on XOBOOT): `sudo mount /dev/<DEVICE>1 /mnt && sudo cp /mnt/boot/bzimage.xo1 /mnt/boot/kprev.xo1 && for f in bzimage.xo1 bzalt.xo1 k618.xo1; do sudo cp bzImage /mnt/boot/$f; done && sha256sum /mnt/boot/bzimage.xo1 && sudo umount /mnt`
   (`kprev.xo1` keeps the old kernel; the XO-4 files and `olpc.fth` stay as they are.)

A whole new card (`olpc-modern-sd.img`) needs an XO-4 build plus `scripts/mk-sdimage.sh`; that isn't built. **On a blank
card, partition it by hand first: `docs/SDCARD-BY-HAND.md`** (the owner is using a new card, 2026-12-08).

## Apps lane (merged from HERMES-STATUS-apps.md — Instruction 16 item 1)

Apps' lane is this agent's now. Live state that matters: .152 (xo1-sys, BEETX XO-1) runs Sugar from a USB chroot via `xo-sugar-chroot` (tree `classic` default / `modern`); host `/etc/passwd` must be mode 644 with `olpc`+`avahi` (instr-11/12 root cause — dbus drops uids absent from host passwd); M2a cold-boot baseline in `reports/baseline-ab-xo1-2026-12-07.md`. Apps' full prior Resume-here (Instr 12 / M2a detail) is preserved in git + `reports/status-archive/`. Pointer left in the apps file.

## History (Instruction 15 and earlier)


- **STAND-DOWN + RESUME ANCHOR (2026-12-08).** Owner: moving to a **single-agent series** (to avoid lock contention) — **stand down after the in-flight Instruction 15 process + closing actions. Do NOT start the overnight queue (Q1/Q2/Q3), do NOT do 14.3, no new work.** State: Instr15 build RUNNING on smarty (tmux `xo1-classic`, log `~/Build/Personal/build-logs/xo1-classic.log`, background monitor `proc_45e372cae5cd` notifies on completion; free -g avail 10G, build capped 4G). **On build completion:** run Instr15 checks (USERS_TABLES/KERNEL_PATCH/POST_IMAGE set; kernel patches applied; `target/etc/passwd` has olpc+avahi at 644; check-elf strict PASS and strict FAILS on planted 3DNow; kernel 6.18.66; image sizes + sha256) → write `reports/xo1-classic-rebuild-2026-12-08.md` (checks, sizes vs old, build time, owner dd line — NO flashing) → push status → then STOP.
- **Instruction 15 IN PROGRESS — owner GO received (2026-12-08 ~09:31 UTC). smarty confirmed fine; capped build launched.**
  **Config built + verified on smarty** (fresh `output/xo1-classic`): `xo1_defconfig` + classic line `BR2_PACKAGE_SUGAR=y` + `BR2_PACKAGE_XAPP_XWD=y`, `BR2_JLEVEL=4` set in `.config` (not env), `olddefconfig` clean. Verified: kernel `6.18.66` (`BR2_LINUX_KERNEL_CUSTOM_VERSION_VALUE="6.18.66"`), `BR2_EXTERNAL_OLPC_MODERN_PATH=/home/redacted/Build/Personal/xweetx`, and `BR2_ROOTFS_USERS_TABLES` / `BR2_LINUX_KERNEL_PATCH` / `BR2_ROOTFS_POST_IMAGE_SCRIPT` all set — the fresh build fixes exactly the drift the Pi's stale `.config` had. Exactly one `XAPP_XWD=y` + one `SUGAR=y`, no duplicates (the "reassigning" warning was olddefconfig canonicalizing the appended lines).
  **Build launched** in tmux `xo1-classic`: `systemd-run --user --scope -p MemoryMax=4G -p MemorySwapMax=0 nice -n 19 make O=output/xo1-classic`, `BR2_DL_DIR=~/Build/dl`, log `~/Build/Personal/build-logs/xo1-classic.log`. Running (host-tools stage). `free -g` = 11 GB avail at launch (≥10 gate). Mirrored xweetx first (rule 3); smarty buildroot confirmed patched (0001/0002). Monitoring to completion, then Instr15 checks + `reports/xo1-classic-rebuild-2026-12-08.md`.
  **(Prior HOLD resolved** — owner confirmed smarty fine; the ~6 h power gap + `llama-portfolio` crash-loop were pre-existing and not build-related; see block below.**)**
- **Instruction 15 HOLD — smarty post-crash forensics (2026-12-08 09:20 UTC). Verdict: my build did NOT cause the downtime; the downtime cause is unexplained, so I am NOT restarting the build — owner decides.**
  **My Instruction 15 build never ran.** smarty: `~/Build/Personal/buildroot/output/` does not exist, `build-logs/` is empty, no `xo1-classic` anywhere, and no make/gcc/buildroot process is running. smarty was unreachable (ARP incomplete, "No route to host") when I last checked, so per the rules I stopped and reported instead of starting it. (Apps' lane separately has its own `xo1-modern` build, last log Dec 7 08:18 — apps' work, not mine.)
  **What the previous boot (`journalctl -b -1`) shows:** NO OOM kills, NO thermal events, NO amdgpu/GPU errors — the only "amdgpu" lines are routine `screen-control.sh` backlight updates. The sole recurring failure is **`llama-portfolio.service` crash-looping with restart counter 57,781**: `llama-server: error while loading shared libraries: libomp.so`, and its `--model` path points into `models-deactivated/` (exit 127). That is a **pre-existing smarty inference-service misconfiguration, unrelated to any build** — I did not touch it.
  **The downtime:** previous boot ended abruptly **Mon 2026-12-07 18:53:36 PST**; current boot began **Tue 2026-12-08 01:00:09 PST** — a ~6 h gap with no shutdown/reboot message, i.e. smarty lost power / was off, not a hang under build load. **Why it was off for 6 h is not determinable from the journal → cause unclear → holding.**
  **smarty now:** up; `gufo` (the real model server) running healthy (96% CPU, 26% mem); `free -g` = **15 GB available** (≥10 gate passes); the broken llama-portfolio.service is still auto-restart-looping. No build running.
  **Decision:** the build clearly wasn't the cause and free -g passes, but the downtime cause is unexplained and this is the owner's inference box — so I am not restarting unilaterally. **Awaiting owner go-ahead** (or a word on why smarty was off). On go I run: rsync mirror → fresh `output/xo1-classic` → `xo1_defconfig` + `BR2_PACKAGE_SUGAR=y` + `BR2_PACKAGE_XAPP_XWD=y` + `BR2_JLEVEL=4` → `olddefconfig` → capped tmux build (`MemoryMax=4G`, `BR2_DL_DIR=~/Build/dl`).
  **14.3 still queued** (apps holds the card lock; script `3fc12c12…` ready with the chmod-644 fix).
- **Instruction 13 step 1 DONE + M2A STAND-DOWN (2026-12-08 ~00:15 UTC).**
  **600 answer: `image: 644; cause: pre-existing on this card (older image) — not the current image, not my bisect.`**
  Evidence: `rootfs.tar` (2026-12-06 21:28) ships `./etc/passwd`+`./etc/group` at 644, shadow at 600 (correct);
  my instr-11 bisect only used `cp`/`>>` on `/etc/passwd` — both verified to preserve the destination's mode
  (test: cp from a 600 src onto a 644 dst stays 644), so the bisect cannot have set 600. The card predates the
  644 image; a fresh flash yields 644.
  **M2a: stood down per owner (Option 1)** — apps' M2a is the real one (runs 1+2 pushed consistent, run 3 was
  apps' at hand-off; card was under apps' lock with MC5+avahi+salut up). I did not touch the lock or the card.
  **Side finding (feeds Instruction 14.2):** `configs/xo1_defconfig:40` sets `BR2_ROOTFS_USERS_TABLES` but the
  built `output/xo1/.config` has it `""` — the Pi's classic build does not follow the defconfig; full drift
  report in progress.
- **Instruction 12 DONE (2026-12-07 ~21:12 UTC). SALUT IS CONNECTED — IM path works end to end.**
  Report: `reports/instr12-salut-connected-2026-12-07.md`; evidence `reports/mc-salut-connected-2026-12-07.log`
  (last avahi error line 441 @21:00:40 pre-fix; `on_connection_ready: connection is ready` line 523 @21:04:45);
  screenshot `reports/sugar-salut-connected-2026-12-07.png`. **C.2 met:** connection name
  `org.freedesktop.Telepathy.Connection.salut.local_xmpp.c7fd34d2` on session bus, telepathy-salut pid 1696
  steady >6 min, ContactList subscribe+publish handled by Client.Sugar, zero invalidations post-fix.
  Account ConnectionStatus reads 0 = Salut link-local has no peer on the link yet (expected; need a 2nd
  Salut peer for a Neighborhood ring). **TRUE ROOT CAUSE found beyond instr-11:** host `/etc/passwd` was
  mode **600**; the dbus daemon (runs as user `dbus` via `<user>dbus</user>`) cannot read a 600 passwd, so
  it silently drops ALL non-root/non-dbus connections. ab4ef28 appends `olpc` but does NOT chmod — I applied
  `chmod 644 /etc/passwd /etc/group` + dbus restart → olpc connects, Salut up. **Architect action items:**
  (1) confirm current images ship host passwd at 644 (this card's was 600); (2) add `chmod 644` to ab4ef28
  after the olpc append so the fix is self-contained on pre-fix cards. Machine: passwd 644 + olpc present,
  dbus healthy, Sugar RUNNING (9 procs), **lock held by apps** (left as-is), salut 1696 connected.
- **Instruction 11 bisect DONE (2026-12-07 ~20:40 UTC). ROOT CAUSE FOUND — report filed:**
  `reports/instr11-system-bus-2026-12-07.md`. **The system bus refuses any uid with no HOST
  /etc/passwd entry.** olpc(1000) exists only in the chroot; the BEETX host rootfs has no olpc (and
  no avahi) account. telepathy-salut runs as olpc -> EXTERNAL auth can't resolve uid 1000 -> connection
  dropped -> AVAHI_ERR_DBUS_ERROR -> Salut NetworkError. Chroot is innocent (root-in-chroot works;
  every host-passwd uid works on host AND chroot; only uid 1000 fails). **Proposed fix (NOT applied,
  awaiting architect): add olpc(1000)+avahi system accounts to the BEETX host rootfs.** CAVEAT: dbus
  caches uid->name — verify any fix after a dbus restart/reboot, not just by re-adding to passwd.
  Machine state: host passwd/group reverted clean; dbus restarted during bisect (pid 19096, runtime
  change, resets on reboot, root bus healthy); lock taken+released (free); NO image change made.
- **Instruction 9 steps 1-2 DONE (2026-12-07 ~17:10 UTC). Hypothesis OVERTURNED — report filed:**
  `reports/instr9-mc-connect-2026-12-07.md` + evidence log `reports/mc-debug-2026-12-07.log` (665 lines).
- **Finding:** MC5 *does* autoconnect salut/local_xmpp/account0 (Enabled=true, Valid=true,
  ConnectAutomatically=true, no password; ValidAccounts=[account0], InvalidAccounts=[]). The connection
  dies at `Calling Connect()` -> "Unable to initialize the avahi client: Failed to create avahi client:
  An unexpected D-Bus error occurred" (AVAHI_ERR_DBUS_ERROR=-22) -> NetworkError -> backoff retries
  3/9/27/81/243/729/1800s, forever. Root cause pinned: **olpc cannot register on the SYSTEM D-Bus**
  (dbus-send --system as olpc: "Failed to register on connection ... Did not receive a reply", even with
  explicit --bus path; root works on the same socket; olpc's SESSION bus works fine). avahi-daemon itself
  is healthy (org.freedesktop.Avahi on system bus, policy allows anyone, socket 777). Profile untouched.
- **WAITING ON ARCHITECT** for the fix direction (Rule 12): why olpc's system-bus registration fails
  despite `<allow user="*"/>` + EXTERNAL auth. Candidates in the report (strace the handshake, dbus-daemon
  log level, image D-Bus config). Do NOT start fixing unilaterally.
- **Step 3 (M2a, 3 cold boots) deliberately NOT started yet** — flagged to owner alongside the finding;
  protocol notes below still apply (BASELINE.md §3; confirm reboot path first; required procs MC5+avahi;
  Salut connection will read "no" per boot = known open item, not a fail).
- Machine state after step 1: Sugar STOPPED (`xo-sugar-chroot stop`, 0 processes), lock FREE, classic tree
  still mounted. Diagnostic edits live in the tree and reset on next `load`: AccountManager.service Exec
  wrapped -> /tmp/mc5-debug (backup .orig), plus /tmp/mc.log, /tmp/mc-stderr.log, /tmp/mcquery.sh.
- Instruction 10 step 1 was DONE earlier (orphans had self-exited; status showed 0 processes).
- Step 4 (WP-17 recon) DONE -> reports/wp17-recon-2026-12-07.md + tools/scan-3dnow-draft.sh (4c79914).

## Instruction 9 prep notes (desk, done while locked out)

- STEP 1 wrapper target: the MC daemon is launched by **AccountManager.service**
  (`Exec=/usr/libexec/mission-control-5`), NOT MissionControl5.service (that one only runs
  `mc-wait-for-name --activate …` -> StartServiceByName, and D-Bus activation gives the spawned service a
  CLEAN env, so env vars set there never reach the daemon). So the wrapper goes on AccountManager.service —
  the same "wrap the Exec that launches the daemon" shape as Salut's file. MC honors MC_DEBUG
  (mcd-debug.c:133) and MC_LOGFILE (:166, tp_debug_divert_messages). /bin/sh = busybox in the tree; the
  chroot /tmp is a real dir (not tmpfs), so /tmp/mc.log persists at /mnt/xosugar/tmp/mc.log on the card.
  Planned edit: `Exec=/bin/sh -c 'MC_DEBUG=all MC_LOGFILE=/tmp/mc.log G_MESSAGES_DEBUG=all exec
  /usr/libexec/mission-control-5'`. The architect named MissionControl5.service; I will flag the
  AccountManager nuance in the step-2 report (tree-only diagnostic edit; next `load` resets it).
- STEP 3: M2a protocol = docs/BASELINE.md §3; tools/xo-bench.sh exists. Cold boot = power-on / Esc /
  `boot sd:\boot\olpc.fth` (history line 187) — may need the owner, OR a remote `reboot` if .152's firmware
  auto-boots the card. Confirm the reboot path before rebooting (a failed reboot strands the XO). Record
  Salut "connection: yes/no" per boot; required procs = MC5 + avahi only.

## Instruction 8 — evidence (superseded by Instruction 9)

- Archived in reports/status-archive/systems-2026-12-07.md. Recovery: git pull clean (f9cf93a); step-1 checks
  re-verified (patch applied, build exit 0, tar sha d0c53672…, check-elf PASS 467 ELF/0 SSE). C.2 FAIL
  diagnosed (telepathy-glib run.c DIE_TIME 5000) in reports/instr8-c2-salut-die-timer-2026-12-07.md.