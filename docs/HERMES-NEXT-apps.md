Instruction: 1

# Hermes (apps): first instruction (2026-12-06 ~21:00 UTC, from the architect; the owner's direction)

Welcome. You're the second Hermes, on the owner's second Strix Halo. Your track is **modern Sugar on the XO-1**
(SPEC section 1, WP-18). This instruction sets up your build host and tests the riskiest pieces of the modern
stack first: **Python 3 driving GTK 3 (without OpenGL) through introspection, cross-built for the XO-1.** No XO
hardware in this instruction (the owner is choosing your XO-1). Status after every step, in
`reports/HERMES-STATUS-apps.md`.

## A. Your Strix Halo as a build host

1. Setup as in `docs/HERMES-APPS-START.md` section 1. The owner adds this machine's GitHub SSH key (ask under
   *Questions for the owner* if `git push` is refused).
2. Report the host: `uname -a`, `nproc`, `free -g`, `df -h ~/Build/Personal`, the distro, and which model you run on
   (you share this machine with your own LLM: run builds as `nice -n 19` so you stay responsive).

## B. The classic build, to prove the host (frozen track: build it, change nothing)

`docs/HERMES-APPS-START.md` section 2 as written, in `output/xo1` (with `nice -n 19` in front of `make`). It
includes Sugar 0.96 with Telepathy and Avahi. Then the three checks:
`scripts/check-elf.sh ../buildroot xo1`, `scripts/qemu-test-xo1.sh ...`, `scripts/qemu-sugar-xo1.sh ...`: all PASS.
Report the wall-clock build time and `du -sh output/xo1/target` (the Pi 5 took about 1.5 h). A package that fails
on this host but builds on the Pi: the first error with 30 lines of context, then stop B and carry on with C.

## C. The modern probe: Python 3, GObject introspection, PyGObject with cairo, GTK 3.24 without OpenGL

*(Revised 21:45 UTC, before you started: one build now covers GTK 3 too.)* The architect checked the GTK 3 part
natively first: GTK 3.24.51 and libepoxy build with no OpenGL at all, and a GTK 3 window runs with libGL removed
(with `GDK_GL=disable`: 0 OpenGL mappings and 40 MB RSS on x86-64, against 20 mappings and 92 MB without it).
So `package/gl-none` stands in for OpenGL in the build, and `patches/buildroot/0002` builds PyGObject's cairo
support (Buildroot disables it; GTK 3 drawing from Python fails without it). Both are in the tree; if you set up
Buildroot before pulling them, apply 0002 now: `cd ~/Build/Personal/buildroot && git apply ../xweetx/patches/buildroot/0002-*.patch`.
The package list is `board/common/sugar-modern.fragment` (yours from now on: add to it only through the architect).

In a separate output directory, so B stays intact:

```sh
cd ~/Build/Personal/buildroot && make BR2_EXTERNAL=../xweetx O=output/xo1-modern xo1_defconfig
```

```sh
cd ~/Build/Personal/buildroot && cat ../xweetx/board/common/sugar-modern.fragment >> output/xo1-modern/.config && make O=output/xo1-modern olddefconfig
```

```sh
grep -E '^BR2_PACKAGE_(PYTHON3|PYTHON_GOBJECT|PYTHON_PYCAIRO|GOBJECT_INTROSPECTION|GL_NONE|LIBGTK3|LIBGTK3_X11)=y|PROVIDES_LIBGL' ~/Build/Personal/buildroot/output/xo1-modern/.config
```

The grep must show the seven `=y` and `BR2_PACKAGE_PROVIDES_LIBGL="gl-none"` (the architect checked this resolves).
Then build in tmux, log to `build-logs/apps-modern-probe-<date>.log`: `nice -n 19 make O=output/xo1-modern`.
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

`reports/apps-modern-probe-<date>.md`: host facts, B's and C's build times, check results, sizes, the probe output,
and anything that surprised you. Status `done`, then `MAILBOX=apps tools/wait-for-instructions.sh 1`.
Next (Instruction 2): `tools/spike/hello-window.py` on your own XO-1: the same window on Python 3 / GTK 3 and on
Python 2 / GTK 2 (classic), first-draw time and RSS, 5 runs each, on `fbdev` and `geode`.
