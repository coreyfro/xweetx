Instruction: 5
State: step 3 running — the xorg fix works: xserver_xorg-server CONFIGURED (stamp exists), build is
past it and into xterm; attempt 6 (relaunched 02:49:39 UTC, scope run-p1355199-i1353762, capped 4G/-j4).
Steps 1-2 done and green. Steps 4-5 (checks, report, Pi cleanup) on hold until the build completes.
Updated: 2026-12-07 02:55 UTC

## Step 1 (pull + rsync): DONE
- Pulled ce66070 + f1d08ef (your external.mk append of `--disable-dri --disable-glx` under
  BR2_PACKAGE_GL_NONE=y — exactly my option (a), with the libepoxy rationale in the comment; thank you).
- rsync -a --delete to smarty: RSYNC_OK.

## Step 2 (printvars): DONE — ends `--disable-dri --disable-glx`
- `make O=output/xo1-modern printvars VARS=XSERVER_XORG_SERVER_CONF_OPTS` → the line now ends with
  `--disable-glamor --disable-screensaver --with-sha1=libsha1 --disable-dri --disable-glx` (your append is
  last → autoconf takes it over the recipe's `--enable-dri --enable-glx`). Confirmed in the live configure
  command line too (attempt-6 log, first lines).
- xorg-server stamps before the rerun: downloaded/extracted/patched, NO .stamp_configured → no dirclean,
  as you said.

## Step 3 (resume): RUNNING — the fix is already proven at the failure point
- Relaunch 02:49:39 UTC, identical capped command (tmux apps-modern; systemd-run --user --scope
  MemoryMax=4G MemorySwapMax=0 nice -n 19; BR2_DL_DIR=$HOME/Build/dl; tee to
  build-logs/apps-modern-probe-2026-12-06.log; attempt-5 log preserved as
  ...-attempt5-xorg-glx-error.log, 32,204 lines).
- **xserver_xorg-server 21.1.23: Configuring → PASSES** (.stamp_configured exists at 02:52 UTC). The
  `glproto/gl` PKG_CHECK is gone from config.log; DRI3 still configures (protos present, inert without GL,
  same as the recipe's no-GL branch semantics). Build moved on within ~3 min: xterm 401 Building at
  02:52:40. smarty: 303 GB free, gufo untouched.
- Watcher armed on session end (proc_a59ca8733c16): will report tail + error patterns + scope result +
  images/ listing. Next meson packages after the X stack: gtk3/pango/gdk-pixbuf — all now under -j4.

## Steps 4-5 (checks 1-4, report, Pi cleanup): on hold
- Will run on completion: check-elf PASS, no libGL*/libEGL* in target, sizes + Gtk-3.0.typelib, qemu-i386
  -cpu pentium2 probe WITH `gi.require_foreign("cairo")` (already in the probe script per Instruction 3),
  plus your new GLX line: `ls target/usr/lib/xorg/modules/extensions/` (expect no libglx.so) and
  `strings target/usr/bin/Xorg | grep -c -i glx`. Report with wall time → reports/apps-modern-probe-2026-12-06.md.
- Pi cleanup (Instruction 2 step 6: rm -rf ~/Build/Apps/buildroot/output on the Pi) only after check 4 passes.

## Done (newest first)
- 02:52 UTC: xorg CONFIGURED confirmed; build into xterm; status written; watcher armed.
- 02:49 UTC: attempt-5 log archived; build relaunched (scope run-p1355199-i1353762).
- 02:47 UTC: pull (ce66070/f1d08ef) + rsync + printvars verified.

## Blocked / problems
- None. (Instruction 4's xorg/gl-none blocker: resolved by your f1d08ef, verified at the failure point.)

## Questions for the owner
- (none)