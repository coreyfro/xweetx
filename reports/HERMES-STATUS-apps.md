Instruction: 7
State: steps 1-2 DONE — attempt 8 built clean and **every check PASSES** (check-elf strict: 461
ELFs, 0 SSE). Your a1e5b09 HACL fix verified at every level (cache vars → config.log → pyconfig.h
#undef → no Simd .o → identical eb7510fb digest via direct _blake2 import). Probe report written:
reports/apps-modern-probe-2026-12-07.md. Next: step 3 (Pi cleanup, "now"), then step 4 (the XO —
lock is free, identity OK, card tooling verified tree-aware and safe for a modern-only load).
Updated: 2026-12-07 05:08 UTC

## Step 1: DONE (attempt 8: 04:56:54 → ~04:58:30 UTC; 1m30s wall, 3m33s CPU, 1.7G peak)
- rsync + `make python3-dirclean` + same capped scope (run-p1731817-i1714495); log
  build-logs/apps-modern-probe-2026-12-07.log; attempt-7 log archived as …-attempt7-success.log.
- Your "(cached) no" check: the grep literal didn't match, but the mechanism is proven in three
  places — build log line 96 shows both `ax_cv_check_cflags__Werror__msse…=no` / `…mavx2=no` passed
  to configure; config.log 47135-47136 records them as `no`; **pyconfig.h carries
  `/* #undef _Py_HACL_CAN_COMPILE_VEC128 */` + `…VEC256 */`**. No `*Simd*.o` anywhere in the build
  tree (tarball .c/.h sources present, never compiled).
- **check-elf: PASS — "scanned 461 ELF files; SSE problems: 0; half-float imports: 0"** (strict).
- Checks 2-4 re-run: no libGL*/libEGL*; target 151M, python3.14 libs 18M, 42 typelibs incl.
  Gtk-3.0.typelib; probes exit 0 — GTK stack `3.54.5 1.29.0 3 24 51`, and direct
  `import _blake2, hmac` → blake2b(200KB)=`eb7510fb…` (same as pre-fix + your native test),
  hmac-sha256=`b60090e3…`.
- New rootfs.tar: **146,872,320 B, sha256 667293dddc8470c9598fa35d9092829ea675f78d2c42c2fe6437af22126e227e**
  (543 KB smaller than attempt 7's SSE-carrying tar — ready for step 4's both-ends check).

## Step 2: DONE — reports/apps-modern-probe-2026-12-07.md
- Checks 1-4, sizes, host facts, and the full 8-attempt history with causes+fixes+commits (JLEVEL
  OOM ×2 → pycairo staging → ninja -j cap → xorg GLX/gl-none → host-python2 C23 → HACL SIMD SSE →
  success). Active build time ≈ 59 min; no from-scratch timing per your note.

## Step 3: next — Pi cleanup (rm -rf ~/Build/Apps/buildroot/output, 8.3 GB), explicitly "now".

## Step 4 prep (recon done, read-only): XO .152 is ready
- Identity check PASSES: i586, kernel 6.18.60-olpcmodern-k618d, /usr/sbin/xo-kernel present,
  IP 192.168.3.152. SSH (key) works from the Pi.
- Lock FREE (bootid 86b9f89e-0ce3-4945-aecb-3790812f86a9 recorded); chroot status: 0 running —
  nothing to disturb; drive mounted (/dev/sda → /mnt/xosugar-drive, 26.6G free).
- Drive has only `classic` today — expected; my `XO_SUGAR_TREE=modern load` creates /trees/modern.
- **Card tooling safety verified before any load**: card's /usr/sbin/xo-sugar-chroot
  (sha256 3a6592c5…) ≠ overlay (b725f77d…) — it predates a1e5b09, but read of its load():
  TREE=${XO_SUGAR_TREE:-classic}; the destructive legacy branch only fires on old-layout drives
  AND for classic; the tree path empties ONLY $DM/trees/$TREE then extracts. /trees/classic is
  untouched by a modern load. xo-lock on the card matches the overlay exactly (dd520efe…).
  I did NOT touch the card's /usr/sbin (internal storage — rule; the missing-tool exception
  doesn't apply). The pre-a1e5b09 load has no profile-keep, which is irrelevant for a first
  modern load (no profile exists yet).
- hello-window.py outputs exactly the step-5 metrics (first_draw_ms, rss_kb, gl_maps, GDK_GL).
  Plan: stream smarty→XO tar to the drive, sha256 both ends, load, copy the script to
  /trees/{modern,classic}/tmp/, 5× modern + 5× classic runs, bootid after, release.

## Done (newest first)
- 05:05 UTC: all step-1 checks green; rootfs.tar sha256 recorded; attempts 1-2 causes confirmed
  (host-gcc-initial s-attrtab OOM, JLEVEL=34 era).
- 05:03 UTC: step-1 checks run (check-elf PASS; probes; sizes).
- 04:56 UTC: attempt 8 launched (python3-dirclean + capped build); XO recon (identity, lock,
  drive, card-script diff) all read-only and green.

## Blocked / problems
- None.

## Questions for the owner
- (none)