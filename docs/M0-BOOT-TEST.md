# How one card starts both XOs

The XO-1 and the XO-4 have different processors, so each needs its own Linux. One small script on the card decides:
[`boot/olpc.fth`](../boot/olpc.fth). Both laptops' firmware (Open Firmware) can run it. Nothing is written to the laptop itself; without
the card or stick it starts its old system again.

(The name of this page comes from milestone 0, in November 2026, when this was the first thing we tried. The long record of that test:
[`../workshop/history/M0-BOOT-TEST.md`](../workshop/history/M0-BOOT-TEST.md).)

| | XO-1 | XO-4 |
|---|---|---|
| Finds our card by itself | many don't: press **Esc** at the start, then type `boot sd:\boot\olpc.fth` | yes, card or USB stick |
| The script knows it by | having no `compatible` name | the name `olpc,xo-cl4` |
| It prints | `BEETX: XO-1 (x86)` | `BEETX: XO-4 (ARM)` |
| Kernel file | `bzimage.xo1` | `zimage.xo4` |
| Second kernel: hold the **O** game key while switching on | `bzalt.xo1` | `zalt.xo4` |

From a USB stick, type `boot u:\boot\olpc.fth` instead.

## Two things about this firmware that cost us days

1. **The boot partition must be FAT32.** The firmware counts the size of a FAT16 partition in its own way. Ours was just at the limit, so it
   took FAT16 for FAT32 and showed garbage.
2. **Short file names only** (eight letters, a dot, three letters). It skips long ones, so a file with a long name does not exist for it.

`scripts/check-bootmedia.py` checks both, with the firmware's own arithmetic, on a card, a stick or an image file.

## Looking around at the `ok` prompt, safely

These only read:

```
dir sd:\boot
dir u:\boot
printenv boot-device
```
