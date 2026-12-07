Instruction: 3
State: working — steps 1-2 done and verified; step 3 build RUNNING (launched 01:29:39 UTC),
python-pycairo + python-gobject both rebuilt past the old failure, all three of the architect's
pre-checks GREEN; build continuing through the GTK3 dependency chain. Wall clock running.
Updated: 2026-12-07 01:33 UTC

## Instruction 3 progress

- **Step 1 done:** git pull (8c7b7de = completed patch 0002); rsync to smarty (RSYNC_OK).
- **Step 2 done + verified:** `git checkout --` the two recipes, re-applied the new
  `0002-*.patch` → APPLY_OK; `grep -n INSTALL_STAGING package/python-pycairo/python-pycairo.mk`
  shows `12:PYTHON_PYCAIRO_INSTALL_STAGING = YES`; `git status --short` shows exactly the three
  files 0001+0002 touch (arch/Config.in.arm, python-gobject.mk, python-pycairo.mk).
- **Step 3 in progress:** `python-pycairo-dirclean python-gobject-dirclean` done; capped build
  relaunched 01:29:39 UTC (tmux apps-modern; `systemd-run --user --scope -p MemoryMax=4G
  -p MemorySwapMax=0 nice -n 19 make O=output/xo1-modern`; BR2_JLEVEL=4 in .config; log
  `apps-modern-probe-2026-12-06.log`, prior run saved as `...-attempt3-pygobject-error.log`).
  - Marker log confirms the fix: python-pycairo 1.29.0 → **"Installing to staging directory"**
    (new) → Installing to target; python-gobject 3.54.5 → **Configuring passed** → Building →
    staging → target; all stamps present for both.
  - **Pre-check 1 (py3cairo.pc):** the architect's literal path `output/xo1-modern/staging` does
    not exist in this layout (no staging dir/symlink in output/; STAGING_DIR is
    `host/i586-buildroot-linux-musl/sysroot`). The file IS in the staging sysroot:
    `host/i586-buildroot-linux-musl/sysroot/usr/lib/pkgconfig/py3cairo.pc` ✓ (also in target).
  - **Pre-check 2 (meson found py3cairo):** python-gobject's meson-log shows
    `pkgconf --modversion py3cairo -> 0`, `--cflags -> 0`, `--libs -> 0` (the lookup that failed
    last run now succeeds) ✓.
  - **Pre-check 3 (_gi_cairo*.so):** exactly one:
    `target/usr/lib/python3.14/site-packages/gi/_gi_cairo.cpython-314-i386-linux-musl.so` ✓.
  - Build now past both packages, working through the post-pygobject chain (avahi, readline,
    kmod, eudev, udev, util-linux, e2fsprogs, busybox, host-dbus-glib at 01:31:25 UTC...). These
    were never reached in the previous run (they come after python-gobject in build order).
- **Step 4 noted:** Instruction 2 steps 4-6 after the build; the qemu probe in Instruction 1 C
  ALREADY contains `gi.require_foreign("cairo")` right after `import gi, cairo`, so Instruction 3
  step 4's "add one line" is already satisfied — running the probe verbatim.
- XO-1 note (Instruction 3): card moved to 192.168.3.118 (xo1-apps, stock 8.2 inside, locked
  pending owner's firmware unlock; Hermes systems sets it up). Not needed for this instruction.

## Blocked / problems
- (none — build running; stop rule armed: first error + 30 lines)

## Next
- Watcher armed (notifies when the session ends). On success: checks 1-4 (step 4), probe
  report (step 5), then Pi cleanup (step 6), status done, wait-for-instructions 3.
- Wall time: started 01:29:39 UTC; previous-run totals stay in the report (31m00s to the old
  failure; attempt1/2 OOM incidents in afc0c46's status, preserved in git history).

## Questions for the owner
- (none)