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