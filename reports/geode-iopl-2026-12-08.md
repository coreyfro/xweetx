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