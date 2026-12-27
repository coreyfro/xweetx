# K47: the original system and ours, filmed with nobody clicking

The XO-1 on the bench has two systems: ours on the SD card, OLPC's own 11.3 (build 883) in its internal flash.
These tools start the original once, click in it on a fixed clock while the camera films, and come back to ours.

## How it works

1. `k47.sh` swaps one file on **our** card's boot partition (`olpc.fth` for `olpc-k47.fth`) and adds `og.img`.
2. It sets the firmware's one-shot flag, the one `xo-kernel try` uses, and restarts. The firmware clears the flag itself,
   so every later start is ours again.
3. That one start loads the original's own kernel from its flash. `og.img` is the original's own initrd with three small
   files added: `ogclick`, a plan, and `ogclick-hook.sh`.
4. The hook takes the SD controller away, so the original can't see our card, and starts `ogclick`: a pointer with one
   button and no keys. It follows the plan, then asks for a normal restart, which brings ours back.
5. Our system gets the same `ogclick` with a plan for our screen, so both are clicked the same way at the same pace.
6. At the end the boot script goes back and `og.img` is removed.

We write nothing to the original's flash, log in nowhere, and don't run its `olpc.fth`, which can update the firmware.
The original does what it does in any session: it keeps a Journal entry for each activity it opened.

**Run `k47.sh check` first.** The firmware looks for a boot script on USB, then on our card, then in the flash. If it can't read the
card at one start, the original starts through its own script: no pointer, no restart, and only a hand can bring ours back. The film
tells the two apart: our way holds a line "K47: the original system in the internal flash" on the screen for 3 seconds.
(12-27: the first recon trip showed the original without a pointer and didn't come back. This is one possible cause; not proven.)

## Say this next to any number from it

- The original's power-on to Home includes the 3 seconds that the K47 line is held: subtract them.

- The original's ramdisk came from the SD card, and both starts are warm restarts. Boot times are a side result.
- One small helper process was in memory on each side while the activities opened.
- Both used the List view, where a click starts a new document, with the first launch right after a fresh start.

## Files

| File | What |
|---|---|
| `k47.sh` | the one command: `check`, `recon`, `rounds`, `finish` |
| `og.py` | takes the original's initrd out of `os883.img`, packs `og.img`, writes the plans, turns film pixels into screen pixels |
| `ogclick.c`, `ogclick-hook.sh` | the pointer, and what starts it in the original |
| `olpc-k47.fth` | `boot/olpc.fth` with a different one-shot branch; never ship it |

Needed in the work folder, both made on a PC, neither in the repo: `initrd.img` (`og.py initrd os883.img initrd.img`; the
file is `http://download.laptop.org/xo-1/os/official/883/os883.img`, md5 next to it) and `ogclick` (build line in `ogclick.c`).

Rehearsed 2026-12-27 with the real 11.3 system in QEMU, on screens 1024, 1152 and 1280 wide (the XO's is 1200): Home, the
List view and its scrolling, all four activities opening, Calculate and TurtleArt closing through the "name this entry"
box, the hidden card, the restart. Write's Stop button was cut off at 1152 and shown at 1280; by the widths it fits from
about 1155. The one-shot branch of `olpc-k47.fth` was run in gforth with stand-ins for the firmware's words, and `k47.sh`
against a pretend XO, failures included. Not testable there: the real firmware, the original's flash, our side's clicks.
The recon trip and the single first round are for those.
