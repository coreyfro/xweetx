# Geode X / IOPL check — 2026-12-08

Instruction 18 item 4a: "look for `xf86EnableIO: failed to enable I/O ports` and
quote what you find either way." No new boot, no kernel change: the new card's
FIRST boot attempt (17:00 UTC, S40xorg, geode probe) is the geode crash log.

**The quote — it is there, verbatim:**

```
[    14.215] xf86OpenConsole: setpgid failed: Operation not permitted
[    14.215] xf86EnableIO: failed to enable I/O ports access (Function not implemented)
```

(`/var/log/Xorg.0.0.log`, line 85.) "Function not implemented" = ENOSYS: the
iopl()/ioperm() syscalls are absent from the running kernel
(CONFIG_X86_IOPL_IOPERM not set), so Xorg cannot grant the geode driver port
I/O.

## The crash sequence, in order

| Log line | What happened |
|---|---|
| 53 | `Matched geode as autoconfigured driver 0` (no xorg.conf.d on the card; geode probes first) |
| 59 | `Loading /usr/lib/xorg/modules/drivers/geode_drv.so` |
| 85 | **`xf86EnableIO: failed to enable I/O ports access (Function not implemented)`** |
| 87-89 | fallback probes: modesetting (no /dev/dri/card0), fbdev (old probe method) |
| 120-121 | `GEODE(0): Cannot read int vect` / `Unable to initialize 1NT10 support` (the architect's "harmless" int10 failure) |
| 125-128 | `Segmentation fault at address 0x0` — **immediately after the int10 message**, the architect's predicted path (LXSetupOutput -> GeodeI2CInit, inl against the CS5536 GPIO base with port I/O not enabled) |
| 130 | `Server terminated with error (1)` |

Notes:

- The fbdev fallback never gets a turn: the server dies during geode's full
  init (geode was committed as driver 0), before a fallback probe completes.
- `dmesg` has NO segfault/trap line for Xorg — consistent with the 2026-12-06
  report ("no kernel segfault line in dmesg"). Xorg's own log is the evidence.
- **/var/log on the card is a symlink to ../tmp (tmpfs)** — logs live in RAM
  and do NOT survive a reboot. Every procedure that needs a log must copy it
  off the card first (added to the 3b runbook).

## What this sets up (instruction 18 item 4)

- 4b (awaiting the owner's iopl kernel + owner step 1): start X with the geode
  driver, confirm no segfault and a `GEODE(0)` line in
  /var/log/Xorg.0.0.log (copy it off first — tmpfs).
- 4c: the fbdev conf (ad52fc4) with geode active in the kernel, then S90xweetx
  session, screenshot of the home view.
- 4d: `xo-kernel active` before and after; restore fbdev + the active kernel;
  this report gets the outcome appended.

Evidence gathered 2026-12-08 ~21:10 UTC under `xo-lock systems` (released);
read-only inspection of /var/log/Xorg.0.0.log (7716 bytes, Dec 8 17:00).

## Outcome (2026-12-10) — Instruction 35, geode trial on the iopl kernel

**Trial kernel built and booted clean.** `scripts/build-alt-kernel.sh xo1 <6.18.66 source> iopl <classic tree>` on smarty: 6.18.66 + the xo1 fragments (including `board/xo1/linux.fragment`'s `CONFIG_X86_IOPL_IOPERM=y`, confirmed in the trial `.config`). Deployed with `tools/xo-kernel-deploy.sh` (sha256 OK), one-shot trial (`XO_LOCK_AS=apps xo-kernel try iopl` + reboot) **booted**: `uname -r` = `6.18.66-olpcmodern-kiopl`; `xo-kernel ok` held off the guard. (The lock lives on the card and held across the reboot.)

**Geode still does not come up — but it fails much later than 2026-12-08, and the IOPL fix is confirmed to work.** With the card's `/etc/X11/xorg.conf.d/10-fbdev.conf` moved aside and X restarted (`S40xorg restart`), the log shows geode getting past the exact point that killed it on Dec 8:

- `Matched geode as autoconfigured driver 0` → `Loading …/geode_drv.so` → `GEODE: Driver for AMD Geode Chipsets` — and **no** `xf86EnableIO … Function not implemented` this time (the IOPL syscall fix worked)
- geode was **committed**: EXA loaded (`libexa.so`), modesetting and fbdev **unloaded**
- then a new fatal error:

```
[  181.312] (EE) GEODE(0): Failed to open /dev/mem: No such file or directory
[  181.313] (EE) Fatal server error:
[  181.313] (EE) AddScreen/ScreenInit failed for driver 0
[  181.344] (EE) Server terminated with error (1). Closing log file.
```

**Root cause:** the trial kernel is `allnoconfig` + fragments, and that config has **`# CONFIG_DEVMEM is not set`** — so devtmpfs (mounted on /dev) never creates `/dev/mem`, and geode's ScreenInit cannot open it. fbdev does not need `/dev/mem`, which is why fbdev keeps working. `CONFIG_X86_IOPL_IOPERM=y` is present; `CONFIG_DEVMEM` is the missing piece.

**No A/B, no home-view screenshot:** geode never reached a running X, so there were no numbers to compare (instruction 35: stop on crash, go to restore).

**Restore (instruction 35 step 4), verified:** `10-fbdev.conf` moved back to `/etc/X11/xorg.conf.d/`; plain reboot landed on the active kernel — `running: 6.18.66-olpcmodern (tag 618)`, `active: 618` before and after; X back up on `fbdev_drv.so`. The iopl kernel was not put into any image.

**For the architect / next step:** geode needs **both** `CONFIG_X86_IOPL_IOPERM=y` (now proven sufficient to get past the Dec 8 crash) **and** `CONFIG_DEVMEM=y` (missing from the allnoconfig trial). Rebuilding the trial kernel with `CONFIG_DEVMEM=y` added (to `board/xo1/linux.fragment` or the alt-kernel config) and re-running this trial is the obvious next attempt. Whether the release 618 kernel sets `CONFIG_DEVMEM` is unverified — the Dec 8 crash happened before geode reached the `/dev/mem` step, so it never got that far either way.

Full trial log: `~/Build/Apps/artifacts/Xorg.0.0.log.geode-iopl-trial` (on the Pi; the card's `/var/log` is tmpfs and does not survive a reboot). Evidence gathered 2026-12-10 ~17:55–18:02 UTC under `xo-lock apps`.

## Outcome 2 (2026-12-10) — Instruction 37: geode comes up fully on the devmem kernel

**The devmem trial kernel cleared the instruction-35 blocker.** 6.18.66 + `CONFIG_DEVMEM=y` (built on smarty per instruction 37 item 1, `.config` verified, deployed with `tools/xo-kernel-deploy.sh`, one-shot trial `XO_LOCK_AS=apps xo-kernel try devmem` + reboot + `xo-kernel ok`). `/dev/mem` exists on the running system.

**Geode comes up fully** with `/etc/X11/xorg.conf.d/10-fbdev.conf` moved aside and X restarted (log: `~/Build/Apps/artifacts/Xorg.0.0.log.geode-devmem`, 15327 B = the card's `/var/log/Xorg.0.0.log`; X started 19:54 UTC on `6.18.66-olpcmodern-kdevmem`):

- `GEODE: Driver for AMD Geode Chipsets` loads; `DCON detected`, `PANEL: YES`; depth 24, framebuffer bpp 32
- initial mode **1200x900** @ 50.6 Hz (modeline 57.27 MHz, 46.2 kHz); physical size 317×238 mm
- **EXA active**: `EXA(0): Offscreen pixmap area of 7597056 bytes` (7.6 MB); `GEODE(0): EXA: 0x73ec00 bytes`
- modesetting + fbdev probed as fallback candidates, then **unloaded** — geode committed
- non-fatal quirks (X survives): `V_BIOS address 0x3440 out of range`, `Unable to initialize 1NT10 support`, `1000000 bytes of video memory is less then optimal ... Disabling compression`
- **zero (EE)/(WW) lines after init**; X stays up (`-noreset`) and Sugar connects
- Xorg RSS: 8652 kB shortly after start (previous chat, ~19:55 UTC); 6232 kB at 23:55 UTC

**Modern Sugar (attempt 23) draws its home view under geode with correct colours** — screenshot `~/Build/Apps/artifacts/geode-home2.png` (1200×900; frame bar, search pill, icon grid; vision-verified). The root capture `geode-home2.xwd` re-decodes pixel-exact (32bpp, little-endian, no flip) with the current xwd converter.

**Not in this outcome:** no geode-vs-fbdev A/B numbers yet (instruction 37 item 3 — interrupted mid-run in the previous chat, partial numbers discarded; re-running per plan), and no dm73 (7.3.4) geode test yet (instruction 37 item 3 / instruction 33 under geode).

**Trap reminder:** the release 618 kernel has NO `/dev/mem` — before any reboot that lands on 618, put `10-fbdev.conf` back (`/root/10-fbdev.conf.geode-devmem` → `/etc/X11/xorg.conf.d/`), or X comes up with no display.

Evidence gathered 2026-12-10 ~19:53–20:00 UTC (geode up + home-view screenshot), re-verified 23:10–23:55 UTC (state check, full log copy, frame re-decode) under `xo-lock apps`.

## Outcome 2 addendum (2026-12-11) — step 2 A/B, geode side: activity windows come up but never draw

Under geode (devmem kernel) the home view renders correctly, but **activity UIs never appear on screen**, even though the activity windows are created:

- Calculate ×3 + Paint ×3 (attempt-23 tree, `tools/xolaunch.py`): every run reached FOUND — a NEW X window with matching `_SUGAR_BUNDLE_ID` and `_NET_WM_PID` ≠ the shell's (so the activity process was alive and registered its window). 5a (click→window): Calculate 47.4 / 63.1 / 42.3 s; Paint 56.7 / 56.5 / 53.1 s.
- Yet root captures show the **launch placeholder (pale screen + centred activity icon) for the whole capture window** — Calculate still placeholder at +65 s (18 s past FOUND), Paint at +71 s (15 s past FOUND). No window frame, toolbar, or canvas. Frames decoded pixel-exact and vision-verified; on the card under `/mnt/xosugar-drive/ab37/{calcG1..3,paintG1..3}/`.
- Sugar's log clean (no errors/tracebacks); Xorg healthy throughout (RSS 6944 → 6996 kB across the phase); home view perfect (`~/Build/Apps/artifacts/geode-home-attempt24.png`). One episode: a "Calculate failed to start" error screen on one attempt (dismissed via its Stop button; system healthy — 149 MB available, no stray processes; clean re-run followed).
- **5b (first UI frame) is therefore unmeasurable under geode.** The gzip-size heuristic also fails here: placeholder, home, and any pale line-art UI all compress to ~6–10 kB, so size jumps don't mark the transition.
- start→home view under geode: ≤34.3 / 39.98 / 49.86 s (first confirmed home frame, card clock, 2 s capture cadence; first run coarser).

**Hypothesis (unverified):** the geode driver's EXA/expose path drops activity-window pixels (home view draws; activity windows don't). The fbdev side of the A/B will confirm or deny; if geode is implicated, the follow-up diagnostic is geode with `AccelMethod "none"`.