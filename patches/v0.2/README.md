# Patches staged for v0.2

v0.1 never reads this folder: its `BR2_GLOBAL_PATCH_DIR` is `patches/global` alone. The v0.2 test image (`v02next`,
board row N60) adds this folder as a second patch directory. A patch here is finished and tested natively; it stays
here, so v0.1's recipe keeps building v0.1 (A-251).

| Patch | Board row | Native test |
|---|---|---|
| `sugar3/0014-Warn-before-the-low-battery-shutdown-and-let-the-charger-cancel-it.patch` | Q2, K34 | `tools/qol/test-low-battery.py`: 8/8 pass (the original fails the 5 warning and cancel checks) |
| `sugar-activity-turtleart/0003-Return-early-from-move_palettes-while-the-status-sprite-does-not-exist-yet.patch` | D107, A-316 | `tools/qol/test-move-palettes-startup-scroll.py`: 3/3 pass (the unpatched v220 fails the startup-scroll check with the A-316 `AttributeError`) |
| `sugar-activity-calculate/0002-Fix-the-Arabic-and-Kannada-digit-tables.patch` | D107, A-316 | `tools/qol/test-numerals-digit-tables.py`: 13/13 pass, every sign 0-9 both ways for 7 locales (the unpatched v47 fails 8 of the 13) |
