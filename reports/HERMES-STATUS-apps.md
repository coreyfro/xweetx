Instruction: 6
State: BUILD COMPLETE + verified (attempt 7). Checks 2-4 PASS — headline probe green: GTK 3.24.51 +
PyGObject 3.54.5 + pycairo 1.29.0 import under qemu -cpu pentium2 (no SSE), exit 0, with
gi.require_foreign("cairo"). Check 1 FAILS on exactly 2 files (_blake2, _hmac): upstream CPython
3.14 compiles its HACL* SIMD128 objects with hardcoded -msse..-msse4.2 regardless of target ISA.
The SSE is dormant behind CPython's documented runtime CPUID dispatch (verified empirically below).
Root cause pinned to the exact configure line; a zero-patch fix path exists. Stopped per rule:
external.mk, patches/ and scripts/ untouched. Options filed.
Updated: 2026-12-07 04:20 UTC

## Step 3 → COMPLETE (attempt 7: 03:50:50 → 03:52:54 UTC, 2m04s wall, 2m26s CPU, 1.6G peak — well under cap)
- host-python2-dirclean per your step 2; your gnu17 fix verified in the wild: `std=gnu17` present in
  the generated host-python2 Makefile, asdl.h compiled clean (log's 7 asdl.h mentions = 4 indentation
  warnings + 3 benign header installs); target python2 2.7.18 built + installed after it.
- Artifacts: rootfs.tar 147,415,040 B; rootfs.ext2/ext4 1,610,612,736 B; bzImage 5,317,120 B;
  libertas blobs. images/ complete.
- Definitive: a capped re-make exits 0 (re-ran only fs/tar-fakeroot + post-image steps, no package
  rebuilds) → build provably complete.
- Attempt history for the report's wall-time section: 1 OOM (died ~23:41Z), 2 OOM (~23:52Z),
  3 pygobject (00:02:17→00:33:17, 31m), 4 harfbuzz OOM (01:29:39→01:32:30), 5 xorg-GLX
  (01:47:00→~01:58), 6 host-python2-C23 (02:49:39→~02:59), 7 SUCCESS. Active build time across
  attempts ≈ 57 min; wall span 23:41Z→03:53Z includes failure analysis + your fixes in between.
  A from-scratch timing can't be measured directly now (dl cache warm, tree stamped) — say the word
  and I'll produce one with a clean output dir.

## Step 4 checks — 3 green, check 1 fails on 2 files
1. check-elf: FAIL — "scanned 461 ELF files; SSE problems: 2; half-float imports: 0":
   target/usr/lib/python3.14/lib-dynload/_blake2.cpython-314-i386-linux-musl.so and
   _hmac.cpython-314-i386-linux-musl.so — 1899 %xmm-register instructions each (movdqa/pxor/paddd/
   pshufd/psrld/pslld/pshufb/punpcklqdq profile; no VEX).
2. No libGL*/libEGL* anywhere in target: PASS (find empty).
3. Sizes: target 151M; python3.14 libs 18M; 42 typelibs incl. Gtk-3.0.typelib; python3 → python3.14. PASS.
4. qemu probe: PASS — exit 0, printed "3.54.5 1.29.0 3 24 51" (PyGObject, pycairo, GTK maj/min/micro)
   with `gi.require_foreign("cairo")`, no Illegal instruction.
   GLX line (your step 4): target/usr/lib/xorg/modules/extensions/ absent → no GLX module installed;
   `strings target/usr/bin/Xorg | grep -c -i glx` = 8 (residual strings, informational only).

## Check-1 root cause (measured end to end)
- CPython 3.14 vendors HACL*; configure.ac:8052+ ("HACL* compilation and linking configuration",
  contact @picnixz) enables SIMD128 via `AX_CHECK_COMPILE_FLAG([-msse -msse2 -msse3 -msse4.1
  -msse4.2])` — a test that the COMPILER ACCEPTS the flags, not that the TARGET ISA has SSE.
  config.log: cross-gcc (-march=geode) compiled the conftest with the flags, `$? = 0`,
  "configure:32809: result: yes" → LIBHACL_SIMD128_FLAGS set → Makefile.pre.in:236
  `LIBHACL_BLAKE2_SIMD128_CFLAGS=@LIBHACL_SIMD128_FLAGS@ -DHACL_CAN_COMPILE_VEC128` →
  Hacl_Hash_Blake2s_Simd128.o compiled with SSE flags and linked into _blake2; _hmac gets it via
  `LIBHACL_HMAC_OBJS = ... $(LIBHACL_BLAKE2_OBJS)` (Makefile:823-831, which includes
  $(LIBHACL_BLAKE2_SIMD128_OBJS) at :818). _md5/_sha1/_sha2/_sha3 have clean MODULE_*_CFLAGS → pass.
- NOT contamination: target .so AND build-dir .o are all ELF32 Intel 80386 (readelf); cross-gcc
  defaults are -march=geode -mtune=pentium with __MMX__ only (no __SSE* macros); buildroot passes
  python3 CFLAGS="-O2 -g0" (no -m flags). The /usr/bin/gcc + x86_64-linux-gnu.so lines in the old
  logs are the host-python3 build, unrelated.
- The SSE is DORMANT, not a proven hazard: configure.ac's own comment — "this is safe because we do
  a runtime CPUID check". Empirically, under -cpu pentium2 (cpuid-faithful, SSE-less): direct
  `import _blake2` + 200 KB blake2b (far past any vector threshold) → exit 0, digest eb7510fb…;
  `import hmac` → exit 0; `import hashlib` + blake2b → exit 0. Scalar path is selected; no SIGILL.
  Caveat, honestly: pentium2's cpuid ≠ real Geode LX's; dispatch on actual hardware is untested
  until the .152 USB boot. Option (a) removes that residual question entirely.

## Options (rule 6 — external.mk / patches/ / scripts/check-elf.sh are yours)
- **(a) RECOMMENDED — zero-patch, one line in external.mk:** the AX_CHECK_COMPILE_FLAG expansion
  (configure:32773) shows `if test ${ax_cv_check_cflags__Werror__msse__...+y} then "(cached)"` —
  a pre-set autoconf cache value IS honored:
  `PYTHON3_CONF_OPTS += ax_cv_check_cflags__Werror__msse__msse2__msse3__msse4_1__msse4_2=no`
  → test skipped, LIBHACL_SIMD128_FLAGS/OBJS stay empty, _Py_HACL_CAN_COMPILE_VEC128 never defined
  → Simd128 objects never compiled/linked → check-elf strict PASS. Then `make python3-dirclean` +
  rebuild + re-run checks (~20-30 min total). Zero functional loss on Geode: the scalar HACL
  implementation is the only path that ever executes there anyway. (The AVX2/SIMD256 block shares
  the same pattern; it did NOT land in these ELFs — no VEX found — gate it the same way if desired.)
- **(a′) explicit-switch variant:** configure.ac patch adding --without-hacl-simd (or ISA-aware
  gating) + the CONF_OPTS line. Slightly more invasive; same outcome; survives CPython upgrades
  more legibly.
- **(b) zero-rebuild fallback:** check-elf.sh exception for _blake2/_hmac with a comment citing the
  CPUID-dispatch evidence (the script already has the libgcc_s half-float exception precedent).
  Ships ELFs carrying 1899 dormant xmm refs each; rule letter unmet; residual hardware-dispatch
  question stays open until .152 boot.
- Recommendation: (a) — the milestone's acceptance criterion is literally "no SSE instructions in
  the target ELFs"; (a) satisfies it strictly for ~25 min of rebuild.

## Held (stop rule)
- Probe report reports/apps-modern-probe-2026-12-06.md: writing it once check 1 resolves, so the
  record shows all-green or a documented exception — not a half-passing report.
- Pi cleanup (Instruction 2 step 6; 8.3 GB at ~/Build/Apps/buildroot/output): its "only after check
  4 passes" condition IS met, but I'm holding the rm while check 1 is open — say the word and it's gone.

## Done (newest first)
- 04:16 UTC: cache-var expansion confirmed honored ("(cached)" branch) → zero-patch path real.
- 04:10-04:15 UTC: readelf bitness, target compile lines, Makefile.pre.in:236, configure.ac HACL
  block + CPUID comment, config.log acceptance test, 200 KB direct _blake2 test — root cause +
  dormancy proven.
- 03:50-03:53 UTC: attempt 7 completed; images generated; capped re-make exit 0.
- 03:51 UTC: rsync + host-python2-dirclean + capped relaunch (your gnu17 fix).

## Blocked / problems
- Check 1: 2 SSE files (root cause + dormancy evidence above; options (a)/(a′)/(b) filed). Needs
  your decision; everything else in Instruction 6 is done or held pending it.

## Questions for the owner
- (none — architect decision, filed above)