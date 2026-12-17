# N23 — E16 package recipe + XO keymap, scratch flavour v02chate16

Instruction 44 N23 (WP-10, A-87), cron-1800, 2026-12-16. Lane: BUILD (smarty).
Status line in docs/TASKS.md; this file is the detail.

## 1. What was asked

TASKS N23: "WP-10: an E16 package recipe + an XO keymap in
`board/common/e16.fragment`, built in a scratch flavour (v02chat + e16);
check-elf; no image change to any shipped flavour."

WP-10's purpose (SPEC section 9): the machine has two interfaces — XWEETX
(Sugar) and a desktop session — switchable without reboot. `xweetx-session`
already carries the desktop branch (`dbus-launch --exit-with-session e16`);
what was missing is the e16 binary itself and an XO-oriented keymap.

## 2. Deliverables and naming (rule 3 calls, recorded)

| TASKS name | Actual | Why |
|---|---|---|
| `board/common/e16.fragment` | `board/common/sugar-v02chate16.fragment` | build.sh resolves `board/common/sugar-<flavour>.fragment`; the v02cy precedent (N6) names a v02chat+delta scratch fragment exactly this way. Recorded in the fragment header. |
| E16 package recipe | `package/e16/{Config.in,e16.mk,e16.hash}` | external-tree package; wired via root `Config.in` source line (external.mk's wildcard picks the .mk up automatically). |
| XO keymap | `package/e16/support/xo-keymap/{bindings.cfg,README.md}` | installed inert under `/usr/share/xweetx/e16-xo-keymap/` by e16.mk (only where BR2_PACKAGE_E16=y); activation is the architect's call — README §Activation lists the options. |

## 3. Recipe facts (grounded 2026-12-16)

- **Upstream**: E16 (DR16) **1.0.32**, released **2026-09-03** (tarball's own
  ChangeLog; matches the project download page checked the same day), latest
  stable. Downloaded from the project's official SourceForge files area:
  `https://sourceforge.net/projects/enlightenment/files/e16/1.0.32/e16-1.0.32.tar.gz`
  sha256 `031c8b776bde05433e80519c785693d51f25a55fa370eabc0913468a04767add`
  (2,426,206 bytes; recorded in `e16.hash`; pre-seeded into smarty's `dl/`,
  hash re-verified on smarty after transfer).
- **License**: MIT-style (COPYING: the standard "permission is hereby
  granted … AS IS" terms). `E16_LICENSE = MIT`.
- **Hard deps per configure.ac**: X11, Xext, Imlib2 >= 1.2.0 (themes/icons;
  configure warns but builds without it — Config.in selects imlib2 anyway,
  the fragment turns on its JPEG/PNG loaders). All four xlib dep packages
  verified present under `package/x11r7/`.
- **Auto-detects left at configure defaults** (all four packages already in
  every XO flavour's config): pango (pangoxft+gobject), xft, xrender (the
  Geode's 2D engine accelerates XRender — SPEC section 6), dbus. The build
  log records what configure actually found.
- **Explicitly disabled** (e16.mk): sound, sm, zoom, xsync, composite,
  xrandr, mans — none is needed for the fallback desktop session, and
  explicit flags keep the feature set from drifting with whatever
  pkg-config finds. **Left off by configure default**: glx (SPEC: no OpenGL
  on the XO), xi2, xpresent, xscrnsaver, lineedit, modules.
- **SSE/i586**: no intrinsics in the 1.0.32 source (grep for
  `__m128/__m64/mmintrin/xmmintrin/mm_malloc/_mm_` over src/ and lib/ is
  clean). check-elf is the verdict of record (§5).
- **Fragment delta**: `BR2_PACKAGE_E16=y`, `BR2_PACKAGE_IMLIB2=y`,
  `BR2_PACKAGE_IMLIB2_JPEG=y`, `BR2_PACKAGE_IMLIB2_PNG=y` on top of
  `sugar-v02chat.fragment` **verbatim** (diff-verified: the 248-line v02chat
  fragment is byte-identical below the 23-line header).
- **build.sh** (rule 3, all additive — no existing flavour's behaviour
  changes): v02chate16 added to the usage line, the import-probe gate, the
  chat-stack gate, the ssl gate and the kernel-check gate (it carries the
  v02chat stack verbatim, so it gets v02chat's probes), plus an explicit
  **"no SD image"** case-statement entry (v01os-lto/v01rust precedent).
- **Install hook**: `E16_INSTALL_TARGET_CMDS += $(E16_INSTALL_XO_KEYMAP)`
  after `$(eval $(autotools-package))` — pkg-autotools defines the default
  `make install` behind an `ifndef`, and pkg-generic.mk expands
  INSTALL_TARGET_CMDS inside the install recipe (line ~364), so the keymap
  files land right after the upstream install. Verified against this tree's
  2026.02.3 sources (no PRE/POST_INSTALL_TARGET hooks exist here).

## 4. XO keymap (package/e16/support/xo-keymap/)

Full reasoning in README.md next to the files. Summary:

- Mechanism grounded in the 1.0.32 source: E16 loads `~/.e16/bindings.cfg`
  (src/aclass.c:873 path construction, :1145 startup load); plain-text
  `KeyDown <modifiers> <key> <action>` format documented in upstream's own
  file.
- The shipped `bindings.cfg` = **upstream's default bindings verbatim**
  (122 lines, unmodified) **+ one additive proposal**, marked PROPOSED:
  `KeyDown CA T exec xterm` (terminal access; unbound upstream; xterm is in
  the image per packages.fragment).
- Grounded facts used: F1-F12 reach X on the XO-1 (HANDTEST-v0.1.md, A-95's
  keyhandler source reading); tap-to-click works (A-67/K5); upstream's
  defaults need no key the XO lacks.
- NOT grounded (deferred, **A-96 froze the card lane**): which physical keys
  the XO's special row produces in X; whether a Super key exists; middle
  buttons on the pad. README §Verification plans the measurements for when
  the architect unfreezes the lane. Nothing in the image depends on them.
- Inert as shipped: only flavours enabling E16 carry the files, so **no
  shipped image changes** (N23 acceptance).

## 5. Build outcome (filled in after the build)

PENDING — build launching on smarty, dedicated mode (smarty idle at launch:
no model server process, 58 GB available, no tmux/builds running; same
condition N24 ran under today). Log:
`~/Build/Apps/build-logs/n23-e16-20261216.log`.

## 6. Acceptance check (N23)

- [ ] E16 package recipe exists and builds on smarty
- [ ] XO keymap ships with the package (inert data + README)
- [ ] scratch flavour builds; check-elf PASS; probes green
- [ ] no image change to any shipped flavour (no sdimage step for this
      flavour; git diff touches only new files + additive build.sh/Config.in
      lines; no existing fragment/defconfig modified)