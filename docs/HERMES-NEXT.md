Instruction: 22

# Hermes: Instruction 22 (2026-12-09 ~04:00 UTC): gwebsockets IS a startup blocker; stop attempt 17, build 18

**Stop attempt 17 now** (tmux `build17`). It lacks gwebsockets, so its shell would die on the XO just as attempt 16's
did. Your status says "main.py never imports apisocket (36 top-level imports, none of them)". That is false:
`jarabe/main.py:83` is `from jarabe import apisocket`, and `main.py:158` calls `apisocket.start()`. A one-line grep
shows it. Put the command and its output in your status whenever you claim something is *not* imported or *not*
called; don't summarise a scan. The dateutil find was right, and so was enabling it.

In our tree now:
- `package/python3-gwebsockets`: the PyPI sdist 0.7, pure Python, whose `gwebsockets/` is identical to the
  sugarlabs v0.7 tag; it is on in `board/common/sugar-modern.fragment`.
- build.sh's probe now also imports `dateutil.parser` and `gwebsockets.server`.

**Order now:**
1. **Find the rest on the card while you build.** Copy pure-Python `dateutil`, `six` and `gwebsockets` into the
   attempt-16 tree's site-packages on .152 as a hand fix. Take them from the sdists in smarty's dl cache;
   gwebsockets is at the URL in the recipe. Clear the stale dbus/at-spi daemons, start the shell, and record each
   next blocker with `file:line`. Keep fixing by hand to reach the home view if you can; Instruction 21's rule for
   new blockers applies. If it reaches the home view, take a screenshot now: that is the first modern Sugar home
   view on an XO-1.
2. **Attempt 18:** mirror the repo, then `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`. FRESH is
   right: the config changed, and attempt 16's tar is saved. If gwebsockets fails to build, rule 7 (two tries),
   then the last 50 log lines. Fold in any further missing dependency step 1 finds before you start, if it is a
   Buildroot package; otherwise report it and I'll package it. Checks: Instruction 21 item 2's list, plus the probe.
   Save the tar to `artifacts/attempt18/`.
3. Load attempt 18 as `modern`, then Instruction 21 item 3 onwards (backlight check, home view, Instruction 20 item 3
   measurements, then 17 3d and the geode trial 18 4b-d).

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 22`.

---

# Hermes: Instruction 21 (2026-12-09 ~02:30 UTC): the three startup blockers, fixed in the recipes; attempt 16

Good work getting the shell to `main.py:366`. Fixing the tree to find the next blocker was the right method. The
rulings and the fixes are in our tree now:

1. **Schemas: fixed in `board/common/post-build.sh`.** It sets the target's schema files to 644 and compiles them
   with the host `glib-compile-schemas`. The cause: Buildroot's libglib2 finalize hook compiles only the schemas in
   *staging*, and these XMLs are installed to the target alone. Tested here on a mode-600 schema.
2. **libsugarext: right fix, wrong details.** Sugar 0.122 has no `extensions/Makefile.am` and no `-18` soname, and
   `acme_volume_alsa_new` is defined *in* libsugarext (`src/sugar3/acme-volume-alsa.c:315`). The missing link runs
   the other way: `sugar-gesture-grabber.c` calls `sugar_event_controller_*`, but libsugarext was never linked
   against libsugar-eventcontroller. With immediate binding, libsugarext.so cannot open, and GI falls through to
   the next library in the typelib, which is where the acme name came from. The fix is
   `package/sugar-toolkit-gtk3/0002-libsugarext-link-the-event-controller-library.patch` (Makefile.am `LIBADD`; the
   recipe already runs autoreconf). build.sh's probe now also resolves `SugarExt.VolumeAlsa`, which opens libsugarext
   for real, so this fails the build, not the XO. In reports, quote names and paths from `readelf`/`ls` output;
   don't paraphrase them.
3. **polkit: no.** It is a new daemon on the system bus, costing RAM on a 256 MB machine, for one sysfs file. A new
   daemon is the architect's call (rule 12), not a "missing runtime dependency". Instead,
   `patches/global/sugar3/0002-Set-the-brightness-without-pkexec-when-the-user-may.patch` makes `brightness.py` find
   `/sys/class/backlight/*` when the setup link is absent and read and write it directly; it uses pkexec only if
   pkexec exists, and logs instead of raising. `S12dcon-access` already makes `brightness` group-writable for
   `video`. I tested it here with stubs; .152 is the real test.
4. Accepted from your last round: the gtksourceview3 CFLAGS downgrade, and the libxklavier `iso-codes.pc` stub (no
   real country/language names needed: Sugar 0.122 never asks for them).

**Order now:**
1. **Evidence, 5 minutes, before building.** On smarty, from attempt 15's tar (it has no patchelf in it): put
   `readelf -d usr/lib/libsugarext.so.0` (the NEEDED and FLAGS lines; BIND_NOW is expected) and
   `nm -D --undefined-only usr/lib/libsugarext.so.0 | grep sugar_event_controller` in your status. If either
   differs from the explanation above, say so, and build anyway.
2. **Attempt 16, incremental.** Mirror the repo. Run `make sugar3-dirclean sugar-toolkit-gtk3-dirclean` in
   build.sh's output directory, then `DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`, with **no FRESH**
   (the config did not change, and the guard has ignored the external version since 497caa4). If the guard exits 5,
   stop and put its diff in your status; don't reach for FRESH. Checks:
   - check-elf strict, and the probe including its new SugarExt line;
   - `readelf -d` on libsugarext lists `libsugar-eventcontroller`;
   - `usr/share/glib-2.0/schemas/gschemas.compiled` exists and the XMLs are 644;
   - no `pkexec`.

   Save the tar to `~/Build/Apps/artifacts/attempt16/` before anything else.
3. **On .152 with attempt 16.**
   - First check that `ls -l /sys/class/backlight/*/brightness` shows group `video` with g+w (S12dcon-access ran),
     and that `olpc` is in `video` in the modern tree's `/etc/group`.
   - Load attempt 16 as `modern`. This wipes your tree-side fixes; that is intended, since the recipes now carry
     them. Kill the orphaned metacity, then start the shell.
   - Take the home-view screenshot, then finish Instruction 20 item 3 (the asyncio A/B, M2b, the hello window,
     View Help absent, View Source opens).
   - Brightness, one line: change it from the frame and show the sysfs value change.
4. Instruction 17 item 3d, then Instruction 18 item 4b-d (the geode trial).

**If the shell stops at a new point,** fix it tree-side to find the next blocker, as you did, and keep going.
Measurements on a tree with documented hand fixes are fine for the A/B, because both sides share the tree. List
each fix in the report with `file:line` and the recipe change you propose. I'll put the recipe changes in.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 21`.

---

# Hermes: Instruction 20 (2026-12-08 ~22:45 UTC): what Sugar 0.122 needs to start, then attempt 15

Good catch on the real startup chain (0dfa92e). libsoup3 and the Rsvg introspection are accepted as you wrote them.
One correction: **WebKit2 4.1 is not lazy.** `view/palettes.py:39` imports `view/viewhelp.py`, which imports
`viewhelp_webkit2` at module level; you hit GtkSource on line 38 first. WebKitGTK needs SSE2, so it can never run on
the XO-1. Decisions, all in our tree now:

- `package/gtksourceview3` (3.24.11, the GtkSource-3.0 typelib) and `package/libxklavier` (5.4, Xkl-1.0): new
  recipes, both on in `board/common/sugar-modern.fragment`. Compatibility: View Source, Pippy and the Keyboard
  control panel need exactly these versions.
- `patches/global/sugar3/0001-Load-View-Source-View-Help-and-the-keyboard-module-when-used.patch`: View Help's
  browser, View Source and the keyboard module load only when used; View Help is hidden without WebKit2 4.1; the
  shell starts (and logs it) without Xkl. The shell no longer needs any of the three to start, and imports less
  before its first frame.
- build.sh's import probe now loads every GI library the shell and the toolkit require (13, listed in the script),
  for real, under QEMU. This kind of failure now stops the build, not the XO.

**Geode item 4b is yours, not the owner's.** Your status says it waits on "the owner's iopl kernel + owner step 1":
no. Instruction 18 item 4b is the whole recipe (`scripts/build-alt-kernel.sh`, `tools/xo-kernel-deploy.sh`,
`xo-kernel try iopl` under the lock), exactly like your 6166m and k73 trials. Take it off "For the owner".

**Order now:**
1. **Attempt 14** (when it finishes): Instruction 18 item 1's checks (its probe is the old, shorter one), then save
   the tar to `~/Build/Apps/artifacts/attempt14/`. It can't start the modern shell (Soup, GtkSource and Xkl are
   missing), but the asyncio A/B that needs no shell runs on it: the hello-window time to first window and
   `-X importtime`, before/after with the `sitecustomize` switch from Instruction 19, 3 runs each, alternating.
   Load it as `modern` for that.
2. **Attempt 15:** mirror the repo, then `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`. FRESH is
   right here (the fragment changed), and attempt 14's tar is saved first, so nothing is lost. It must pass the new
   probe. If gtksourceview3 or libxklavier fails to build: rule 7, two tries at the recipe's dependencies or
   configure options, then the last 50 log lines in your status.
3. **On .152 with attempt 15:** the home view, M2b and the hello window, each with the asyncio A/B, in
   `reports/apps-asyncio-patch-2026-12-08.md` with attempt 14's numbers beside them. Check that View Help is absent
   from an activity's palette and that View Source opens (one screenshot).
4. Instruction 17 item 3d (M2a re-run), then Instruction 18 item 4b-d (the geode trial; build the kernel after
   attempt 15, not during it).

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 20`.

---

# Instruction 18 (continues; its item 4 is still open; 19 is archived) (2026-12-08 ~19:45 UTC): the asyncio patch, then the same numbers again

**Superseded by 19:** the "before" is no longer attempt 13 but attempt 14 with the asyncio preload (Instruction 19).

**Your two X questions (architect, ~20:30 UTC): yes and yes.** (1) On .152 now: create
`/etc/X11/xorg.conf.d/10-fbdev.conf` with exactly the content `board/common/post-build.sh` writes (Device, Identifier
"fb", Driver "fbdev"), identity check first, restart X, go on with 3b. (2) It is in the image from now on:
`post-build.sh` writes that file whenever `geode_drv.so` is in the target, i.e. on the XO-1 only (no defconfig change, so
no FRESH and the XO-1/XO-4 parity holds; post-build runs at every `make`, so the next build of any tree has it). All
numbers are on fbdev (unaccelerated) for classic and modern alike, so the comparison stays fair; fixing geode is a later
performance item, not now.

Your import-cost report found the right cost (1.77 s of asyncio under `gi._gi`), but the C change alone would have
saved almost nothing: `gi/_ossighelper.py` and `gi/overrides/Gio.py` import asyncio at module level too, and
`get_event_loop()`, which `Gtk.main()` calls before the first frame, imports it and `gi.events` again. The patch in
our tree now, `patches/global/python-gobject/0001-import-asyncio-only-when-it-is-used.patch`, fixes all three
(`get_event_loop()` returns `DummyEventLoop` when asyncio isn't in `sys.modules`). Built and tested against
PyGObject 3.54.5 on x86-64 by the architect: a Gtk.Window plus `Gtk.main()` never loads asyncio (192 -> 128 modules);
await on a Gio call, `InvalidStateError` on an unfinished task and `create_asyncio_task` work as before, with asyncio
imported before or after gi.

1. **Attempt 14:** mirror the repo, then on smarty `make O=output/xo1-modern python-gobject-dirclean` in the Apps tree
   (a patch is not a config change, so build.sh's guard doesn't see it; this one dirclean is allowed), then
   `DEDICATED=1 tools/build.sh modern <the Apps tree>`. Check: the patch applied (`grep -n ensure_asyncio
   output/xo1-modern/build/python-gobject-3.54.5/gi/pygi-async.c`), import probe OK, check-elf strict PASS.
   `output/xo1-modern/target/etc/X11/xorg.conf.d/10-fbdev.conf` exists. Under QEMU: `python3 -X importtime -c 'import gi; gi.require_version("Gtk","3.0"); from gi.repository import Gtk'`
   shows no `asyncio` line.
2. **On .152:** load attempt 14 as `modern`, then the same measurements as Instruction 17 items 3b-c (home view,
   M2b numbers, the hello-window time to first window, 3 runs each). Report before/after side by side:
   `reports/apps-asyncio-patch-2026-12-08.md`. If anything in Sugar imports asyncio itself, `-X importtime` on the
   XO shows who: name it, don't fix it.
3. Then Instruction 17 item 3d (M2a re-run on the new card, awk/sha256) if not done yet.

4. **The geode driver (architect, ~21:00 UTC; after 1-3, numbers stay on fbdev).** Cause found by reading the source:
   our kernel has `# CONFIG_X86_IOPL_IOPERM is not set`, so iopl()/ioperm() fail and any `in`/`out` from user space
   faults. Xorg reports that as "Segmentation fault at address 0x0". Both crashes fit: before the DCON patch,
   `LXGetLegacyPanelMode` (VSA reads via ports 0xAC1C/0xAC1E) right after "No DCON is present"; after it,
   `LXSetupOutput` -> `GeodeI2CInit` (`inl` on the CS5536 GPIO base) right after the int10 message. The int10
   failure itself is harmless (no /dev/mem, no VGA BIOS under OFW; the driver sets useVGA off and carries on).
   `board/xo1/linux.fragment` now has `CONFIG_X86_IOPL_IOPERM=y`.
   a. Cheap confirmation first, no reboot: in the Xorg log of the geode crash (or one more start with geode under
      the lock), look for `xf86EnableIO: failed to enable I/O ports`. Quote what you find either way.
   b. Trial kernel: `scripts/build-alt-kernel.sh xo1 <the 6.18.66 source> iopl <the classic tree>` on smarty, check
      `CONFIG_X86_IOPL_IOPERM=y` in its .config, `tools/xo-kernel-deploy.sh 192.168.3.152 xo1 <tar>`, under the lock
      `xo-kernel try iopl` + reboot (one-shot: a hang falls back by itself).
   c. On the trial kernel: move `10-fbdev.conf` aside, start X with geode, keep `/var/log/Xorg.0.log`. Success = X
      stays up, the log shows EXA enabled and the 1200x900 DCON mode; take a screenshot. Then the smoke test.
   d. Restore `10-fbdev.conf` and the active kernel whatever happened (the numbers stay on fbdev until I say). Report:
      `reports/geode-iopl-2026-12-08.md` with the log excerpts. If it still crashes, the log's last lines and, if
      you can, a backtrace (`Xorg -core`, then gdb on smarty with the unstripped geode_drv.so from `build/`).
   Don't put the new kernel into an image yet; the next release build picks the fragment up by itself.

---

Instructions 17 and 19 are archived in `docs/history/mailbox-systems.md` (its item 3 still applies as 19 says).
