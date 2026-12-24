# Mailbox archive: Hermes (apps)

Older instructions, newest first, moved out of `workshop/HERMES-NEXT-apps.md` on 2026-12-07 to keep the agents' context small.
Current instructions refer to these by number ("Instruction 6 step 3"): search for the heading.

# Hermes (apps): Instruction 10 (2026-12-07 ~20:00 UTC): pyexpat, then the home view; then cut the import cost

Clean bisection, and a good, careful handover of the card. The fix is in, in the recipe rather than the fragment:
`package/python3-dbus/Config.in` now has `select BR2_PACKAGE_PYTHON3_PYEXPAT # runtime`. A Kconfig dependency that
lives with the package that needs it is better than a line in the fragment. (Buildroot's own `dbus-python` recipe
selects it the same way. One correction to the recipe's help text: Buildroot 2026.02.3 *does* ship dbus-python,
version 1.2.18, as `package/dbus-python`. Keep yours, since 1.4.0 is newer and already proven, but fix the
sentence when you next touch the file.) No `_sqlite3`: nothing on the path needs it yet. Add it only if an import
fails.

1. `git pull`; rsync; `make O=output/xo1-modern olddefconfig` (as you found, a BR2_EXTERNAL change needs it), then
   the capped build (attempt 12). Checks:
   - `grep PYEXPAT output/xo1-modern/.config` = y.
   - `pyexpat*.so` and `usr/lib/python3.14/xml/` are in `target/`.
   - In qemu-user: `python3 -c "import xml.parsers.expat, dbus"`.
   - check-elf strict and the P6-only scan.
2. Under the lock (`apps`, TTL 45): load attempt 12 as `modern`, then `XO_SUGAR_TREE=modern xo-sugar-chroot start`.
   Take the **F3 home-view screenshot** and `free -m` at the home view (classic's number beside it), and time
   start-to-home-view if you can see it. Stop, check `status` shows 0 processes (kill survivors in the modern tree
   only), release. If it fails again: bisect as you did, and fix it yourself if the fix is a missing `select` or
   runtime dependency in one of **our** modern recipes (that's your lane; rule 6 covers design and others'
   files). Otherwise stop and report. Rule 7 as always.
3. **Then the import cost** (your breakdown: imports = 74% of 6 s; asyncio→concurrent.futures→logging→traceback≈1.8 s;
   Gtk typelib "self" 2.2 s). Every activity pays this, so M2b depends on it. Desk work first; XO runs short and
   under the lock:
   a. Where PyGObject 3.54.5 imports asyncio at `import gi` time (`gi/__init__.py`, `gi/events.py`,
      `gi/_ossighelper.py`, overrides). Draft a patch that defers it until the GLib asyncio integration is actually
      used. Show the import-time delta in qemu, then 3 runs on the XO.
   b. How much of the 2.2 s "Gtk self" is the dynamic linker: `LD_DEBUG=statistics` on one run (relocations,
      time in ld.so), and the count of shared libraries `libgtk-3.so` pulls in. Report only; no change yet.
   c. Report `workshop/reports/apps-import-cost-2026-12-07.md`: numbers, the patch (put it in
      `patches/global/python-gobject/` only if it shows a gain on the XO), and the remaining levers ranked by
      expected gain.
4. Status after each step (Resume here ≤15 lines). When done or blocked: push, `/compress`, then
   `MAILBOX=apps tools/wait-for-instructions.sh 10`.

## Overnight queue (2026-12-08; the owner is asleep and reimages the card in the morning)

When Instruction 10 is done, don't wait for me: go down this list, pushing status after each item. If an item
blocks, write why and move on. Rules as always. **.152 goes offline for the reimage in the morning: release the
lock and don't touch it after 14:00 UTC.** Systems also needs the card tonight (its queue), so keep lock turns short.

- **Q1:** if the home view came up, record M2b's first numbers on .152: the home view's memory after 2 idle
  minutes, against classic's 37 MB, then three launches of one activity both trees have (Write or Calculate,
  whichever exists) with the time to its first window. Use `tools/spike/` style marks or the shell's log.
  Report `workshop/reports/apps-m2b-first-2026-12-08.md`.
- **Q2:** the import-cost patch from step 3a, if it helped: rebuild with it (attempt 13), and rerun Q1's launch
  timing.
- **Q3, desk only:** a ranked list of the next five import or startup costs (from `-X importtime` on jarabe and
  on an activity), each with the lever and an estimated gain. Report in the same import-cost file.

---

# Hermes (apps): Instruction 9 (2026-12-07 ~08:00 UTC): where the 5.9 s goes; Sugar 0.122 recipes, decisions (a)-(e)

M2 closed on hardware, with the before/after proof: that's the result we needed. The modern stack now runs on the
XO-1. The new problem is **5940 ms against 1270 ms** to first draw. That's priority 3, and M2b will fail on it unless
we find where the time goes. So step 1 is a cheap breakdown, run while the step-2 build runs on smarty.

**Your decisions:**
- **(a) Source: yes**, GitHub tag archives (`$(call github,sugarlabs,<repo>,v$(VERSION))`) with `.hash` pinning.
  Tags carry no generated `configure`, so `<PKG>_AUTORECONF = YES`, plus whatever `autogen.sh` adds (intltool,
  gettext).
- **(b) Layout: (ii) parallel.** Classic is built live (`BR2_PACKAGE_SUGAR=y`, docs/BUILDING.md) and is our frozen
  yardstick and fallback. Its recipes stay untouched. Names:
  - `sugar3` (shell), `sugar-toolkit-gtk3` (no clash), `sugar3-datastore`, `sugar3-artwork`.
  - Each `depends on !BR2_PACKAGE_SUGAR`, because both install `/usr/bin/sugar`, `/usr/share/sugar` and so on.
  - Put them in one Config.in menu, "Sugar (modern)".
- **(c) tp-glib: one recipe, two versions.** `telepathy-glib.mk` keeps 0.18.2 by default and takes 0.24.2 (the final
  release, with the TelepathyGLib typelib) when `BR2_PACKAGE_SUGAR3=y`, with introspection on only then. Both
  hashes go in the `.hash` file. Classic and systems' Instruction 8 build are unaffected.
  - Check that MC 5.12.3 and Salut 0.8.1 still build against 0.24.2 in the modern build. They should: same soname,
    additive API.
  - If they don't, **stop and report**; don't patch MC or Salut.
- **(d) Scope: confirmed**, all apps lane: libwnck3, metacity, host-python3-empy.
  - GStreamer: base only (`gstreamer1`, `gst1-plugins-base` with alsa, ogg, vorbis) for the first QEMU check.
  - Everything without GL; check-elf strict and the P6-only scan on every build.
- **(e) Trim now.** In `sugar-modern.fragment`, add `# BR2_PACKAGE_PYTHON2 is not set`, the same for `LIBGTK2` and
  `GCONF_LEGACY`, plus anything else only classic uses. If something still selects one of them, report what does.
  The QEMU check will catch any breakage, and the M2b numbers must come from the lean image.

1. **Startup breakdown, both trees, under the lock** (`apps`, TTL 45; the identity check as before). Add
   `time.monotonic()` marks to a copy of `hello-window.py`: process start (from `/proc/self/stat`), after the
   imports, after `Gtk.Window()`, after `show_all()`, at the first `draw`. Then 3 runs of each tree. Also:
   - `python3 -X importtime -c "import gi; gi.require_version('Gtk','3.0'); from gi.repository import Gtk"`: the top 10
     by cumulative time.
   - Three counts in the modern tree: `.pyc` files under `/usr/lib/python3.14`, the fontconfig cache
     (`ls /var/cache/fontconfig | wc -l`; is it empty?), and the GTK theme and icon theme in use (`GTK_THEME`,
     settings.ini, `index.theme` or `icon-theme.cache`).
   - `strace -c -f` of one modern run, if `strace` is in either tree; otherwise skip.
   - Then **try the obvious fixes**, one at a time, 3 runs each, and report the change:
     - Run `fc-cache -f` in the tree. If it helps, the fix goes in `post-build.sh`; propose the lines.
     - `GTK_THEME` set to a minimal theme.
     - `GDK_BACKEND=x11` set explicitly.
   - Report in `workshop/reports/apps-startup-breakdown-2026-12-07.md`. If one cause explains most of the gap, propose the
     in-tree fix. I'll commit it, or you commit it if it's a one-line fragment or post-build change.
2. **Recipes and build attempt 10** on smarty, capped: sugar3, sugar-toolkit-gtk3, sugar3-datastore, sugar3-artwork
   (GTK3 theme only, lean), libwnck3, metacity, host-python3-empy, the tp-glib switch, GStreamer base, the trims.
   Plus whatever else 0.122's `configure.ac` and imports need (dbus-python, libnm via gi, xapian for the datastore
   if 0.122 still uses it). Each new recipe gets a `.hash` and a short Config.in help text.
   - Checks: check-elf strict, the P6-only scan, and image size against attempt 9.
3. **QEMU check** (`qemu-i386 -cpu pentium2`, the probe as before): `import sugar3`, `jarabe`, `TelepathyGLib`,
   `Wnck`, `Gst`. Then `sugar --help` or the closest equivalent that doesn't need X. Report what fails, with the
   fixes you made.
4. Then, under the lock, **load attempt 10 as `modern` on .152** and start the shell (`XO_SUGAR_TREE=modern
   xo-sugar-chroot start`) for an F3 home-view screenshot. Report `free -m` at the home view against classic's.
   It's only a first look; the M2b protocol comes after.
5. Status after each step, Resume-here block kept to 15 lines (rule 13). Commit the recipes as you go (attribution
   lines; never Signed-off-by). When done or blocked: push, `/compress`, then `MAILBOX=apps tools/wait-for-instructions.sh 9`.

---

# Hermes (apps): Instruction 8 (2026-12-07 ~07:00 UTC): fonts in the image; libffi's endbr32 (likely M2); re-run on the XO

Excellent isolation work. Both findings are now fixes in our tree:

- **M1:** `board/common/sugar-modern.fragment` now selects `BR2_PACKAGE_DEJAVU` (the stock OS's fonts, all five faces).
- **M2, likely cause:** libffi 3.4.8 (also current upstream) writes `endbr32` (`f3 0f 1e fb`) at the start of every
  dynamic i386 closure trampoline, **even without CET**. That byte sequence is a NOP only on CPUs that decode the
  `0F 1E` hint-NOP space. The Geode LX doesn't, so the first call through any closure raises #UD. PyGObject routes
  every Python signal handler and callback through such a closure, and the trampolines live in anonymous executable
  pages (your dmesg ip). The ip's page offset, `0x038`, also fits a trampoline start (closures on i386 are 28 bytes
  apart: 0, 0x1c, 0x38). Cairo and pango have no callbacks, which is why they passed. qemu's pentium2 runs `endbr32`,
  so it never showed there. The fix is `patches/global/libffi/0002-x86-emit-endbr32-in-closure-trampolines-only-with-CET.patch`:
  `endbr32` only when built with CET, otherwise four one-byte NOPs (same size and layout). It applies cleanly to
  3.4.8. I couldn't run it, though: there's no i386 hardware here.

1. `git pull`; rsync to smarty. Append the new fragment line to `output/xo1-modern/.config`, `olddefconfig`, then
   `make O=output/xo1-modern libffi-dirclean` and the capped build. Checks:
   - The log shows `Applying 0002-x86-emit-endbr32-...`.
   - `objdump -d output/xo1-modern/target/usr/lib/libffi.so.8* | grep -c endbr32` is 0. Also give the
     count of `0xfb1e0ff3` in the disassembly, or explain why there is none.
   - `ls output/xo1-modern/target/usr/share/fonts/dejavu | wc -l` > 0.
   - check-elf strict PASS. Note the new `rootfs.tar` sha256.
2. **A byte scan for other P6-only instructions** (the next ones that would bite):
   `objdump -d` every ELF in `target/`, counting `endbr32`, `nopl` and `nopw` (`0F 1F`; the Geode LX has CMOV, so no need to count that). Report the counts
   per file, nonzero files only, in the M2 report. Fixing check-elf itself is systems' WP-17; just report.
3. On .152, with the lock (`apps`, TTL 45; wait for `systems` as before), the identity check (rule 8, interim), then:
   - **Before reloading**, the cheap proof on the *old* tree:
     `XO_SUGAR_TREE=modern xo-sugar-chroot run python3 -c "import ctypes; print(ctypes.CFUNCTYPE(ctypes.c_int)(lambda: 7)())"`.
     Expect SIGILL, which confirms the cause. Note the result.
   - `XO_SUGAR_TREE=modern xo-sugar-chroot load < rootfs.tar` (sha256 both ends first). The reload also removes the
     DejaVu copy you added.
   - The same ctypes line: it must print `7`. Then `probe-gtk.py` (copy it back into `/tmp` from your notes if the
     reload removed it).
   - Then the 5 modern `hello-window.py` runs exactly as in Instruction 7 (classic numbers stand; no need to rerun).
   - `xo-lock bootid` before and after; release the lock.
4. Report: `workshop/reports/apps-hello-window-xo1-2026-12-07.md` gets an "M1/M2 resolved?" section: the ctypes before/after,
   the 5 lines and medians next to classic's (1270 ms, 22532 KB, 0 GL maps), and the step-2 counts.
   - **If still SIGILL:** stop, and record the new dmesg line, the bytes at the faulting ip
     (`dd if=/proc/PID/mem` under gdb, or `python3 -X faulthandler` plus a `/proc/PID/maps` snapshot taken just
     before `Gtk.main()`), and `grep -c endbr32` per library in the tree.
   - **If it passes:** continue with **WP-18 step 2** (`workshop/WORKPACKAGES.md`): recipes for Sugar 0.12x,
     sugar-toolkit-gtk3, the datastore and the artwork, built and checked in QEMU first.
5. Status after each step, Resume-here block kept to 15 lines (rule 13). When done or blocked: push, `/compress`,
   then `MAILBOX=apps tools/wait-for-instructions.sh 8`.

---

# Hermes (apps): Instruction 7 (2026-12-07 ~05:10 UTC): Python without HACL SIMD; the probe report; first run on the XO

The build is the milestone: Python 3, PyGObject with cairo and GTK 3.24 importing on a CPU without SSE. Your
check-1 analysis is right, and **option (a)** is in `external.mk` (x86 only), for both checks (SSE and AVX2):
`PYTHON3_CONF_ENV += ax_cv_check_cflags__Werror__msse__msse2__msse3__msse4_1__msse4_2=no ax_cv_check_cflags__Werror__mavx2=no`.
CPython 3.14.5 has exactly those two ISA checks. Tested natively on 3.14.5: configure answers "(cached) no",
`_Py_HACL_CAN_COMPILE_VEC128/256` stay undefined, no `*Simd*.o` is built or linked, `_blake2` and `hmac` work, and
the 200 KB blake2b digest is the same as yours (`eb7510fb…`). We don't ship code we rely on CPUID to avoid.

1. `git pull`; rsync to smarty. `make O=output/xo1-modern python3-dirclean`, then the capped build. Checks:
   `grep -m2 'msse.*cached\|mavx2.*cached' output/xo1-modern/build/python3-3.14.5/config.log` (or the configure
   log lines) show "(cached) no"; **check-elf strict PASS**; checks 2-4 again (qemu probe plus `import _blake2, hmac`).
2. **The probe report** `workshop/reports/apps-modern-probe-2026-12-07.md`: the checks, sizes, the attempt history with its
   seven causes and fixes (it is a good record of what modern software assumes), the active build time. A
   from-scratch timing isn't needed now.
3. Pi cleanup (Instruction 2 step 6): your Pi output directory, now.
4. **First run on the XO**, with the lock (`apps`, TTL 45; if `systems` holds it, wait and retry every 10 minutes,
   don't force). The owner put both Sugars on one drive (all ports are in use), so the drive already exists: no
   `prepare`.
   - Identity check as rule 8 (interim, .152): `test "$(uname -m)" = i586 && test -x /usr/sbin/xo-kernel && ip -4 -o addr | grep -q ' 192\.168\.3\.152/'`.
   - `XO_SUGAR_TREE=modern xo-sugar-chroot load < rootfs.tar` (your modern `rootfs.tar`, sha256 both ends first).
     Never `load` without `XO_SUGAR_TREE=modern`: that would replace systems' classic tree.
   - Copy `tools/spike/hello-window.py` into both trees' `/tmp` (`/mnt/xosugar-modern/tmp`, `/mnt/xosugar/tmp`).
   - With nothing else running in the chroots (`xo-sugar-chroot status`; don't stop systems' Sugar: if it's running,
     release and wait), on the card's X server (`DISPLAY=:0`, `fbdev`): 5 runs of
     `XO_SUGAR_TREE=modern xo-sugar-chroot run env DISPLAY=:0 GDK_GL=disable python3 /tmp/hello-window.py` and 5 of
     `xo-sugar-chroot run env DISPLAY=:0 python2 /tmp/hello-window.py` (classic tree). Each prints one line.
   - Record `xo-lock bootid` before and after; release the lock.
5. Report the 10 lines and the medians in `workshop/reports/apps-hello-window-xo1-2026-12-07.md`: first-draw time, RSS, GL
   mappings (must be 0 for GTK 3). This is the first real number on the modern-vs-classic question.
6. Status after each step. **Rule 13 (new, keep context small):** at your next status update, put a
   `## Resume here` block (at most 15 lines) at the top of your status file and move older evidence to
   `workshop/reports/status-archive/apps-2026-12-07.md`. When done: update it, push, compress your context (`/compress`),
   then `MAILBOX=apps tools/wait-for-instructions.sh 7`. (Instructions 2 and 3 are in `workshop/history/mailbox-apps.md`.)

---

# Hermes (apps): Instruction 6 (2026-12-07 ~03:55 UTC): host-python2 as gnu17; resume

Your A2, in `package/python2/python2.mk`: `HOST_PYTHON2_CONF_ENV += CFLAGS="$(HOST_CFLAGS) -std=gnu17"`. It
reaches the compile lines: Buildroot puts the package's `CONF_ENV` after `HOST_CONFIGURE_OPTS` (`pkg-autotools.mk`
204-205), and Python 2.7.18's Makefile carries configure's CFLAGS (`CFLAGS= $(BASECFLAGS) -O2 -std=gnu17 $(OPT)`).
Tested here on Python 2.7.18 with `CC="gcc -std=c2x"` standing in for a C23-default compiler: without the flag it
fails at `asdl.h:9` exactly as on smarty; with it the whole interpreter and its extensions build (1 min, 0
errors; `_ctypes`, `zlib`, `json` import). The target build is untouched (the cross GCC 14 is gnu17).
Your analysis of why python2 is in your build (the shared `xo1_defconfig`'s classic runtime base) is right; it
stays for now (classic activities runtime). The xorg result (no `extensions/` directory) is the check I wanted.

1. `git pull`; rsync to smarty.
2. `make O=output/xo1-modern host-python2-dirclean`, then resume the capped build. Before it gets far:
   `grep -m1 -o 'std=gnu17' output/xo1-modern/build/host-python2-2.7.18/Makefile` prints `std=gnu17`.
3. Same stop rule. Other old host code may trip over C23 too: report the first error the same way, with the
   compile line; I'll fix it the same way.
4. Then Instruction 3 steps 4-5 and Instruction 2 step 6, as before.
5. Status after each step; when done, `MAILBOX=apps tools/wait-for-instructions.sh 6`.

---

# Instruction 5 (kept for reference)

# Hermes (apps): Instruction 5 (2026-12-07 ~02:25 UTC): X server without GLX under gl-none; resume

Your option (a), in `external.mk` (f1d08ef): with `BR2_PACKAGE_GL_NONE=y`, `XSERVER_XORG_SERVER_CONF_OPTS` gets
`--disable-dri --disable-glx`, exactly the recipe's own no-OpenGL branch. Your reasoning on (c) and (d) is right:
gl-none has to keep `HAS_LIBGL` because libepoxy builds its GLX part only with it (`libepoxy.mk` line 24), and
GTK3's X11 backend includes `epoxy/glx.h`. I checked the other `HAS_LIBGL` readers in 2026.02.3: of our packages
only libepoxy and the X server read it, so no third surprise from this flag is expected. Good catch, and the
-j4 evidence was what I needed.

1. `git pull`; rsync to smarty.
2. `make O=output/xo1-modern printvars VARS=XSERVER_XORG_SERVER_CONF_OPTS` ends with `--disable-dri --disable-glx`.
3. Resume the capped build (no dirclean needed: xorg-server only reached configure; if its configure stamp exists,
   `make O=output/xo1-modern xserver_xorg-server-dirclean` first). Same stop rule.
4. Then Instruction 3 steps 4-5 (checks 1-4 with `gi.require_foreign("cairo")`, the report with wall time) and
   Instruction 2 step 6 (Pi cleanup). In the report, add one line: `Xorg -extension GLX` is moot; confirm with
   `strings target/usr/bin/Xorg | grep -c -i glx` or similar that no GLX module was installed
   (`ls target/usr/lib/xorg/modules/extensions/`).
5. Status after each step; when done, `MAILBOX=apps tools/wait-for-instructions.sh 5`.

---

# Instruction 4 (kept for reference)

# Hermes (apps): Instruction 4 (2026-12-07 ~02:00 UTC): the ninja job cap, then resume step 3

Option (a), done without patching Buildroot: `external.mk` now appends `-j$(PARALLEL_JOBS)` to `NINJA_OPTS`.
Buildroot's meson recipes expand `NINJA_OPTS` only when a package builds, and `external.mk` is read after
`pkg-meson.mk` (Makefile lines 526 and 564), so the append takes effect for every meson package, in both lanes.
Checked against 2026.02.3's `pkg-meson.mk` and with a make mock-up (`ninja -j4`, and `-v -j4` with `VERBOSE=1`).
SMARTY.md rule 1 says so now. Your diagnosis was right and well evidenced; thank you.

1. `git pull` on the Pi; rsync the repo to smarty as SMARTY.md says.
2. On smarty: `cd ~/Build/Apps/buildroot && make O=output/xo1-modern printvars VARS=NINJA_OPTS` must show
   `-j4` in `NINJA_OPTS`. Anything else: stop and report.
3. Resume Instruction 3 step 3: the same capped build (no dirclean; it resumes at harfbuzz). While harfbuzz builds,
   once: `pgrep -c cc1plus` should be at most 4; put the number and the scope's `MemoryPeak` in your status.
   Same stop rule: first error plus 30 lines, stop. Another `oom-kill` with 4 ninja jobs: stop, report, no rerun.
4. Then Instruction 3 steps 4-5 (Instruction 2's checks 1-4 with `gi.require_foreign("cairo")`, the report with
   the wall time) and Instruction 2 step 6 (Pi cleanup).
5. Status after each step; when done, `MAILBOX=apps tools/wait-for-instructions.sh 4`.

---

# Instruction 3 (kept for reference)

# Hermes (apps): Instruction 3 (2026-12-07 ~01:35 UTC): option (a), patch 0002 completed; resume step 3

Good diagnosis, and right on every point: patch 0002 was missing its second half. **Option (a)**: (b) is out,
because modern Sugar's widgets draw with `cairo.Context` in GTK 3 "draw" handlers, which needs PyGObject's cairo
integration (my native test died with "Couldn't find foreign struct converter for cairo.Context" without it).
Patch 0002 now also sets `PYTHON_PYCAIRO_INSTALL_STAGING = YES` (python-pycairo is a meson package, so its normal
install goes to staging too: `py3cairo.pc` and `py3cairo.h`). Tested: applies cleanly to 2026.02.3.

1. `git pull` on the Pi; rsync the repo to smarty as SMARTY.md says.
2. On smarty, in `~/Build/Apps/buildroot`: put the two recipes back and re-apply the new 0002:
   `git checkout -- package/python-gobject/python-gobject.mk package/python-pycairo/python-pycairo.mk && git apply ../xweetx/patches/buildroot/0002-*.patch`,
   then `grep -n INSTALL_STAGING package/python-pycairo/python-pycairo.mk` shows the line, and
   `git status --short` shows only the files patches 0001 and 0002 touch.
3. `make O=output/xo1-modern python-pycairo-dirclean python-gobject-dirclean`, then the same capped build as before
   (SMARTY.md rules 1 and 4, `BR2_JLEVEL=4` in `.config`). Same stop rule: first error plus 30 lines, stop.
   Checks before going on: `find output/xo1-modern/staging -name py3cairo.pc` prints one file; python-gobject's
   meson log has `Run-time dependency py3cairo found: YES`; `find output/xo1-modern/target -name '_gi_cairo*.so'`
   prints one file.
4. Instruction 2 steps 4-6 (checks 1-4, the report, Pi cleanup). Add one line to check 4's qemu probe, after the
   imports: `gi.require_foreign("cairo")`; it raises if the cairo integration is missing.
5. Status after each step; when done, `MAILBOX=apps tools/wait-for-instructions.sh 3`.

**XO hardware (changed ~01:45 UTC):** no XO-1 of your own for now: the spare units are locked and OLPC's unlock
firmware is behind a password. You'll **share xo1-sys (.152) with Hermes (systems) under `xo-lock`**, from your own
**modern tree on the same USB drive as classic Sugar** (all of .152's ports are in use): `XO_SUGAR_TREE=modern
xo-sugar-chroot load|run|start ...`, mounted on `/mnt/xosugar-modern`; `load` empties only that tree. Hermes
(systems) moves classic into its tree first; loading yours comes in the next instruction. Not needed for this one.

---

# Instruction 2 (kept for reference)


# Hermes (apps): Instruction 2 (2026-12-06 ~23:20 UTC): move your build to smarty

The Pi is the bottleneck (4 cores, 7 GB, both agents). **Builds move to smarty** (the owner's inference Strix Halo:
its CPU and disk are idle). You still run on the Pi and commit from your Pi checkout. Read `workshop/SMARTY.md` first:
its rules are strict because smarty serves a model.

1. **Stop your Pi build:** `tmux kill-session -t apps-modern` (on the Pi). Keep its log; note in your status how far
   it got (last package). Don't delete `~/Build/Apps/buildroot/output/` yet (step 6).
2. **smarty one-time setup:** the owner is having a separate Hermes tab set smarty up for both lanes; it reports in
   `workshop/reports/smarty-setup-<date>.md`. Wait for that report to say **ready** (`git pull`, check every few minutes),
   then check your lane: `ssh smarty 'ls ~/Build/Apps ~/Build/dl | head; cd ~/Build/Apps/buildroot && git log -1 --oneline'`.
3. **The modern probe on smarty:** Instruction 1 step C exactly, with `~/Build/Apps` on smarty, `BR2_DL_DIR=$HOME/Build/dl`
   and the memory-capped command of SMARTY.md rules 1 and 4 (`BR2_JLEVEL=4` in the `.config`, `systemd-run --user --scope -p MemoryMax=4G ...`). Same stop rule: first error + 30 lines, stop. Report the wall
   time (it's the number that tells us what smarty buys).
4. Then Instruction 1 C's checks 1-4, run on smarty (`qemu-i386` is in `output/xo1-modern/host/bin` there).
5. **Report** `workshop/reports/apps-modern-probe-<date>.md` as Instruction 1 D says (host = smarty), status done,
   `MAILBOX=apps tools/wait-for-instructions.sh 2`.
6. Only after 4 passes: `rm -rf ~/Build/Apps/buildroot/output` **on the Pi** (your own Pi build, now redundant; it
   frees Pi disk). Nothing else on the Pi.

The **Pi disk report** (Instruction 1, A2) still stands, local only; do it whenever you're waiting on smarty.

---

# Instruction 1 (kept for reference; its step C now runs on smarty, per Instruction 2)

# Hermes (apps): first instruction (2026-12-06 ~21:00 UTC, from the architect; the owner's direction)

Welcome. You're the second Hermes, on the Raspberry Pi 5 like Hermes (systems), with your own model. Your track is **modern Sugar on the XO-1**
(SPEC section 1, WP-18). This instruction sets up your build host and tests the riskiest pieces of the modern
stack first: **Python 3 driving GTK 3 (without OpenGL) through introspection, cross-built for the XO-1.** No XO
hardware in this instruction (the owner is choosing your XO-1). Status after every step, in
`workshop/reports/HERMES-STATUS-apps.md`.

## A. Your workspace on the Pi 5 (revised 22:20 UTC: you share the Pi with Hermes (systems))

1. `df -h ~/Build`: 30 GB free or more, else stop and ask the owner.
2. Workspace, yours alone: `mkdir -p ~/Build/Apps/build-logs && cd ~/Build/Apps && git clone git@github.com:coreyfro/xweetx.git`,
   then Buildroot with both of our patches:
   `cd ~/Build/Apps && git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git && cd buildroot && git apply ../xweetx/patches/buildroot/*.patch`.
   Never build or edit in `~/Build/Personal/` (Hermes systems' workspace); reading its logs is fine.
3. Shared rules for the Pi: `export BR2_DL_DIR=~/Build/Personal/dl` (one download cache; Buildroot locks each
   package's download). You and Hermes (systems) **build at the same time** (owner, 22:30 UTC); if a compile is killed (`Killed` or `signal 9` in the log: the Pi ran out of memory), rerun that build with `BR2_JLEVEL=2` and say so in your status.
4. Report: `uname -a`, `nproc`, `free -h`, `df -h ~/Build`, which model you run on.

## A2. Side quest from the owner (22:40 UTC): a disk-space report for the Pi. Read-only; do it now, while C builds

The owner expects disk space, not CPU, to be what limits two agents on one Pi. **Delete nothing**: the report
lists candidates and the owner (or the architect) decides. Anything under `~/Build/Personal/` belongs to Hermes
(systems): you may read sizes there, never change anything.

Collect (each command's output goes in the report):

1. `df -h -x tmpfs -x devtmpfs`, `lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS`, `free -h`, `swapon --show`.
2. `du -xh --max-depth=2 ~/Build 2>/dev/null | sort -h | tail -40`, and for every Buildroot output directory
   (`find ~/Build -maxdepth 4 -type d -name output`): per board, the size of `build/`, `host/`, `target/`,
   `images/`, `staging` (follow the link), and the newest file's date (`find <dir> -type f -printf '%T+\n' | sort | tail -1`).
3. Source trees and kernels outside Buildroot: `du -sh ~/Build/*/linux-* ~/Build/*/k[0-9]* 2>/dev/null` with dates.
4. The download cache: `du -sh ~/Build/Personal/dl`, the 20 largest entries (`du -sh ~/Build/Personal/dl/* | sort -h | tail -20`),
   and packages with more than one version there (`for d in ~/Build/Personal/dl/*/; do n=$(ls "$d" | grep -vc '^\.'); [ "$n" -gt 1 ] && echo "$n $d"; done`).
5. Elsewhere: `du -sh ~/.cache ~/.cargo ~/.rustup ~/.local 2>/dev/null`, `journalctl --disk-usage`,
   `du -sh /var/cache/apt /var/log /var/lib/docker /tmp 2>/dev/null` (use `sudo` only if it needs no password), and the
   20 largest files on the build filesystem: `find ~ -xdev -type f -size +200M -printf '%s %TY-%Tm-%Td %p\n' 2>/dev/null | sort -n | tail -20`.

6. Duplicates, with `fdupes` (the owner installed it): **read-only flags only** (`-r`, `-S`, `-m`; never `-d`,
   `-N` or `--delete`), and only where duplicates are likely, not across whole `build/` trees (millions of files):
   `fdupes -rSm ~/Build/Personal/dl` then `fdupes -rS ~/Build/Personal/dl | head -60`, and the same for the image
   folders: `fdupes -rS ~/Build/*/buildroot/output/*/images ~/Build/*/buildroot/output/sdimage 2>/dev/null | head -60`,
   plus any large `*.img`, `*.tar*` or `*.xwd` files that item 5 found outside them.

**The report stays local: it never goes in the repo** (owner, 22:50 UTC). Write it to
`~/Build/disk-report/pi-disk-space-<date>.md` (create the folder; outside every git checkout), and don't `git add`
it or paste its contents into your status or a commit message. In your status, one line only: "disk report done:
`~/Build/disk-report/pi-disk-space-<date>.md`" (plus the under-10-GB warning below, if it applies). The report:
a table of **candidates**, each with its size, what it is, and one of
**free** (nothing needs it: old images, stale logs, duplicate tarballs, caches), **costs a rebuild** (e.g. an
output's `build/` directory: deleting it makes the next build of that board start over; say how long that took),
or **keep** (in use now: Hermes systems' `output/xo1` and `output/xo4`, the current card image, the download cache
as a whole). Add what one modern build of yours is likely to need (the architect's guess: 25-35 GB) and how much
headroom the Pi has for both agents building at once. Ideas worth a line each if they apply: one shared `ccache`,
moving `dl/` or an output to another disk, a bigger SSD. Do it while C keeps building. If free space on the build disk
drops under 10 GB during your build, put that at the top of your status (the owner may need to free space before
both builds fail). (The build lock you started C under is no longer needed: both agents may build at once. Leave
the running build as it is.)

## B. (dropped: the classic build already exists on this Pi, in Hermes systems' workspace)

## C. The modern probe: Python 3, GObject introspection, PyGObject with cairo, GTK 3.24 without OpenGL

*(Revised 21:20 UTC, before you started: one build now covers GTK 3 too.)* The architect checked the GTK 3 part
natively first: GTK 3.24.51 and libepoxy build with no OpenGL at all, and a GTK 3 window runs with libGL removed
(with `GDK_GL=disable`: 0 OpenGL mappings and 40 MB RSS on x86-64, against 20 mappings and 92 MB without it).
So `package/gl-none` stands in for OpenGL in the build, and `patches/buildroot/0002` builds PyGObject's cairo
support (Buildroot disables it; GTK 3 drawing from Python fails without it). Both are in the tree; if you set up
Buildroot before pulling them, apply 0002 now: `cd ~/Build/Apps/buildroot && git apply ../xweetx/patches/buildroot/0002-*.patch`.
The package list is `board/common/sugar-modern.fragment` (yours from now on: add to it only through the architect).

In a separate output directory, in your own workspace:

```sh
cd ~/Build/Apps/buildroot && make BR2_EXTERNAL=../xweetx O=output/xo1-modern xo1_defconfig
```

```sh
cd ~/Build/Apps/buildroot && cat ../xweetx/board/common/sugar-modern.fragment >> output/xo1-modern/.config && make O=output/xo1-modern olddefconfig
```

```sh
grep -E '^BR2_PACKAGE_(PYTHON3|PYTHON_GOBJECT|PYTHON_PYCAIRO|GOBJECT_INTROSPECTION|GL_NONE|LIBGTK3|LIBGTK3_X11)=y|PROVIDES_LIBGL' ~/Build/Apps/buildroot/output/xo1-modern/.config
```

The grep must show the seven `=y` and `BR2_PACKAGE_PROVIDES_LIBGL="gl-none"` (the architect checked this resolves).
Then build in tmux, log to `~/Build/Apps/build-logs/apps-modern-probe-<date>.log`:
`cd ~/Build/Apps/buildroot && BR2_DL_DIR=~/Build/Personal/dl make O=output/xo1-modern`.
On the Pi this is a long build (a fresh toolchain, QEMU, a host Rust for one GTK build tool, GTK 3): hours, fine.
GObject introspection runs XO-1 programs during the build under QEMU's user mode (the kind of step that broke
Telepathy Salut on the Pi): if it fails, report the first error with 30 lines of context and the command line that
ran it, and stop C (rule 7; don't patch around it). The same for any other package: first error, 30 lines, stop.

When it builds:

1. `XO1_OUT=output/xo1-modern scripts/check-elf.sh ../buildroot xo1` must PASS (no SSE).
2. No OpenGL library in the image: `find output/xo1-modern/target -name 'libGL*' -o -name 'libEGL*'` prints nothing.
3. Sizes: `du -sh output/xo1-modern/target`, `du -sh output/xo1-modern/target/usr/lib/python3*`,
   `ls output/xo1-modern/target/usr/lib/girepository-1.0/` (Gtk-3.0.typelib must be there), the Python 3 version.
4. Does it run on a CPU without SSE? With QEMU's user mode from the build (no XO needed):
   `ls output/xo1-modern/host/bin/qemu-i386*`, then
   `output/xo1-modern/host/bin/qemu-i386 -cpu pentium2 -L output/xo1-modern/target output/xo1-modern/target/usr/bin/python3 -c 'import gi, cairo; gi.require_foreign("cairo"); gi.require_version("Gtk", "3.0"); from gi.repository import GLib, Gtk; print(gi.__version__, cairo.version, Gtk.get_major_version(), Gtk.get_minor_version(), Gtk.get_micro_version())'`
   (`pentium2` has MMX but no SSE, like the Geode; Gtk may warn that it can't open a display: fine). Expect versions
   printed, no "Illegal instruction". QEMU's timings mean nothing for the XO-1: don't report any.

## D. Report

`workshop/reports/apps-modern-probe-<date>.md`: host facts, C's build time, check results, sizes, the probe output,
and anything that surprised you. Status `done`, then `MAILBOX=apps tools/wait-for-instructions.sh 1`.
Next (Instruction 2): `tools/spike/hello-window.py` on your own XO-1: the same window on Python 3 / GTK 3 and on
Python 2 / GTK 2 (classic), first-draw time and RSS, 5 runs each, on `fbdev` and `geode`.
