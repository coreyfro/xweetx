# Patches staged for v0.2

Buildroot never reads this folder (`BR2_GLOBAL_PATCH_DIR` is `patches/global`). A patch here is finished and
tested natively, but held out of v0.1 by the release freeze (A-215). After 2026-12-25 it moves to
`patches/global/<package>/` once its board row's VM or hardware check passes.

| Patch | Board row | Native test |
|---|---|---|
| `sugar3/0013-Warn-before-the-low-battery-shutdown-and-let-the-charger-cancel-it.patch` | Q2, K34 | `tools/qol/test-low-battery.py`: 8/8 pass (the original fails the 5 warning and cancel checks) |
