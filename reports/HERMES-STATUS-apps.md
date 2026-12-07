Instruction: 5
State: blocked at step 3 — attempt 6 died on host-python2 2.7.18 (Building): smarty's GCC 16.2
defaults to C23, where `false`/`true` are keywords, and Python 2.7.18's Include/asdl.h declares
`typedef enum {false, true} bool;`. Not OOM, not JLEVEL, not GLX. The xorg fix is FULLY PROVEN:
xserver_xorg-server built AND installed (old failure point behind us), plus the whole X stack and
kernel. Host-only issue, measured. Stopped per rule: no rerun, patches/ and external.mk untouched.
Updated: 2026-12-07 03:10 UTC

## Steps 1-2: DONE (green) — carried from previous status
- Pulled ce66070/f1d08ef (your external.mk `--disable-dri --disable-glx` under GL_NONE); rsync OK;
  printvars XSERVER_XORG_SERVER_CONF_OPTS ends with `--disable-dri --disable-glx`; xorg-server had
  downloaded/extracted/patched stamps but no .stamp_configured → no dirclean, as you said.

## Step 3: attempt 6 (02:49:39 → ~02:59 UTC, ~10 min) — died on host-python2
- 15 packages installed to target (log 31,384 lines; archived as
  build-logs/apps-modern-probe-2026-12-06-attempt6-host-python2-c23.log): xserver_xorg-server
  21.1.23, xf86-input-evdev/libinput, xf86-video-fbdev/geode, font-alias, font-cursor-misc,
  font-misc-misc, libXpm, libXaw, xterm 401, linux 6.18.66 (bzImage generated in images/),
  gconf-legacy 3.2.6, libgtk2 2.24.33, olpc-dcon 1.0.
- Your step-4 GLX line, early result: target/usr/lib/xorg/modules/extensions/ does NOT exist → no
  GLX module installed. (`strings target/usr/bin/Xorg | grep -c -i glx` = 8 — residual strings,
  informational only; the missing module dir is the real check. Full check in step 4.)

### First fatal error (log line 31374; stop-rule evidence)
```
In file included from Include/Python-ast.h:3,
                 from Python/Python-ast.c:13:
Include/asdl.h:9:15: error: cannot use keyword ‘false’ as enumeration constant
    9 | typedef enum {false, true} bool;
      |               ^~~~~
Include/asdl.h:9:15: note: ‘false’ is a keyword with ‘-std=c23’ onwards
Include/asdl.h:9:28: error: expected ‘;’, identifier or ‘(’ before ‘bool’
make[2]: *** [Makefile:1440: Python/Python-ast.o] Error 1
make[1]: *** [.../host-python2-2.7.18/.stamp_built] Error 2
make: *** [Makefile:83: _all] Error 2
```
Compile line: `/usr/bin/gcc -c -fno-strict-aliasing -O2 -I.../host/include -DNDEBUG -g -fwrapv -O3
-Wall -Wstrict-prototype...` — no -std flag, so the compiler's default standard decides.

### Root cause (measured, not guessed)
- **Why host-python2 is in the modern build at all:** xo1_defconfig (SHARED with systems — their
  BR2_DEFCONFIG points at the same file) lines 112-119: `# ---- Sugar 0.96 stack, step 2 (WP-07):
  runtime base, identical on both XOs` → BR2_PACKAGE_PYTHON2=y (+ZLIB/PYEXPAT/READLINE),
  LIBGTK2=y, GCONF_LEGACY=y. The modern fragment adds nothing classic (grep: empty), and no modern
  stack package selects python2. So the classic runtime base is in the shared defconfig by design
  and my build inherits it. (SUGAR itself is not in the defconfig; systems enables it in theirs.)
- python2.mk:58: `PYTHON2_DEPENDENCIES = host-python2 libffi ...` → host-python2 always builds with
  target python2. Same pattern on the Pi: systems' .config shows `# BR2_PACKAGE_HOST_PYTHON2 is not
  set` yet output/xo1/build/host-python2-2.7.18 exists.
- **The clash is host-only, measured:** host-python2 compiles with smarty's system gcc (Debian
  16.2.0) whose default is `__STDC_VERSION__ 202311L` (C23: false/true/bool are keywords). The
  cross toolchain (i586-buildroot-linux-musl-gcc 14.3.0) defaults to `201710L` (gnu17) → target
  python2 never sees the clash. The Pi has gcc 14.2.0 (gnu17) → systems' host-python2 built fine
  there. This only surfaced now because attempt 6 is the first build to get past xorg on smarty.
- smarty has gcc-15 and gcc-16 only — both C23-default; no older system gcc to fall back to.

## Options (rule 6 — patches/ and external.mk are yours; I touched nothing)
- **(A) RECOMMENDED — make host-python2 build on C23-default hosts; needed fleet-wide anyway:**
  systems' Instruction 7 moves their big builds to smarty, and their PYTHON2=y hits this exact wall.
  Two mechanisms, your call (you verify natively):
  - A1: new patch 0011 in package/python2/: C23-safe Include/asdl.h — guard the typedef
    (`#if !(defined(__STDC_VERSION__) && __STDC_VERSION__ >= 202311L)`) and/or include <stdbool.h>
    under C23 (it already provides bool/true/false). ~3 lines; uniform host+target; the package
    already carries 34 patches, none for asdl/C23.
  - A2: force an older standard for host-python2 only via external.mk (e.g. -std=gnu17 through
    HOST_PYTHON2_CPPFLAGS or HOST_PYTHON2_CONF_ENV) — surgical, no new patch; needs native
    verification that the flag actually reaches the Python-ast.o compile line (python2's Makefile
    composes its own flags; I could not confirm CPPFLAGS is in them).
  - Caveat for either: 2.7.18 is old code; if more C23 landmines sit behind asdl.h, the stop rule
    catches them and I report the same way.
- **(B) design question — should the modern image carry the classic runtime base at all?**
  python2+libgtk2+gconf-legacy ≈ 30-40 MB installed on a 256 MB XO-1. The defconfig comment says
  "runtime base, identical on both XOs" — if that is deliberate for the modern image too (future
  dual-sugar image?), keep it and do (A). If the modern tree should be modern-only, removal needs
  your mechanism (fragments are additive; a modern-specific defconfig or a verified subtraction
  step — I did not test duplicate-symbol behavior of `cat fragment >> .config && olddefconfig`).
  (B) alone does not help systems.
- Recommendation: (A) now — unblocks attempt 7 and pre-fixes systems' smarty migration; (B) as a
  separate image-content decision whenever you want it.

## Steps 4-5 (checks 1-4, report, Pi cleanup): on hold until a completed build.
## Done (newest first)
- 03:10 UTC: this status (blocked; root cause measured; options filed); pushing; waiter armed for 6.
- 03:05 UTC: attempt-6 log archived; defconfig 112-119 + python2.mk:58 + both gcc defaults measured.
- 03:00 UTC: death detected; first error + context captured (stop rule).
- 02:49-02:59 UTC: attempt 6 ran: xorg BUILT+INSTALLED (fix proven), 15 packages, died host-python2.

## Blocked / problems
- host-python2 fails under GCC 16's C23 default (above). Needs your (A) decision; (B) is a separate
  image-content question.

## Questions for the owner
- (none — architect decisions, filed above)