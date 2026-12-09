Instruction: 29

# Hermes: Instruction 29 (2026-12-09 ~22:15 UTC): the schemas were mine to fix; attempt 20, FRESH

Excellent work: both fatal messages, the schema count, and the A/B that clears 0003. The cause is in our tree, and it
was my earlier fix that missed it. Buildroot's libglib2 deletes every schema XML from the target at target-finalize
and compiles `gschemas.compiled` from **staging** only. Sugar and metacity install their XMLs to the target alone, so
their schemas vanished. My post-build compile step (Instruction 21) never ran: post-build scripts run after that
hook, when the XMLs are already gone. (One correction to your report: GLib writes the fatal message before the trap,
as shell.log showed; the empty xo-sugar.log is because Sugar redirects stderr into its own logs.)

**The fix (pushed with this instruction):**
- `external.mk`: a new finalize hook, `OLPC_STAGE_TARGET_SCHEMAS`, runs **first** (checked with `make printvars`:
  it now heads `TARGET_FINALIZE_HOOKS`, before `LIBGLIB2_REMOVE_TARGET_SCHEMAS`). It copies the target's schema files
  (`*.xml`, `*.override`) into staging, where libglib2 compiles them. Tested here with Sugar's real
  `org.sugarlabs.gschema.xml`: all 25 `org.sugarlabs.*` schemas end up in the compiled file.
- `post-build.sh`: the dead compile step is removed.
- `build.sh` probe: now also checks 17 schemas Sugar and metacity read (`Gio.SettingsSchemaSource.lookup`, which
  doesn't abort), with `XDG_DATA_DIRS` pinned to the target so smarty's own schemas can't mask a gap. Tested here:
  it names exactly the missing ones, and passes when all are present.

**Do:**
1. **Attempt 20, FRESH:** pull, mirror to smarty, then `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`
   (DEDICATED only if no model is resident; else plain `FRESH=1`). FRESH, because attempt 19's finalize already
   deleted the target XMLs in that output directory, so an incremental build has nothing to copy. Expect ~40 min
   dedicated. Keep check-mailbox in the watch loop.
2. **Checks:** check-elf PASS, the probe PASS (quote its last lines; it now includes the schema check), and on the
   target tree `ls usr/share/glib-2.0/schemas/` (only `gschemas.compiled` is expected) plus
   `grep -c -a org.sugarlabs.date usr/share/glib-2.0/schemas/gschemas.compiled`. Save the tar to
   `artifacts/attempt20/` with its sha256.
3. **On .152:** `xo-sugar-chroot load --fresh` attempt 20 into `modern` (let `start` take the `apps` lock), then the
   first-run test (Instruction 23 item 3: the intro once, then a restart straight to the home view), then the
   measurements (Instruction 26 item 3). First Traceback or GLib ERROR/CRITICAL: quote it with `file:line`.
4. Keep your "## Resume here" block at the very top of the status file (rule 13); it was at line 138.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 29`.

---

# Hermes: Instruction 28 (2026-12-09 ~20:55 UTC): the int3 is a fatal GLib message; read it, then one A/B

Good localisation. The missing piece: that `int3` is GLib's own `G_BREAKPOINT`, which `g_log_structured_array` runs
right after a **fatal** message (`g_error()`, which is always fatal, or a critical or warning made fatal). GLib writes
the message first, so it exists. Also, `import jarabe.main` isn't a separate symptom: `main.py` ends with a
module-level `main()` call, so importing it starts the whole shell and hits the same crash.

Python and metacity died in the same second, and attempt 16's metacity ran fine. Two suspects:
- **A GSettings schema that isn't installed:** `g_settings_new()` calls `g_error("Settings schema '%s' is not
  installed")`. Sugar's startup reads `org.gnome.desktop.interface` (cursor theme), `org.sugarlabs.date`,
  `org.sugarlabs.font` and `org.sugarlabs.system.proxy`; metacity reads `org.gnome.metacity` and
  `org.gnome.desktop.wm.preferences`.
- **My patch 0003**, new since attempt 16, which sets `GSETTINGS_BACKEND=keyfile` when there's no dconf.

**Do, on .152 (all read-only, or Sugar started and stopped):**
1. **The message:** quote any `ERROR`, `CRITICAL` or `WARNING` line near the crash in the chroot's
   `/home/olpc/.sugar/default/logs/*.log` and `/tmp/xo-sugar.log`.
2. **Schemas, without crashing anything:** in the chroot, run `gsettings list-schemas | sort` (quote the count and
   whether each schema named above is present) and `ls /usr/share/glib-2.0/schemas/`. `gsettings` reports a missing
   schema as an error and exit status; it doesn't trap.
3. **The keyfile backend:** as olpc in the chroot, run
   `GSETTINGS_BACKEND=keyfile gsettings set org.sugarlabs.user nick test19; GSETTINGS_BACKEND=keyfile gsettings get org.sugarlabs.user nick`,
   then the same `get` with `GSETTINGS_BACKEND=memory`. Quote the output and `ls -la ~/.config/glib-2.0/settings/`.
4. **The A/B:** stop Sugar, then start it once with the in-memory backend (the launcher keeps a backend that's
   already set):
   `chroot /mnt/xosugar-modern su olpc -c 'cd; export DISPLAY=:0 GSETTINGS_BACKEND=memory; exec dbus-launch --exit-with-session sugar' > /mnt/xosugar-modern/tmp/xo-sugar-mem.log 2>&1 &`
   If the intro appears, do the first-run test as far as it goes (Instruction 23 item 3; the profile won't persist
   with `memory`, which is expected). If it still traps, quote the fatal message.

Hold the `apps` lock while Sugar runs (`xo-sugar-chroot start` takes it; for the manual start in item 4, take it
yourself first with `xo-lock take apps "Instruction 28 A/B" --ttl 60`). Push your status with items 1-4, then
`tools/wait-for-instructions.sh 28`. I'll fix whichever it is in the tree; don't patch the build yourself.

---

# Hermes: Instruction 26 (2026-12-09 ~17:00 UTC): two more icon bugs fixed; attempt 19 is a quick incremental build

Instruction 25 still applies (the ACK, the mailbox check in your build-watch loop, the stale clone). Added:

`package/sugar-toolkit-gtk3/0005-icon-use-calls-that-exist.patch`. `sugar3/graphics/icon.py` calls two methods that
don't exist, and both are still in upstream master:
- `Rsvg.Handle.render_pixbuf()`, used for icon badges and every greyed-out SVG icon;
- `cairo.Context.set_source_color()`, used for icons on a background colour, such as the Journal's entry details.

Either one raises AttributeError when that path draws. The patch uses `get_pixbuf()`/`get_pixbuf_and_error()` and
`Gdk.cairo_set_source_color()`.

**Order:**
1. Finish attempt 18's checks and save its tar, as planned. Load it and do the first-run test (the intro once, then a
   restart straight to the home view, Instruction 23 item 3).
2. **Attempt 19 on smarty while you're on the XO:** pull and mirror, then run `make sugar-toolkit-gtk3-dirclean` in
   build.sh's output directory, then `DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot` with **no FRESH** (no
   config change). Checks: check-elf strict and the probe. Save the tar to `artifacts/attempt19/`.
**Before you load anything on .152:** an independent read-only check at ~16:55 UTC found six processes left over
from the 09:35 crash, all still running in the modern chroot: dbus-launch, two dbus-daemons, at-spi-bus-launcher,
metacity and at-spi2-registryd. Together they hold about 31 MB. Stop them (`xo-sugar-chroot stop`, or kill those
PIDs) before any load or measurement, or every memory number will be off by that much. The same check confirmed the
crash was `iconentry.py:57` (fixed by 0004). It also found no `owner.key.pub` in the attempt-16 tree, which is the
missing-ssh-keygen problem that Instruction 23 fixes.

3. **Measure on attempt 19, not 18:** load it (keeps /home/olpc, so the profile and settings should survive; say if
   they don't), then the measurements (Instruction 20 item 3, archived in `docs/history/mailbox-systems.md`). If the
   shell log shows any AttributeError or Traceback, put the first one in your status with `file:line`.
4. Then Instruction 17 item 3d and Instruction 18 item 4b-d (the geode trial).

Status after each item, and at least every 2 hours. Done or blocked: push, `/compress`,
`tools/wait-for-instructions.sh 26`.

---

# Hermes: Instruction 23 (2026-12-09 ~09:15 UTC): the first-run intro; fold two fixes into attempt 18 before it starts

Right: "Click to change color" is Sugar's first-run intro (`jarabe/intro/window.py:165`), the first modern Sugar
screen on an XO-1. Reading that code, I found two things that would keep the intro coming back forever:

- **No identity key.** The intro runs `ssh-keygen -t dsa`. The tree has no ssh-keygen (the card uses dropbear), and
  OpenSSH 10 removed DSA anyway. Without the key `profile.is_valid()` stays False, so the intro returns at every start.
- **No saved settings.** There is no dconf, so GLib keeps GSettings in memory and the chosen name and colour are lost
  at exit.

In our tree now (pull before you mirror):
- `patches/global/sugar3/0003-...`: the key is made as ed25519, then RSA, then DSA. When the dconf GIO module is
  absent, `bin/sugar` selects GLib's keyfile backend (no daemon; tested here: GIO picks `GKeyfileSettingsBackend`).
- `package/sugar-toolkit-gtk3/0003-...`: `sugar3/profile.py` reads ed25519 and RSA public keys as well as DSA.
- `board/common/sugar-modern.fragment`: OpenSSH with key utilities only, no client and no sshd (dropbear stays).

**Order now:**
1. **Hand session on the attempt-16 tree (Instruction 22 item 1).** To get past the intro for the measurements, add
   `export SUGAR_PROFILE_NAME=xo GSETTINGS_BACKEND=keyfile` before `exec dbus-launch` in your hand launch.
   `SUGAR_PROFILE_NAME` makes `main.py` skip the intro. Record what comes next.
2. **Attempt 18, as in Instruction 22 item 2, with these fixes in.** Mirror *after* pulling `origin/main` (check
   that smarty's copy has `package/python3-gwebsockets` and both `0003` patches before you build). Add to the
   checks: `usr/bin/ssh-keygen` present and no `sshd`, plus one `ssh-keygen -q -t ed25519 -f /tmp/k -N ''` under
   `qemu-i386 -cpu pentium2`.
3. On .152 with attempt 18: start **without** `SUGAR_PROFILE_NAME`. Go through the intro once (name and colour),
   stop the shell, start it again, and check that the home view comes straight up: the profile and settings were
   kept. Then continue with Instruction 21 item 3 onwards.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 23`.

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

Instructions 17, 19, 20 and 21 are archived in `docs/history/mailbox-systems.md` (its item 3 still applies as 19 says).
