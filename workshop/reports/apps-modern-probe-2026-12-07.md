# apps modern probe — build report (2026-12-07)

Instruction 1 step C / 2 step 3 / 3 steps 4-5 / 6 step 4 / 7 step 2 — `xo1-modern` on smarty.
Buildroot 2026.02.3 · Linux 6.18.66 · cross GCC 14.3.0 (i586-buildroot-linux-musl, -march=geode) ·
host GCC 16.2.0 (C23 default). **Result: COMPLETE — all checks PASS (attempt 8).**
rootfs.tar: 146,872,320 B, sha256 `667293dddc8470c9598fa35d9092829ea675f78d2c42c2fe6437af22126e227e`.

## Host facts (smarty)
- Linux smarty 7.2.11-pikaos x86_64, 32 cores, 61 GiB RAM; gufo model server resident — every build
  under `systemd-run --user --scope -p MemoryMax=4G -p MemorySwapMax=0 nice -n 19` (SMARTY.md rules 1/4)
- Disk: /home 953 GB, 299 GB free at completion
- `BR2_JLEVEL=4`; ninja capped via external.mk `-j$(PARALLEL_JOBS)`; `BR2_DL_DIR=$HOME/Build/dl`

## Attempt history — causes and fixes ("what modern software assumes")
| # | Window (UTC) | Outcome | Cause | Fix |
|---|--------------|---------|-------|-----|
| 1 | →~23:41 Dec 6 | died | host-gcc-initial `s-attrtab` OOM under default JLEVEL=34 (buildroot passes JLEVEL to make, not ninja; aggregate cc1plus blew the 4G scope) | `BR2_JLEVEL=4` + capped-scope discipline (architect, eb72e0f / SMARTY.md rules 1,4) |
| 2 | →~23:52 Dec 6 | died | same host-gcc-initial `s-attrtab` (`make: *** Killed`) | same fix landed between attempts |
| 3 | 00:02:17→00:33:17 (31m, 44 installs) | died | python-gobject/pycairo: patch 0002 lacked its `PYTHON_PYCAIRO_INSTALL_STAGING` half → cairo integration absent (native test: "Couldn't find foreign struct converter for cairo.Context") | architect completed 0002 (Instruction 3, option a — apps diagnosis) |
| 4 | 01:29:39→01:32:30 (3m) | died | harfbuzz: meson/ninja ran nproc+2=34 jobs → cc1plus over the 4G cap | external.mk appends `-j$(PARALLEL_JOBS)` to `NINJA_OPTS`/`NINJA_ARGS` (Instruction 4, option a) |
| 5 | 01:47:00→~01:58 (11m) | died | xserver_xorg-server configure: `PKG_CHECK_MODULES([glproto, gl])` — no libgl/glproto under GL_NONE; recipe force-enables GLX/DRI | external.mk appends `--disable-dri --disable-glx` under GL_NONE (Instruction 5, f1d08ef — apps option a) |
| 6 | 02:49:39→~02:59 (10m) | died | host-python2 2.7.18: host GCC 16.2 defaults to C23; `asdl.h` `typedef enum {false,true} bool;` | `HOST_PYTHON2_CONF_ENV += CFLAGS="$(HOST_CFLAGS) -std=gnu17"` (Instruction 6, 735f1d2 — apps option A2) |
| 7 | 03:50:50→03:52:54 (2m04s) | build COMPLETE; check 1 FAIL (2 files) | CPython 3.14 HACL\*: `AX_CHECK_COMPILE_FLAG([-msse..-msse4.2])` tests compiler *acceptance*, not target *ISA* → SIMD128 objects with SSE linked into `_blake2`/`_hmac` (1899 xmm refs each) | external.mk pre-sets `ax_cv_check_cflags__Werror__{msse…,mavx2}=no` for i386 (Instruction 7, a1e5b09 — apps option a) |
| 8 | 04:56:54→~04:58:30 (1m30s wall, 3m33s CPU, 1.7G peak) | **SUCCESS — all checks PASS** | — | — |

## Active build time
≈ **59 min of active building** across attempts 3-8 (31+3+11+10+2+1.5; attempts 1-2 were short
toolchain OOMs). Wall span 23:41→04:58 UTC includes failure analysis + architect fixes between
attempts. No from-scratch timing (Instruction 7 step 2: not needed).

## Checks (attempt-8 tree)
1. **check-elf.sh: PASS** — `xo1: scanned 461 ELF files; SSE problems: 0; half-float imports: 0`.
   HACL fix verified at every level:
   - build log line 96: both `ax_cv_check_cflags__Werror__msse…=no` / `…mavx2=no` passed to configure;
   - config.log 47135-47136 record the cache vars as `no`;
   - pyconfig.h: `/* #undef _Py_HACL_CAN_COMPILE_VEC128 */` and `…VEC256 */`;
   - no `*Simd*.o` objects built (tarball .c/.h sources present, never compiled);
   - direct `import _blake2, hmac` under qemu `-cpu pentium2`: blake2b(200 KB) = `eb7510fb…`
     (identical to the pre-fix digest and to the architect's native test), hmac-sha256 = `b60090e3…`.
2. **No OpenGL libs**: `find target -name 'libGL*' -o -name 'libEGL*'` → empty. PASS.
   GLX line: `target/usr/lib/xorg/modules/extensions/` absent (no libglx.so);
   `strings target/usr/bin/Xorg | grep -c -i glx` = 8 (residual strings, informational only).
3. **Sizes**: target **151 MB**; python3.14 libs **18 MB**; **42 typelibs** incl. `Gtk-3.0.typelib`;
   `python3 → python3.14`; rootfs.tar **146,872,320 B** (543 KB smaller than the SSE-carrying
   attempt-7 tar); rootfs.ext2/ext4 1,610,612,736 B; bzImage 5,317,120 B. PASS.
4. **qemu probe: PASS** — `qemu-i386 -cpu pentium2 -L target target/usr/bin/python3` importing
   `gi`+`cairo` with `gi.require_foreign("cairo")`, `Gtk 3.0` via GI: exit 0, printed
   `3.54.5 1.29.0 3 24 51` (PyGObject 3.54.5, pycairo 1.29.0, GTK 3.24.51), no Illegal instruction.

## Surprises (the record)
- **CPython 3.14's HACL\* configure tests compiler acceptance, not target ISA** — the one failure
  where our toolchain was "correct" and an upstream assumption (x86 ⇒ SSE) broke the project rule.
  Fixed by cache pre-set; zero functional loss (the scalar HACL path is what Geode executes anyway).
  Upstream's own comment claims runtime-CPUID safety; we chose not to ship code that *relies* on it.
- **host-python2 + C23**: only surfaced on smarty (GCC 16.2 gnu23 default); the Pi (14.2, gnu17)
  never saw it. Host-only — the cross toolchain (14.3.0) defaults to gnu17, target python2 unaffected.
- **xo1_defconfig carries the Sugar 0.96 runtime base** (python2/libgtk2/gconf-legacy — "identical
  on both XOs") into the modern build by design; architect confirmed it stays for now (classic
  activity runtime). It is why a modern-track build compiles python2 at all.
- gcc-15 and gcc-16 on build hosts both default to C23; no older system gcc exists on smarty.
- The full X stack + kernel (attempt 6) and the classic runtime base (libgtk2/gconf-legacy) all
  compile clean under GCC 16 — the C23 collisions were confined to python 2.7.18's asdl.h.