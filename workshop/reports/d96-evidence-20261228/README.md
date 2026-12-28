# D96 frame-key evidence — CRON-0620, 2026-12-28 (A-341 §3)

Captured on the d96vm QEMU guest (i686, 1280x800 fb0, Sugar 0.122 as `olpc`),
from a clean Home (first-boot wizard cleared, pointer centred — away from the
EventArea edges that also open the Frame). QEMU monitor `screendump`, PPM → PNG.

| file | md5 (PPM) | rule | screen after `sendkey compose` |
|---|---|---|---|
| `a341-ruleoff-before.png` | `1d1f6ca6…` | OFF | (baseline, plain Home) |
| `a341-ruleoff-after.png`  | `a2352433…` | OFF | no Frame — only the focused widget's context menu (X 135 = `Menu` keysym; Sugar's frame binding is XF86MenuKB = X 147) |
| `a341-frame-open.png`     | `86648da9…` | ON  | **Frame open**: top toolbar + activity tray, bottom device tray, right friend tray |
| `a341-frame-closed.png`   | `1d1f6ca6…` | ON  | **byte-identical to the baseline** — Frame closed |

Key delivery (guest evmon, `/dev/input/event0`): rule OFF → `MSC_SCAN 221 (0xdd)`
→ `EV_KEY 127` (KEY_COMPOSE, kernel default); rule ON → `MSC_SCAN 221 (0xdd)` →
`EV_KEY 139` (KEY_MENU). i8042 IRQ1 +4 per press; IRQ12 (mouse) unmoved.
Kernel keycode readback (EVIOCGKEYCODE): rule ON → `0xdd -> 139`.

Full write-up: `../d96-xo1-keys-2026-12-28.md` § "Frame-key proof with the real
scancode".