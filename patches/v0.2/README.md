# patches/v0.2 — staging area for v0.2-only changes

Patches for packages **not** in v0.1. v0.1 never reads this folder: its
`BR2_GLOBAL_PATCH_DIR` is `patches/global` only. The v0.2 test image (`v02next`,
board line N60) **adds this folder as a second patch directory**.

| Patch | Task | Native test |
|---|---|---|
| `sugar3/0014-Show-a-low-battery-warning-and-shut-down-on-empty.patch` | K34 / D107 | `tools/qol/test-low-battery.py` — 8/8 |
| `on-hold/sugar3/0015-Bind-the-XO-1s-search-and-frame-keys-by-keycode-again.patch` | D96 | `tools/qol/test-d96-xo1-keys.py` — 23/23 |
| `on-hold/sugar-toolkit-gtk3/0001-Fix-0x-keycode-accelerator-parsing-with-recent-GDKs.patch` | D96 | `tools/qol/test-d96-xo1-keys.py` — 23/23 |
| `turtleart-activity/0003-Move-the-palette-row-to-the-top-of-the-scroll-at-startup.patch` | D107 / A-316 | `tools/qol/test-move-palettes-startup-scroll.py` — 3/3 |
| `sugar-activity-calculate/0002-Fix-the-Arabic-and-Kannada-digit-tables.patch` | D107 / A-316 | `tools/qol/test-numerals-digit-tables.py` — 13/13 |

**On hold (A-339): `sugar3/0015` and `sugar-toolkit-gtk3/0001` — moved to `on-hold/`.** Don't build them in:
this folder rides the v0.2 build as a second patch directory and buildroot applies every `<pkg>/*.patch` in it,
so anything left in a package folder goes in. `on-hold/` is not a package name, so the scan skips it. The XO-1
never sends those keycodes, because the kernel doesn't know its search and frame keys; the udev rule below
comes first. Whether the patches are ever needed again is the §5 keymap check (D96 report).

## The XO-1's own keys (D96 / A-339)

`files/90-olpc-xo1-own-keys.rules` is not a patch — it is the v0.2 fix for the XO-1's search, frame, overlay,
gear and fn+search keys, which the kernel's atkbd driver drops before X sees them (A-339). The v0.2 image (N60)
must install it as `/lib/udev/rules.d/90-olpc-xo1-own-keys.rules` (it is not a `<pkg>/*.patch`, so the
patch-folder scan does not pick it up — N60's build has to copy it in). The verified chain and the test
commands: `workshop/reports/d96-xo1-keys-2026-12-28.md`.

## How the v0.2 patches are applied

Buildroot's `BR2_GLOBAL_PATCH_DIR` applies `<patch-dir>/<package>/*.patch` to that package's sources before
building it, so the per-package subfolder here is what routes each patch. `patches/v0.2/sugar3/0014` therefore
lands in the `sugar3` package of the v0.2 image and in nothing else.

## The native test

`tools/qol/test-d96-xo1-keys.py` covers both D96 patches: it parses the shipped `keyhandler.py` table, compiles
the image's own `eggaccelerators.c` and checks every accelerator under Xvfb, then grabs and synthesises a real
key. It needs gcc, `pkg-config gtk+-3.0 x11 xtst` and `xvfb-run`; the command line is in the D96 report.
Run it after any change to either patch. An image without them, like `v02next`, gives 15/23; that is right (A-353).

Not run on hardware yet — O23 (K34) and O24 are the hardware checks.