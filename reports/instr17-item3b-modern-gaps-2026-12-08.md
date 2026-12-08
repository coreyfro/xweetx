# Instruction 17 item 3b — modern Sugar first real-hardware boot: GI namespace gaps

Date: 2026-12-08 (card local). Card: .152, new BEETX card (kernel 6.18.66-olpcmodern, image check 33/33 PASS f14c9d5).
Tree: modern (Sugar 0.122, Python 3.14, GTK 3, fbdev X).

## Result

The first full boot of the modern tree on real hardware (`xo-sugar-chroot start`, XO_SUGAR_TREE=modern) died at
startup with `ValueError: Namespace Soup not available for version 3.0`. A full audit of the
`gi.require_version` calls in sugar3 + jarabe against the tree's 56 typelibs found **5 missing namespaces**.
Two are fixed in this commit range (my lane, rule 7); two have no in-tree fix and need the architect; one is
lazy and deferred.

## Namespace audit (sugar3-0.122 + sugar-toolkit-gtk3-0.122 sources)

| Namespace | Required by | Guarded? | Startup path? | In tree? | Fix |
|---|---|---|---|---|---|
| Atspi 2.0, Gdk/GdkPixbuf/GdkX11 3.0/2.0, Gst 1.0, Gtk 3.0, SugarExt 1.0, SugarGestures 1.0, TelepathyGLib 0.12, Wnck 3.0 | various | — | — | YES | — |
| **Soup 3.0** | jarabe/util/downloader.py:22 | NO | YES — main.py:66 -> model/update/updater.py:30 -> util/downloader.py | NO (only Soup-2.4) | FIXED: BR2_PACKAGE_LIBSOUP3 in modern fragment (buildroot libsoup3 3.6.6; introspection on because GOBJECT_INTROSPECTION=y) |
| **Rsvg 2.0** | sugar3/graphics/icon.py (module level) | NO | YES — view/palettes.py:32 imports icon; palettes imported by favoritesview/activitiestray/journaltoolbox/... | NO | FIXED: our package/librsvg-legacy (2.40.21, already built via sugar3-artwork) had --disable-introspection; now --enable-introspection gated on BR2_PACKAGE_SUGAR3=y, classic build untouched |
| **GtkSource 3.0** | jarabe/view/viewsource.py (module level) | NO | YES — view/palettes.py:38 `from jarabe.view.viewsource import setup_view_source` | NO | **ARCHITECT** (below) |
| **Xkl 1.0** | jarabe/model/keyboard.py (module level) | NO | YES — main.py:75 `from jarabe.model import keyboard` (unconditional) | NO | **ARCHITECT** (below) |
| **WebKit2 4.1** | sugar3/activity/webactivity.py, jarabe/view/viewhelp_webkit2.py | NO | NO — lazy (web activities, help viewer only) | NO | deferred (below) |

GI version semantics, tested on the card with the Soup-2.4 typelib present:
`require_version('Soup','2.4')` OK; `'2.5'` -> ValueError; `'3.0'` -> ValueError. GI demands the exact
typelib version, so gtksourceview 5.18 (GtkSource-5.0) cannot satisfy a 3.0 request.

## Why the tree shipped without these

The modern fragment's dependency note ("jarabe's 0.122 imports (checked)") came from the QEMU-era probe,
which only runs `import jarabe` (package init) + TelepathyGLib (tools/build.sh:62-66). The full
`jarabe.main` startup chain was never exercised until this boot. Suggested follow-up (after the architect
decides the two gaps): extend the probe to import the startup-chain modules, so a missing typelib fails the
build instead of the first boot. Extending it now would fail every build on Xkl/GtkSource until those are fixed.

## Decisions needed (architect)

1. **Xkl 1.0** — hard startup dep, no package anywhere (buildroot 2026.02.3 has no libxklavier; upstream's
   last release is 5.4, 2013). Options:
   a. New `libxklavier-legacy` package in our external tree — same pattern as our libcroco-legacy/librsvg-legacy
      (autotools, deps libxml2 + glib + GIR, OLPC_LEGACY_CFLAGS). I can build it on request.
   b. Patch jarabe/model/keyboard.py to make Xkl optional (source change; check whether upstream Sugar did the
      same first — I found no evidence either way).
2. **GtkSource 3.0** — hard startup dep (via palettes.py:38). Buildroot ships only gtksourceview 5.18
   (GtkSource-5.0); GI exact-version rule makes it unusable for a 3.0 request. Options:
   a. New `gtksourceview-legacy` package (3.24.x, EOL upstream; autotools; deps gtk+3, glib, libxml2, pango + GIR).
   b. Patch viewsource.py to the GtkSource 4/5 API (source change; the API moved substantially).
   c. Drop the view-source feature (patch palettes.py — source change).
3. **WebKit2 4.1** — lazy only (help viewer + web activities). Buildroot's webkitgtk is 2.52.3, the 6.0-API
   era; the WebKit2-4.1 namespace was dropped upstream around 2.44, so it cannot satisfy the 4.1 request.
   Suggested for M2b: accept the loss (no web-based activities, no help viewer) and note it; revisit if an
   activity needs it.

## Diagnostic detour worth recording (my error, fixed)

The first bisect runs "died silently with exit 1, no traceback". Cause: my test scripts lived in the tree's
/tmp and ran with cwd=/tmp, so `import bisect` (pulled in by stdlib `random`) executed **my /tmp/bisect.py**
instead of the stdlib module -> its `logger.cleanup()` raised FileExistsError -> exit 1. The traceback that
exposed it: `File "/usr/lib/python3.14/random.py", line 61 ... File "/tmp/bisect.py", line 4`. Lesson: never
name test scripts after stdlib modules, and never run them with the script dir on sys.path. All test scripts
removed from the tree's /tmp afterwards.

## Card state after this work

- X running on fbdev (PID 3103, /etc/init.d/S40xorg restart; /tmp/Xorg.0.0.log: `Loading fbdev_drv.so`,
  zero (EE) errors, OLPC touchpad detected). /etc/X11/xorg.conf.d/10-fbdev.conf in place (21:49, as
  board/common/post-build.sh writes it).
- xo-sugar-chroot stopped; orphaned dbus/at-spi processes from failed starts killed; xo-lock free.
- The modern tree on the USB drive is still the OLD one (no new typelibs). The new rootfs.tar needs
  `xo-sugar-chroot load` — a write to the USB drive, so it waits for the owner's go-ahead (see status).

## Build in flight

smarty, tmux `mod-deps`: `DEDICATED=1 FRESH=1 tools/build.sh modern` (12 jobs, 24 GB scope, 59 GB free, no
model on smarty). Log: ~/Build/Apps/build-logs/modern-deps.log. Commits: 0dfa92e (libsoup3 + librsvg
introspection), d27c9d5 (fragment comment reword — a comment line starting with "# BR2_" was mistaken for a
config line by build.sh's fragment check). After the build: check-elf strict + the QEMU import probe must
pass, then owner-approved load onto .152, then boot test (expect: Soup/Rsvg fixed; next stop is Xkl or
GtkSource unless the architect decides otherwise first).