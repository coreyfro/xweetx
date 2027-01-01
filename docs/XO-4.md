# The XO-4: where we are

The XO-4 (2013) has an ARM processor, a touchscreen and up to 2 GB of memory. XWEETX for it is planned for v0.2. It runs from an SD card or a USB
stick, like on the XO-1, and writes nothing to the laptop's own storage.

**State on 2026-12-29**, from one real XO-4 running our test image:

| | |
|---|---|
| Linux 6.18 and Sugar start | yes |
| Screen, keyboard, touchpad | yes; the built-in keyboard reacts slowly, on OLPC's own system too |
| Wi-Fi | yes, joins by itself. At half of the usual speed between card and processor: at full speed it fails, and we don't know why yet |
| Battery and power button | recognised; the battery's state is read without errors |
| Touchscreen | moves the pointer, but a tap does not click yet |
| Sound | partly. On the real one a tone from the speaker arrives in its own microphone (2027-01-01; with the speaker muted, nothing arrives). Recording alone is still silent |
| Restart | today's test image switches off instead: our own mistake. The right command, sent by hand over the network, brought the real XO-4 back in 73 seconds; the next image sends it itself |
| Second processor core | not yet: switched off. Linux gave it no clock tick; fixed, and both work on our virtual XO-4. The real one must decide |
| Restart by the chip's own watchdog | impossible: the chip hangs, a known fault of it (errata 472630, noted in OLPC's firmware). Only the power chip can restart it |
| Outdoor (black and white) mode of the screen, sleep, camera | not started |
| Sharing with another XO | the XO-1 and the XO-4 find each other on the network; sharing an activity is not tested yet |

**How we test without wearing out the real one:** a virtual XO-4 that runs OLPC's own firmware, [`../tools/xo4-vm/`](../tools/xo4-vm/README.md).
It showed us the cause of the black screen, of the fault in the link to the power chip, and of the missing sound.

**What we changed in Linux for it:** [`../patches/linux-xo4/`](../patches/linux-xo4/). What we want to give back to Linux, in plain words:
[`../patches/upstream-drafts/EXPLAINED.md`](../patches/upstream-drafts/EXPLAINED.md).
