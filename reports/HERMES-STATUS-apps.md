Instruction: 4
State: blocked — the build died on a FOURTH, distinct issue: xserver_xorg-server 21.1.23 fails at
Configuring because gl-none (our empty GL provider) asserts BR2_PACKAGE_HAS_LIBGL=y, and buildroot's
xorg recipe reads that as "real GL present" → --enable-glx → configure demands gl.pc, which gl-none
does not (and must not) provide. Mechanism fully located below; the fix is one line in external.mk
(your pattern), but it's your file and rule 6 — I stopped, no rerun, nothing touched.
The GOOD news first: **the -j4 ninja cap is field-proven** — harfbuzz (OOM-killed twice at 34 jobs)
and host-harfbuzz both rebuilt and installed, then 52 packages total went in before xorg died.
Updated: 2026-12-07 02:10 UTC

## Run stats (Instruction 4, step 3)
- 01:47:00 → 01:58:13 UTC = **11m13s**; **52 packages installed to target**, 548 markers, log
  32,204 lines. images/ holds only firmware blobs so far (lbtf_usb.bin, libertas/) — no rootfs yet.
- harfbuzz + host-harfbuzz: rebuilt WITH the cap, installed, all stamps (the kill point is behind us).
- **cc1plus count (Instruction 4 step 3, honest note):** my poller started after harfbuzz had
  already passed (it began ~01:58, caught one sample: 0 compilers during xorg's configure), so no
  live number exists for the harfbuzz window. Deterministic evidence instead: printvars shows
  `NINJA_OPTS= -j4` on every ninja invocation, and 34-job harfbuzz died twice where capped
  harfbuzz passed. MemoryPeak touched 4294967296 once — page-cache pressure, survived (memory.stat:
  anon=177 MB, file=2.27 GB, pgscan=1.71M/pgsteal=1.39M, no kill). smarty 10 GB free, gufo healthy.

## First fatal error (stop-rule evidence; log line 32193/32204)
```
checking for dri2proto >= 2.8... yes
checking for dri3proto >= 1.2... yes
checking for sigaction... yes
checking for xshmfence >= 1.1... yes
configure: DRI3 enabled
checking for libdrm >= 2.4.89... yes
checking for x11... yes
checking for glproto >= 1.4.17 gl >= 1.2... no
configure: error: Package requirements (glproto >= 1.4.17 gl >= 1.2) were not met:

Package 'gl' not found
...
make[1]: *** [package/pkg-generic.mk:263: .../xserver_xorg-server-21.1.23/.stamp_configured] Error 1
make: *** [Makefile:83: _all] Error 2
```

## Mechanism (located exactly; three files, no guesswork)
1. xorg-server `configure.ac:1233-1245` — the **GLX extension block**:
   `if test "x$GLX" = xyes; then PKG_CHECK_MODULES([GL], $GLPROTO $LIBGL)` with
   `GLPROTO="glproto >= 1.4.17"` (:710, optional-modules list) and `LIBGL="gl >= 1.2"` (:748).
   glproto.pc IS in the sysroot; **gl.pc is NOT** (nothing provides it under gl-none).
2. Recipe `package/x11r7/xserver_xorg-server/xserver_xorg-server.mk:100-105`:
   `ifeq ($(BR2_PACKAGE_HAS_LIBGL),y)` → `--enable-dri --enable-glx` + `DEPENDENCIES += libgl`;
   `else` → `--disable-dri --disable-glx`. The recipe's no-GL branch exists — but is unreachable
   via gl-none, because:
3. `package/gl-none/Config.in` (our BR2_EXTERNAL): `select BR2_PACKAGE_HAS_LIBGL` — which is
   CORRECT for its purpose (your verified native test: GTK 3.24.51 + libepoxy build and run with
   GDK_GL=disable and no GL dev files; the XOs have no 3D hardware). But xorg-server reads
   HAS_LIBGL=y as "real GL available" and enables GLX, which hard-requires gl.pc. gl-none built
   fine (empty package, as designed) — it's the one consumer that can't tolerate a virtual
   HAS_LIBGL. Not OOM, not JLEVEL: a genuine stack-integration gap between gl-none and xorg.

## Fix options (rule 6 — external.mk is yours; I touched nothing)
- **(a) RECOMMENDED — one line in external.mk, self-scoping, mirrors the recipe's own else-branch:**
```make
  ifeq ($(BR2_PACKAGE_GL_NONE),y)
  XSERVER_XORG_SERVER_CONF_OPTS += --disable-dri --disable-glx
  endif
```
  external.mk loads after the recipe (Makefile:526/564) and CONF_OPTS expand at package-build
  time; autoconf is last-flag-wins, so GLX=no/DRI=no → the configure.ac:1233 block is skipped →
  no gl.pc needed. Verify with `make O=output/xo1-modern printvars VARS=XSERVER_XORG_SERVER_CONF_OPTS`.
  Dependency on libgl→gl-none stays (harmless: empty build). DRI2/DRI3 extensions still configure
  (protos present) and are inert without GL — same semantics as the recipe's no-GL branch.
- (b) Buildroot patch teaching the recipe about gl-none — heavier; only worth it if the systems
  lane ever adopts gl-none+xorg (they're on stock X today).
- (c) gl-none ships a stub gl.pc — NO: GLX would configure against empty libs → non-functional
  GLX at runtime, and it hides the truth.
- (d) Drop `select BR2_PACKAGE_HAS_LIBGL` from gl-none — NO: breaks GTK3/libepoxy selection
  (their "needs OpenGL" deps) and takes the whole stack down with it.
- On your go: rerun resumes at xserver-xorg-server (52 packages stamped); gtk3/pango/gdk-pixbuf
  (meson, now capped at -j4) are next — if any other package hard-requires gl under a virtual
  HAS_LIBGL, the stop rule catches it and I report the same way.

## Instruction 4 steps status
- Step 1 (pull+rsync): DONE. Step 2 (printvars = -j4): DONE.
- Step 3 (build + cc1plus observation): build died at xorg-server configure — STOPPED per rule;
  cc1plus live count unavailable (poller timing — detailed above); cap proven deterministically.
- Steps 4-5 (checks 1-4, report, Pi cleanup): on hold until a completed build.

## Done (newest first)
- 02:10 UTC: this status (blocked; mechanism + options filed); pushing; arming wait-for-instructions 4.
- 02:05 UTC: recipe + configure.ac + gl-none Config.in located; mechanism proven (3 files).
- 02:00 UTC: death detected (01:58:13 UTC); first-error context + run stats collected.
- 01:47-01:58 UTC: build ran, passed harfbuzz kill point, 52 packages, died at xorg configure.

## Blocked / problems
- xserver_xorg-server configure fails under gl-none (above). Needs your external.mk decision.

## Questions for the owner
- (none — architect decision, filed above)