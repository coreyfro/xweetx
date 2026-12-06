# Build report — WP-07 step 2 (Sugar runtime base), Pi 5 (2026-11-08)

Build agent: Hermes. Host: Raspberry Pi 5 (4x A76, 8 GB, aarch64). Repo at
`~/Build/Personal/xweetx` at `44aba57` (WP-07 step 2: Python 2.7 + GTK2 + GConf added to
the shared package set; defconfigs regenerated and validated).

**Result: FAIL — `libgtk2 2.24.33` configure fails on both boards with the identical error:
`Can't find cairo-svg.h`.** Returned to the architect per the work package (recipe /
shared-package-set matter; no package-set or recipe change was made by the build agent).

## Commands run

```sh
cd ~/Build/Personal/xweetx && git pull --rebase origin main        # -> 44aba57, clean
mv ~/Build/Personal/build-logs/progress.txt ~/Build/Personal/build-logs/progress-2026-11-08a.txt
tmux new -s xobuild ~/Build/Personal/xweetx/scripts/build-both.sh
```

`build-logs/progress.txt` (full):

```
2026-11-08T16:12:23Z START xo1
2026-11-08T17:47:15Z FAIL xo1          (1 h 35 m, libgtk2 configure)
2026-11-08T17:47:15Z START xo4
2026-11-08T19:23:52Z FAIL xo4          (1 h 37 m, libgtk2 configure)
2026-11-08T19:23:52Z DONE
```

No images were produced; no `sdimage` stage was attempted (needs OK xo1 + OK xo4).
`build/` dirs were **not** cleaned (failure path), so all package logs remain on disk.

## Failing package: libgtk2-2.24.33 (both boards)

`build-logs/xo1-build.log` / `xo4-build.log`, last 50 lines (the two long
configure-command lines are elided with `…`; full text in the log files):

```
checking for XAddConnectionWatch... yes
checking for XkbQueryExtension... yes
checking for XShapeCombineMask... yes
checking for XSyncQueryExtension... yes
checking for X11/extensions/sync.h... yes
checking for XShmAttach... yes
checking for sys/ipc.h... yes
checking for sys/shm.h... yes
checking X11/extensions/XShm.h... yes
checking for Xinerama support on XFree86... yes
checking Pango flags… -lpangocairo-1.0 -lpango-1.0 -lgobject-2.0 -lglib-2.0 -lharfbuzz -lcairo
checking ATK flags… -latk-1.0 -lgobject-2.0 -lglib-2.0
checking for library containing gethostent... none required
checking for library containing setsockopt... none required
checking for library containing connect... none required
checking for struct sockaddr_un.sun_len... no
checking libpapi... checking for papiServiceCreate in -lpapi... no
checking for cairo-pdf.h... yes
checking for cairo-ps.h... yes
checking for cairo-svg.h... no
configure: error:
*** Can't find cairo-svg.h. You must build Cairo with the
*** svg backend enabled.
make[1]: *** [package/pkg-generic.mk:263: .../output/xo1/build/libgtk2-2.24.33/.stamp_configured] Error 1
make: *** [Makefile:83: _all] Error 2
```

(XO-4 tail is identical apart from the sysroot paths; same error, same two make lines.)

Package logs (preserved, not cleaned):

- `buildroot/output/xo1/build/libgtk2-2.24.33/config.log` — error at `configure:27138`
- `buildroot/output/xo4/build/libgtk2-2.24.33/config.log` — same

## Root cause (evidence)

1. GTK+ 2.24.33 `configure.ac` makes the cairo **svg** (and pdf/ps) backends mandatory
   when a GDK target is enabled (ours: `--with-gdktarget=x11`):

   ```
   AC_CHECK_HEADER(cairo-svg.h,,AC_MSG_ERROR([
   *** Can't find cairo-svg.h. You must build Cairo with the
   *** svg backend enabled.]))
   ```

   There is no `--disable-svg`-style opt-out.
2. Buildroot 2026.02.3's `package/cairo/cairo.mk` (cairo 1.18.4, meson) passes
   `-Dlzo/-Dfreetype/-Dglib/-Dxcb/-Dxlib/-Dpng/-Dtee/-Dzlib` and **nothing for the
   `svg`/`pdf` surfaces** — no `BR2_PACKAGE_CAIRO_SVG` option exists in
   `package/cairo/Config.in` in this release. The svg surface therefore falls to meson
   `auto` and is disabled, because cairo's SVG surface requires **librsvg**.
3. The failed build's own meson summary (`output/xo1/build/cairo-1.18.4/buildroot-build/
   meson-logs/meson-log.txt`): `PDF : YES` / `SVG : NO`. Staging sysroot contains
   `cairo-pdf.h`, `cairo-ps.h` — no `cairo-svg.h`.
4. In this Buildroot, `BR2_PACKAGE_LIBRSVG` `depends on BR2_PACKAGE_HOST_RUSTC_TARGET_ARCH_SUPPORTS`
   (librsvg 2.x is Rust-based) — enabling it adds a host Rust toolchain plus the
   gdk-pixbuf dependency chain to **both** shared configs.

Build got as far as: cairo 1.18.4, pango 1.56.4, atk, gdk-pixbuf, xorg7 and host-libgtk2
all present in the sysroot; **libgtk2 target package failed at configure**; gconf-legacy
3.2.6 was mid-build (configure stage) when the failure stopped the build; python2 was not
reached (it does not depend on gtk2; its recipe was already proven in the cloud-container
build per STATUS.md). The revived recipes (`package/python2`, `package/libgtk2`,
`package/gconf-legacy`) live in this repo (BR2_EXTERNAL), not in the Buildroot tree.

## Options for the architect (no preference applied by the build agent)

a) **Patch `package/libgtk2` (xweetx recipe):** relax the cairo-svg hard error (e.g. drop
   the `AC_CHECK_HEADER(cairo-svg.h)` error from configure.ac via a small patch). GTK2
   then has no SVG *output* surface (cairo_svg_*); icon loading goes through gdk-pixbuf,
   not cairo-svg, so the Sugar stack is unaffected. Smallest footprint; no Rust.
b) **Add librsvg to the shared package set** (`BR2_PACKAGE_LIBRSVG=y` in
   `board/common/packages.fragment`, regenerate defconfigs): pulls host-rustc + gdk-pixbuf
   for both targets; gives a real SVG surface and gdk-pixbuf SVG loading, at a significant
   build-time and image-size cost on the 256 MB XO-1.
c) **Patch Buildroot's cairo recipe** to pass `-Dsvg=enabled`/`-Dpdf=enabled` and depend
   on librsvg: same cost as (b), plus an upstream-recipe patch to carry.

Until the architect decides, the build stays failed at libgtk2 on both boards; nothing was
changed in `board/`, `configs/`, or `package/` by the build agent.

## Not run (blocked by the build failure)

- `scripts/check-elf.sh ../buildroot both`
- `scripts/qemu-test-xo1.sh` / `scripts/qemu-test-xo4.sh` on the new images (no new images)
- python2.7/libgtk/libgconf presence + `du -sh target` (no new images)
- Python 2 smoke tests under qemu-i386 / qemu-arm


## Architect review (2026-11-09): decision on cairo SVG

**Excellent report.** The chain is right except one link: cairo's SVG *output* surface does **not** need
librsvg. In cairo 1.18.4's `meson.build`, `CAIRO_HAS_SVG_SURFACE` is set whenever **libpng** is found;
librsvg is only looked up for cairo's own tests (`CAIRO_CAN_TEST_SVG_SURFACE`). Buildroot's cairo has
`BR2_PACKAGE_CAIRO_PNG`, which our build didn't enable, so the SVG surface was off.

**Fix (your option (c), but without patching Buildroot):** `package/libgtk2/Config.in` now selects
`BR2_PACKAGE_CAIRO_PNG`. Verified: both configs resolve; cairo gets `-Dpng=enabled`; no librsvg, no Rust.

**Rebuild instructions:** pull, then because cairo's options changed after it was built,
`make O=output/xo1 cairo-dirclean libgtk2-dirclean` (same for xo4), then `scripts/build-both.sh`.
Then run checks 2-4 from WP-07 step 2 as planned.

## Retry 2026-11-09: cairo fix verified; new failure at libgtk2 *build* (GCC 14)

Commands (per architect instructions):

```sh
cd ~/Build/Personal/xweetx && git pull --rebase origin main      # -> 9ef43b3
cd ~/Build/Personal/buildroot
make O=output/xo1 cairo-dirclean libgtk2-dirclean
make O=output/xo4 cairo-dirclean libgtk2-dirclean
cd ~/Build/Personal/xweetx && scripts/build-both.sh               # tmux
```

`build-logs/progress.txt` (new lines):

```
2026-11-09T01:46:49Z START xo1
2026-11-09T01:48:34Z FAIL xo1          (~100 s)
2026-11-09T01:48:34Z START xo4
2026-11-09T01:50:20Z FAIL xo4          (~100 s)
2026-11-09T01:50:20Z DONE
```

**The cairo fix works:** cairo now configures with `-Dpng=enabled`
(`output/xo1/build/cairo-1.18.4/buildroot-build/meson-logs/meson-log.txt`:
`-Dfreetype=enabled -Dglib=enabled -Dxcb=enabled -Dxlib=enabled -Dxlib-xcb=enabled
-Dpng=enabled -Dzlib=enabled`), `cairo-svg.h` is present in the sysroot, and libgtk2
**passes configure**. The build then fails at libgtk2's **compile** stage (`.stamp_built`),
identical on both boards — exactly one error site in each log (parallel make stops at the
first failure, so more sites may exist):

```
gtkcellrendererspin.c:210:26: error: assignment to ‘GtkAdjustment *’ {aka ‘struct _GtkAdjustment *’} from incompatible pointer type ‘GObject *’ {aka ‘struct _GObject *’} [-Wincompatible-pointer-types]
  210 |         priv->adjustment = g_object_ref_sink (obj);
      |                          ^
make[6]: *** [Makefile:3551: gtkcellrendererspin.lo] Error 1
...
make[1]: *** [package/pkg-generic.mk:273: .../output/xo1/build/libgtk2-2.24.33/.stamp_built] Error 2
make: *** [Makefile:83: _all] Error 2
```

Cause: the target toolchain is **GCC 14.3.0** (`i586-buildroot-linux-musl-gcc.br_real
(Buildroot 2026.02.3-dirty) 14.3.0`); since GCC 14, `-Wincompatible-pointer-types` is an
error by default. GTK+ 2.24.33 (2014) assigns `GObject *` to typed pointers without casts
in several places — the same uncast pattern appears as warnings throughout the log
(gtkcellrenderertoggle.c, gtkcellrendererspin.c, …).

This is a recipe-level matter (`package/libgtk2`, possibly `package/gconf-legacy` next —
it was not reached), so returned to the architect. Options:

a) Add `-Wno-error=incompatible-pointer-types` to the CFLAGS in
   `package/libgtk2/libgtk2.mk` (the standard fix for GTK2-era code on GCC 14+; the
   assignments are deliberate and type-correct at runtime under GObject; likely also
   needed for gconf-legacy).
b) Source patch adding the casts (more invasive; more sites than the one visible so far).
c) Toolchain GCC downgrade (not recommended; everything else builds fine on 14.3).

Re-run after the fix: `make O=output/<board> libgtk2-dirclean`, then `build-both.sh`;
cairo does not need another dirclean (its options are unchanged now).

## Architect review 2 (2026-11-09): GCC 14 errors in libgtk2

Option (a), applied more widely. The shared leniency flags (`OLPC_LEGACY_CFLAGS` in `package/olpc-python2.mk`:
`-Wno-error=incompatible-pointer-types -Wno-error=implicit-function-declaration -Wno-error=int-conversion
-Wno-error=implicit-int -Wno-error=return-mismatch -std=gnu11`) were wired into the 18 generated recipes but not
into the three revived from Buildroot 2021. Now **libgtk2, gconf-legacy and python2** use them too.
Verified with `printvars`; both configs resolve.

Rebuild: `make O=output/<board> libgtk2-dirclean` (gconf-legacy too if it was reached), then `build-both.sh`.
python2 already built fine, so it doesn't need a dirclean.

## Final result 2026-11-09 (retry after Architect review 2): **PASS**

Commands:

```sh
git pull --rebase origin main            # -> da4a6a4 (legacy CFLAGS for libgtk2/gconf-legacy/python2)
make O=output/xo1 libgtk2-dirclean gconf-legacy-dirclean   # gconf-legacy had .stamp_built on both boards
make O=output/xo4 libgtk2-dirclean gconf-legacy-dirclean   # python2: never built, nothing to clean
scripts/build-both.sh                    # tmux
```

`build-logs/progress.txt`:

```
2026-11-09T05:05:22Z START xo1
2026-11-09T05:13:16Z OK xo1          (8 m)
2026-11-09T05:13:30Z START xo4
2026-11-09T05:21:21Z OK xo4          (8 m)
2026-11-09T05:21:35Z OK sdimage
2026-11-09T05:21:35Z DONE
```

Check 2 — `scripts/check-elf.sh ../buildroot both`:

```
xo1: scanned 362 ELF files; SSE problems: 0; half-float imports: 0
xo4: scanned 357 ELF files; newer-than-ARMv7: 0
PASS
```

Check 2 — QEMU boot tests (full output):

```
# scripts/qemu-test-xo1.sh ../linux-6.18 ../buildroot/output/xo1/images/rootfs.ext2
init scripts OK=9 FAIL=0  illegal-instruction=0  ENOSYS=0
  Starting syslogd: OK / klogd: OK / udevd: OK / system dbus-daemon: OK / network: OK
  Starting Xorg: OK / NetworkManager: OK / crond: OK / dropbear sshd: OK
PASS

# scripts/qemu-test-xo4.sh ../linux-6.18 ../buildroot/output/xo4/images/rootfs.ext2
init scripts OK=9 FAIL=0  illegal-instruction=0  ENOSYS=0
  (same 9 services, all OK)
PASS
```

Check 3 — presence and size (both boards):

| board  | python2.7        | libgtk-x11-2.0.so.0.2400.33 | libgconf-2.so.4.1.5 | du -sh target |
|--------|------------------|------------------------------|---------------------|---------------|
| xo1    | 13,392 B         | 5,274,120 B                  | 226,680 B           | **106 MB**    |
| xo4    | 5,204 B          | 3,037,692 B                  | 136,492 B           | **81 MB**     |

Root-partition budget is 1536 MB — both boards are far under it.

Check 4 — Python 2 smoke tests under qemu-user, exact output:

```
$ qemu-i386 -cpu pentium2 -L .../xo1/target .../target/usr/bin/python2.7 -c "import sys, zlib, hashlib, pyexpat, zipfile; print sys.version.split()[0], hashlib.md5('xo').hexdigest()"
2.7.18 f13dfee35a80a761918d326acd591d12

$ qemu-arm -cpu cortex-a15 -L .../xo4/target .../target/usr/bin/python2.7 -c "..."
2.7.18 f13dfee35a80a761918d326acd591d12
```

**Discrepancy vs the work package:** the WP expected `1e3f2d9b0c4f5d55e0b26f6bc0c8ee42`, but the
host-verified md5 of `xo` is `f13dfee35a80a761918d326acd591d12` (`printf 'xo' | md5sum`),
so the guest output is correct and the expected string in the WP is a typo. Both boards
are byte-identical; zlib, hashlib, pyexpat and zipfile all import and run.

SD image: `output/sdimage/olpc-modern-sd.img` regenerated at 2026-11-09T05:21:35Z
(3,628,072,960 B) — now includes the Python 2.7 / GTK2 / GConf runtime base.
