Instruction: 3
State: blocked — step 3's build hit a THIRD memory death (oom-kill, harfbuzz, 01:32:30 UTC), but a
different mechanism than the JLEVEL bug: **meson/ninja packages never receive the -j cap at all**.
Mechanism proven; per SMARTY.md rule 1 ("Result: oom-kill → stop and report; never raise MemoryMax
without the owner") I stopped — no rerun, no variation. The fix is a shared-file decision (rule 6):
options below, my recommendation included. Steps 1-2 of Instruction 3 are done and the patch-0002
fix is PROVEN (pycairo+pygobject rebuilt, all 3 pre-checks green).
Updated: 2026-12-07 01:45 UTC

## What happened (Instruction 3, step 3 run)

- Build ran 01:29:39 → 01:32:30 UTC (3m51s). It first re-proved the patch-0002 fix: python-pycairo
  rebuilt WITH "Installing to staging directory", python-gobject passed Configuring and installed to
  staging+target; then avahi, readline, kmod, eudev, udev, util-linux, e2fsprogs, busybox,
  host-genimage all built+installed ✓ — then **harfbuzz 12.3.2 was OOM-killed** mid-Build
  (ninja [17/107], `hb-ot-shaper-hebrew.cc.o`).
- Scope `run-p939180-i565096.scope`: **Result=oom-kill, MemoryPeak=4294967296** (exactly the 4G
  cap). Log preserved: `apps-modern-probe-2026-12-06-attempt4-harfbuzz-oom.log` (16,671 lines).
- First fatal error (stop-rule evidence):
```
[16/107] Compiling C++ object src/libharfbuzz.so.0.61232.0.p/hb-ot-shaper-hangul.cc.o
[17/107] Compiling C++ object src/libharfbuzz.so.0.61232.0.p/hb-ot-shaper-hebrew.cc.o
ninja: build stopped: interrupted by user.
make[1]: *** [package/pkg-generic.mk:273: .../harfbuzz-12.3.2/.stamp_built] Terminated
make: *** [Makefile:83: _all] Terminated
```
- gufo untouched (alive, RSS ~10 GB); smarty 10 GB free after; no other lane building on smarty
  (`~/Build/Personal/build-logs` empty).

## Mechanism (proven in the tree — meson packages bypass BR2_JLEVEL entirely)

1. `package/pkg-meson.mk:30`: `NINJA_OPTS = $(if $(VERBOSE),-v)` — and the build invocations
   (lines 206/211) are `$(NINJA) $(NINJA_OPTS) $$(PKG_NINJA_OPTS) -C .../buildroot-build`:
   **no `-j` is ever passed to ninja**. Ninja's default parallelism = nproc+2 = **34** on smarty.
2. Who DOES pass PARALLEL_JOBS: `package/pkg-cmake.mk`, `package/pkg-golang.mk`,
   `package/pkg-waf.mk`, `package/Makefile.in` (the make-based inner builds). **pkg-meson.mk is
   absent from that list** — so `BR2_JLEVEL=4` caps gcc/autotools/kconfig packages but NOT
   meson/ninja ones.
3. Consistent with everything observed: make-based packages were fine at -j4 (attempt 3 passed
   host-gcc-initial AND host-gcc-final; this run's util-linux/e2fsprogs/busybox fine); the light
   meson packages (cairo, glib, gobject-introspection, pycairo, python-gobject) survived 34 jobs
   by unit-weight luck; harfbuzz's 34 × template-heavy C++ ≈ 4G anonymous → OOM at the cap.
4. **Risk surface still ahead:** libgtk3, libglib2, pango, gdk-pixbuf are all meson (verified:
   `$(eval $(meson-package))`). gtk3 especially is a large build — it may or may not survive 34
   jobs; unknown until run. 191 meson packages exist in the tree overall.
5. Upstream: master's pkg-meson.mk is IDENTICAL (no -j; last functional commit 2025-05-16) — no
   cherry-pick exists; this is a buildroot-wide gap for capped builds on many-core hosts. The
   systems lane will hit the same wall with any meson package on smarty.

## Fix options for the architect (rule 6 — I touched no shared file, no MemoryMax, no rerun)

- **(a) RECOMMENDED — patch pkg-meson.mk to pass the cap:** one line, e.g.
  `NINJA_OPTS = $(if $(VERBOSE),-v) -j$(PARALLEL_JOBS)` (line 30; also hits the install steps,
  harmless), or add `-j$(PARALLEL_JOBS)` to the two BUILD invocations (lines 206/211). New patch
  (0003?) in patches/buildroot/. Matches what cmake/waf/golang already do; keeps JLEVEL semantics;
  both lanes benefit. Not run-verified — a re-run proves it (tree is intact: harfbuzz has only
  .stamp_configured; everything else stays stamped, so a rerun resumes at harfbuzz).
- (b) Scope CPU affinity (`-p AllowedCPUs=...`) so ninja's default sees fewer CPUs — UNVERIFIED
  whether ninja's default job count follows affinity; I would not rely on it without a test.
- (c) Raise MemoryMax — owner-only per rule 1, and wasteful (34 jobs where 4 would do).
- (d) BR2_JLEVEL=2 — pointless here: JLEVEL never reaches ninja.

Whatever you choose, SMARTY.md rule 1 deserves a line about meson/ninja (the current text implies
BR2_JLEVEL=4 bounds the build; it bounds only make-based builds). Your doc, your call.

## Instruction 3 steps status
- Step 1 (pull+rsync): DONE. Step 2 (recipes restored, new 0002 applied, verified): DONE.
- Step 3 (dirclean+capped build+3 pre-checks): build DIED at harfbuzz (oom-kill) — pre-checks for
  pycairo/pygobject were all GREEN before that (details in my 01:33 status, git history). STOPPED
  per rule 1; awaiting your decision on the -j cap.
- Steps 4-6: on hold until the build completes.

## Done (newest first)
- 01:45 UTC: this status (blocked; mechanism proven; options filed); pushing; arming
  wait-for-instructions 3.
- 01:40 UTC: upstream pkg-meson.mk check (identical, no fix) + risk-surface check (gtk3/glib/pango/
  gdk-pixbuf all meson).
- 01:36 UTC: scope forensics (Result=oom-kill, MemoryPeak=4G, death 01:32:30) + log preserved.
- 01:33 UTC: previous status (steps 1-2 done, pre-checks green, build running).

## Blocked / problems
- harfbuzz OOM at the 4G cap with 34 uncapped ninja jobs. Needs architect decision (a)-(d). No
  rerun without it (rule 1); no shared-file edit without it (rule 6).

## Questions for the owner
- (none — architect decision, filed above; option (c) would need the owner, but I don't recommend it)