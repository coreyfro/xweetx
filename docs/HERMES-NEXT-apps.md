Instruction: 1

# Hermes (apps): first instruction (2026-12-06 ~21:00 UTC, from the architect; the owner's direction)

Welcome. You're the second Hermes, on the owner's second Strix Halo. Your track is **modern Sugar on the XO-1**
(SPEC section 1, WP-18). This instruction sets up your build host and tests the riskiest piece of the modern
stack first: **Python 3 driving GObject libraries through introspection, cross-built for the XO-1.** No XO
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

## C. The modern probe: Python 3 + PyGObject + GObject introspection, for the XO-1

In a separate output directory, so B stays intact:

```sh
cd ~/Build/Personal/buildroot && make BR2_EXTERNAL=../xweetx O=output/xo1-modern xo1_defconfig
```

```sh
cd ~/Build/Personal/buildroot && printf 'BR2_PACKAGE_PYTHON3=y\nBR2_PACKAGE_PYTHON_GOBJECT=y\nBR2_TARGET_ROOTFS_TAR=y\n' >> output/xo1-modern/.config && make O=output/xo1-modern olddefconfig
```

```sh
grep -E '^BR2_PACKAGE_(PYTHON3|PYTHON_GOBJECT|GOBJECT_INTROSPECTION|HOST_QEMU_LINUX_USER_MODE)=' ~/Build/Personal/buildroot/output/xo1-modern/.config
```

The grep must show all four `=y`. Then build in tmux, log to `build-logs/apps-modern-probe-<date>.log`:
`nice -n 19 make O=output/xo1-modern`. GObject introspection runs XO-1 programs during the build under QEMU's
user mode (the kind of step that broke Telepathy Salut on the Pi): if it fails, report the first error with 30
lines of context and the command line that ran it, and stop C (rule 7; don't patch around it).

When it builds:

1. `XO1_OUT=output/xo1-modern scripts/check-elf.sh ../buildroot xo1` must PASS (no SSE).
2. Sizes: `du -sh output/xo1-modern/target`, `du -sh output/xo1-modern/target/usr/lib/python3*`,
   `ls output/xo1-modern/target/usr/lib/girepository-1.0/`, the Python 3 version.
3. Does it run, on a CPU without SSE? With QEMU's user mode from the build (no XO needed):
   `ls output/xo1-modern/host/bin/qemu-i386*`, then
   `output/xo1-modern/host/bin/qemu-i386 -cpu pentium2 -L output/xo1-modern/target output/xo1-modern/target/usr/bin/python3 -c 'import gi; from gi.repository import GLib, GObject; print(gi.__version__, GLib.MAJOR_VERSION, GLib.MINOR_VERSION)'`
   (`pentium2` has MMX but no SSE, like the Geode). Expect versions printed, no "Illegal instruction". QEMU's
   timings mean nothing for the XO-1: don't report any.

## D. Report

`reports/apps-modern-probe-<date>.md`: host facts, B's and C's build times, check results, sizes, the probe output,
and anything that surprised you. Status `done`, then `MAILBOX=apps tools/wait-for-instructions.sh 1`.
Next (Instruction 2, the architect is writing it now): GTK 3.24 without OpenGL, then the first Python 3/GTK3
window on your own XO-1 beside the same window in Python 2/GTK2.
