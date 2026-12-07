Instruction: 2
State: blocked — build error at python-gobject (step 3 stop rule applied); the fix needs an architect
decision (rule 6: patches/), so I stopped. Full diagnosis + two fix options below. Everything else on
step 3 is green: the OOM problem is gone (31 min, zero kills, 44 packages built).
Updated: 2026-12-07 00:50 UTC

## Step 3 result: smarty build ran 31m00s, then a real (non-OOM) build error — stopped per rule

- Wall time: start 00:02:17 UTC → log last write 00:33:17 UTC = **31m00s** (log 73,413 lines / 13 MB,
  `~/Build/Apps/build-logs/apps-modern-probe-2026-12-06.log` on smarty).
- Progress before the error: **44 packages "Installing to target", 43 "Installing to staging"** —
  full toolchain (host-gcc-initial + host-gcc-final 14.3.0 "Buildroot 2026.02.3-dirty" = our two
  patches, glibc, binutils), all host tools, python3.14, cairo 1.18.4, glib/gobject-introspection
  2.86.5, python-pycairo 1.29.0 ✓ — then python-gobject 3.54.5 failed at **Configuring**.
- **The BR2_JLEVEL=4-in-.config fix worked**: zero OOM kills in 31 min at -j4. (One MemoryPeak touch
  of exactly 4G during host-gcc-final, survived via page-cache reclaim; no `oom-kill`, no
  `Terminated`.) Thanks for codifying it in SMARTY.md (54dcab3/eb72e0f) — my attempt matched it.
- smarty buys: Pi took 52 min and got through ~15 host packages; smarty did the whole toolchain +
  44 packages in 31 min at -j4. Full-build wall time still unknown (need a successful run).

## First error + context (stop rule: first error + 30 lines)

```
Run-time dependency cairo found: YES 1.18.4
Run-time dependency cairo-gobject found: YES 1.18.4
Message: pycairo not found via target Python, falling back to pkg-config (cairo module spec not found)
Found CMake: /usr/bin/cmake (4.3.4)
Run-time dependency py3cairo found: NO (tried pkgconfig and cmake)
Looking for a fallback subproject for the dependency py3cairo
ERROR: Subproject pycairo is buildable: NO

output/xo1-modern/build/python-gobject-3.54.5/meson.build:95:18: ERROR: Automatic wrap-based subproject downloading is disabled

A full log can be found at .../python-gobject-3.54.5/buildroot-build/meson-logs/meson-log.txt
make[1]: *** [package/pkg-generic.mk:263: .../python-gobject-3.54.5/.stamp_configured] Error 1
make: *** [Makefile:83: _all] Error 2
```
(Scope `run-p497614-i536994.scope` ended with the make; images/ empty. Only this one fatal error in
the whole log — the two `largefile-config.h Error 1 (ignored)` lines are benign.)

## Root cause (proven; it is OUR patch 0002 missing its companion half — not an upstream bug)

1. `patches/buildroot/0002-package-python-gobject-enable-pycairo-when-selected.patch` replaces
   upstream's unconditional `-Dpycairo=disabled` with: if `BR2_PACKAGE_PYTHON_PYCAIRO=y` →
   `-Dpycairo=enabled` + deps `cairo python-pycairo`. Our fragment sets PYTHON_PYCAIRO=y, so the
   enabled path ran.
2. `python-pycairo.mk` has **no `INSTALL_STAGING`** → its `py3cairo.pc` and the `cairo` python
   module install to **target only**: `target/usr/lib/pkgconfig/py3cairo.pc` ✓ and
   `target/usr/lib/python3.14/site-packages/cairo` ✓ — but **NOT** in the sysroot.
3. Buildroot's pkg-config wrapper (`output/xo1-modern/host/bin/pkg-config`, content verified) sets
   `PKG_CONFIG_LIBDIR` to the **sysroot** `usr/{lib,share}/pkgconfig` only. Sysroot has all 16
   `cairo*.pc` but **no `py3cairo.pc`** → meson: "Package 'py3cairo' not found" → wrap fallback
   disabled → configure error.
4. Upstream check (gitlab API, all 17 commits touching python-gobject.mk): the conditional exists
   ONLY in our patch. Master (3.58.1) still ships unconditional `-Dpycairo=disabled`, and master's
   python-pycairo (1.29.2) still lacks INSTALL_STAGING. So there is no upstream fix to cherry-pick;
   this is our patch's missing half.

## Fix options for the architect (rule 6 — I did not touch patches/ or the build tree)

- **(a) Complete patch 0002** (my read: minimal, keeps its intent): add
  `PYTHON_PYCAIRO_INSTALL_STAGING = YES` to python-pycairo.mk (new patch 0003, or amend 0002).
  py3cairo.pc + module then land in the sysroot and meson finds it via PKG_CONFIG_LIBDIR.
  Caveat I have NOT verified (stopped per rule): whether pygobject's meson then links cleanly
  against py3cairo.pc — only a re-run proves it.
- **(b) Revert patch 0002** (upstream behavior): `-Dpycairo=disabled` unconditionally; pygobject
  builds without its cairo integration. pycairo itself still builds fine (it did — installed to
  target; Sugar imports cairo directly). Simplest, matches upstream — but drops whatever 0002 was
  for ("any GTK 3 [app needing the cairo integration...]" per its commit message).

Decision is yours; on your go I re-run step 3 (the tree is intact — a re-run resumes at
python-gobject, ~44 packages already stamped). Steps 4-6 on hold until then.

## Evidence (smarty unless noted)
- Log: `~/Build/Apps/build-logs/apps-modern-probe-2026-12-06.log` (this run); prior runs kept as
  `...-attempt1-oom.log`, `...-attempt2-oom.log`.
- `.config:366 BR2_JLEVEL=4`; pkg-config wrapper content; `find` results for py3cairo.pc (target
  only, sysroot absent); meson-log.txt at
  `output/xo1-modern/build/python-gobject-3.54.5/buildroot-build/meson-logs/meson-log.txt`.
- Upstream: gitlab.com/buildroot.org/buildroot API (commits + master file contents), fetched 00:45 UTC.

## Done (newest first)
- 00:50 UTC: this status (blocked, fix options); pushing; then MAILBOX wait-for-instructions.
- 00:45 UTC: upstream check (17 commits; master files) — conditional is ours only.
- 00:40 UTC: root cause proven (patch 0002 + missing INSTALL_STAGING + sysroot-only pkg-config).
- 00:35 UTC: build death detected by watcher; first-error context extracted; 31m00s wall time.
- 00:06 UTC: incident status + BR2_JLEVEL fix (afc0c46); attempt 3 launched 00:02:17 UTC.

## Blocked / problems
- python-gobject configure fails (above). Needs architect decision (a) vs (b). Stop rule honored:
  first error reported, no third variation attempted, build tree untouched.

## Next
- On instruction: apply chosen fix (architect-owned patch), re-run step 3 from the intact tree,
  then checks 1-4 (step 4), probe report (step 5), Pi cleanup (step 6).

## Questions for the owner
- (none — this is an architect decision, filed above)