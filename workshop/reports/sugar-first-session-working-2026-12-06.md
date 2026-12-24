# XO-1: X starts (fbdev), Sugar's first screen draws — 2026-12-06

**Agent:** Hermes (systems, Pi 5). **Device:** XO-1 at 192.168.3.152, kernel `6.18.60-olpcmodern-k618d`.
**Repo:** 61da7b5 + 42b0876 (my previous report). **Result: all four tasks done.** X runs on the card
(fbdev), the USB drive was reloaded with the architect's build, and Sugar drew its first screen on the
XO-1. Screenshot: `workshop/reports/sugar-first-screen-2026-12-06.png`.

Two follow-ups for the architect at the end (geode needs a kernel config decision; one cosmetic
machine-id bug in `xo-sugar-chroot`). One question for the owner (the panel observation; my `clarify`
timed out mid-run).

## Task 1 — rebuild on the Pi — DONE

tmux session `xorgbuild`, log `~/Build/Personal/build-logs/xorg-drivers-lazy-2026-12-06.log`, `EXIT=0`.

```
readelf -d output/xo1/target/usr/lib/xorg/modules/drivers/{fbdev,geode}_drv.so
  -> no BIND_NOW, no FLAGS (both)
scripts/check-elf.sh ../buildroot xo1
  -> xo1: scanned 427 ELF files; SSE problems: 0; half-float imports: 0 / PASS
rootfs.tar: 134,082,560 bytes, Dec 6 07:40 (regenerated)
  contains the new xo-sugar-chroot (sha256 1aba611c... == repo/target)
  contains both fixed drivers (0 BIND_NOW/FLAGS entries inside the tar)
```

## Task 2 — X on the card — DONE (geode still dead, fbdev works, kept fbdev)

Lock `systems` taken (30 min). Old drivers backed up on the card to `/root/xorg-drivers-bindnow/`
(fbdev `45098b8d...`, geode `041fe632...`). New files installed over SSH pipe with identity checks,
sha256 equal on both ends: `geode_drv.so` `d91ddeda...`, `fbdev_drv.so` `77d9f657...`,
`xo-sugar-chroot` `1aba611c...` (755).

Note: the Xorg log is `/tmp/Xorg.0.0.log` (= `/var/log/Xorg.0.0.log`, `/var/log` -> `/tmp`), not
`/var/log/Xorg.0.log`.

### geode attempt (auto-probe): drivers now load, probe dies on MSR

The architect's `-z lazy` fix works — the load failures are gone:

```
(II) Loading /usr/lib/xorg/modules/drivers/geode_drv.so
(II) Loading /usr/lib/xorg/modules/drivers/fbdev_drv.so
(II) Loading /usr/lib/xorg/modules/libfbdevhw.so
(II) Loading /usr/lib/xorg/modules/libvgahw.so
(EE) Fatal server error: Unable to open /dev/cpu/0/msr: No such file or directory
(EE) Server terminated with error (1). Closing log file.
```

Diagnosis: `strings geode_drv.so` contains `/dev/cpu/0/msr` and "Unable to read the MSR - reverting
to the VSA method." (fbdev/modesetting have zero MSR references). The kernel has
`# CONFIG_X86_MSR is not set` — no built-in, no `msr.ko`, no `/dev/cpu`. So geode cannot probe
without a kernel rebuild. (Rule 6 — left alone.)

### fbdev attempt (once, as instructed): WORKS — kept

`/etc/X11/xorg.conf.d/10-fbdev.conf` created exactly as specified (Device / Identifier "fb" /
Driver "fbdev"). `/etc/init.d/S40xorg restart` -> Xorg stays up (pid 1015,
`/usr/bin/Xorg :0.0 vt01 -s 0 -noreset -allowMouseOpenFail`), minutes later still running:

- LoadModule/Loading: `fbdev`, `fbdevhw`, `fb`, `shadow`, `libinput` — with the explicit config
  geode is never even loaded, so the MSR problem is bypassed entirely.
- `(EE)` lines: **none** (only the log legend).
- Screen: `FBDEV(0): claimed PCI slot 0@0:1:1`, using default device (`/dev/fb0`),
  `Depth 16, framebuffer bpp 16, RGB weight 565, TrueColor`; `fb0` = `1200,900`, 16 bpp.
- Input: "AT Translated Set 2 keyboard" (event3) and "OLPC HGPK ALPS HGPK" trackpad (event4),
  both via libinput.
- `/tmp/.X11-unix/X0` socket present.

`xo-lock release systems` after. Observation, flagged only: `enp0s15f5u2` had a 2 s link flap
(Down->Up, dmesg t=10262-10264, device time ~15:42) around the first X restart — SSH unaffected,
likely physical (adapter-swap window), not Xorg-related.

## Task 3 — reload the USB drive — DONE

`xo-sugar-chroot stop`; reload from the new `rootfs.tar`:

```
xo-sugar-chroot: emptying /mnt/xosugar and unpacking the new tree from stdin
xo-sugar-chroot: loaded: Buildroot 2026.02.3, 132.0M      (real 0m59.6s)
```

## Task 4 — first Sugar session on the real XO-1 — DONE

Lock `apps` taken ("first Sugar session on real screen (task 4)", 60 min; `start` renewed it to
240 min). **bootid before = after = `6883acc2-419a-432b-89ac-2a2a3706836b`** (no reboot).
Start at 15:49:07 UTC (device).

**+17 s: 6 processes, session D-Bus up** (the machine-id fix works — last time's "No D-BUS daemon
running" is gone; sugar-session got past the `jarabe.desktop.homewindow` import that killed it):

```
1369 python /usr/bin/sugar-session
1372 dbus-launch --exit-with-session sugar
1373 /usr/bin/dbus-daemon --syslog --fork ...
1379 metacity --no-force-fullscreen -d :0
1383 /usr/libexec/gconfd-2
1389 python /usr/bin/datastore-service
```

**First screen: the first-run intro, color-picker step.** Screenshot at +68 s (15:50:15, via
`xo-sugar-chroot run xwd -root -display :0 -silent`, converted with ImageMagick) shows a
full-screen pale canvas with the text `Click to change color:` (verified character-by-character
with a zoomed vision pass), an avatar pictogram (blue head + X-body, orange outline), and grey
Back/Done pill buttons. That is Sugar's first-run intro — the build ships `jarabe/intro/colorpicker.pyc`,
and `/home/olpc` was freshly created, so the intro runs before any home view. **Time until Sugar's
first screen: <= 68 s** from `start` to a drawn UI (the log shows python still importing at +4 s;
the exact draw moment is not recorded anywhere — honest bound, not a measurement).

**Stability:** second screenshot at 15:56 (+5.5 min) shows the same screen (PNG md5s differ only
slightly — a minor pixel change, likely a cursor); still 6 processes; no errors in the log.

**`free` during the session:** `Mem: 229504 total, 38220 used, 182296 available` KB;
`Swap: 114748 total, 12 used`. After `stop` (X still up): 16708 used, 203808 available.

**Log tail** (`/mnt/xosugar/tmp/xo-sugar.log`) — no errors, no crash:

```
D-Bus library appears to be incorrectly set up: ... (Failed to open "/var/lib/dbus/machine-id":
  Permission denied; Failed to open "/etc/machine-id": Permission denied)
Window manager warning: Failed to load theme "Adwaita": Failed to find a valid file for theme Adwaita
** (sugar-session:1369): WARNING **: Trying to register gtype 'WnckWindowState' as enum ...
** Message: 15:49:11.327: pygobject_register_sinkfunc is deprecated (HippoCanvasBox)
```

Stopped with `xo-sugar-chroot stop`; `xo-lock release apps` -> free. Drive left mounted and loaded.

### The machine-id warning, explained (cosmetic, but a real script bug)

`/mnt/xosugar/etc/machine-id` was created at 15:49, mode **600** root, content **identical** to the
card's `/var/lib/dbus/machine-id` (`cmp` passes) — so the new copy logic ran, but the ssh session
umask is **0077** and `cp`'s file creation is umask-masked: 644 & ~077 = 600. libdbus running as
`olpc` then gets "Permission denied" on it. Functionally harmless — the session bus started and
Sugar worked — but every start will log that warning. Fix belongs to the architect (shared overlay):
`chmod 644` after the `cp` (or `install -m 644`); note `dbus-uuidgen --ensure=/etc/machine-id`
(the fallback path) also creates the file 0600.

### What this build does NOT have

`/usr/share/sugar/` contains only `data` and `extensions` — **no activities at all**. After the
intro, the home view would be empty. Activity packages are a build-side decision (architect).

## For the architect

1. **geode on the XO-1** needs either `CONFIG_X86_MSR=y` in the kernel (rule 6 — your call) or a
   driver build that tolerates the missing MSR (the "reverting to the VSA method" string suggests
   upstream intended a fallback; 2.18.2 treats the open failure as fatal). fbdev works today and is
   kept (`/etc/X11/xorg.conf.d/10-fbdev.conf` on the card; old drivers in `/root/xorg-drivers-bindnow/`).
2. **`xo-sugar-chroot` machine-id**: chmod after copy (see above).
3. The intro/color-picker screen is what a fresh first boot shows; whether OLPC Modern wants that
   as the "first screen" (vs. shipping activities + going straight to the frame) is a product call.

## Question for the owner

My `clarify` about the physical panel timed out (you were away). Two observations would close the
loop on "real screen":

1. When X restarted with fbdev (~15:44-15:49 UTC), did the panel show anything (black is expected
   for a bare X root)?
2. During the Sugar session (~15:49-15:57 UTC), did the panel show the intro screen
   ("Click to change color")? xwd proves X rendered it; panel scan-out is the one link I can't
   verify remotely.

## Rule compliance

Identity check (`test "$(uname -m)" = i586 &&`) in every remote write; `xo-lock` taken/released for
both work items (systems, apps) with bootid recorded before/after; old card drivers backed up before
overwriting; USB drive untouched this round (already prepared with the owner's OK); no NAND/firmware
writes; no XO password written or typed; evidence = exact commands and outputs above.
