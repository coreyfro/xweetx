# xo4-vm: a virtual XO-4

An emulated XO-4 that runs **OLPC's real firmware** (Q7C07) and starts a system from SD card, internal storage or USB the way
the real laptop does. For finding start problems at the desk. Not a replacement for the real XO-4.

**A private test tool, written with AI help. Never send `xo4.c` or the small QEMU changes to QEMU: the project does not take
AI-written code.** No OLPC file, firmware or image is in this repository; download them yourself.

| File | What it does |
|---|---|
| `mk-qemu.sh TARBALL DIR` | builds QEMU 11.2.0 with the board `xo4` (about 2 minutes on 4 cores) |
| `xo4.c` | the board: two processors, memory, both interrupt controllers, timers, serial ports, flash, clock chip, SD/eMMC, USB, the EC's packet protocol, and the display chip **including its freeze** |
| `mkfw.py ROM DIR` | prepares the firmware from `q7c07.rom`, with made-up manufacturing data |
| `unzd.py IN.zd OUT.img` | unpacks an OLPC `.zd` image and checks every block |
| `vm.py` | runs it: pictures at set times, serial log, typing at the `ok` prompt. `vm.py` alone prints the help |

    mk-qemu.sh qemu-11.2.0.tar.xz ~/xo4vm
    mkfw.py q7c07.rom ~/xo4vm/fw
    vm.py ~/xo4vm/build/qemu-system-arm ~/xo4vm/fw run1 15,40 -- -drive if=none,id=u,file=stick.img,format=raw,snapshot=on -device usb-storage,drive=u

Always `snapshot=on`: nothing is written to the image.

## What it found (2026-12-29)

**The XO-4's black screen.** In a normal start the firmware freezes the display: the DCON chip keeps the last picture, whatever
the computer draws. OLPC's kernel releases it early. Ours has that driver only as a module, which loads after the root file
system. With `boot/olpc.fth` as it was, the screen stays on the logo and a grey dot for ever; with `XO4_SEE=1` one sees Linux
starting normally behind it. `boot/olpc.fth` now releases the display before the jump, and the kernel's text appears.

Tested with 6.18.70 built with the settings of the December 15 kernel, not with that very file. **On a real XO-4 not yet proven:** another
fault may be waiting behind this one.

Also seen: our kernel gets through all its drivers to "Waiting for root device", from SD and from USB; the recon stick
(`tools/xo4-probe/`) works with the real firmware as planned; the debug output on serial port 3 did **not** stop the start here.
OLPC's 13.2.11 for the XO-4 starts from the
untouched image through the firmware's own signed route: start animation, Fedora 18 with its services. Its graphics screen turns
white and closes again; the missing graphics chip is the likely reason, not checked. Use it from the SD slot: this board's internal storage refuses writes.

## Where it differs from the real XO-4

- Starts after the first boot stage (that code runs on another processor), so what that stage switches on is not covered.
- Firmware Q7C07; the owner's XO-4 has Q7P01.
- No touchscreen, Wi-Fi, keyboard, touchpad, sound, 3D or motion sensor. Memory timing, caches and heat don't exist here.
- The processor is a Cortex-A9 with the PJ4B's number. It lacks the iWMMXt instructions; the old 3.5.7 kernel announces them
  to its programs, so that kernel needs `XO4_POKE=628b80=e1a00000,628b88=e1a00000` (hides the announcement in memory only).
- The EC works since 2026-12-29 (switching the port off no longer empties its FIFOs, as on the real chip). "timeout in STATE 3" was command 18, which the model left without an answer: fixed. After it, and sometimes at the start, came "timeout in STATE 1": a bug in the kernel's driver, fixed by `patches/linux-xo4/0005`. With the old driver the full system did not switch off (D117).
- Switch-off and restart look the same here: the emulator ends. **`NAME.log` tells them apart: EC command 4c = off, 4b = restart.** On 12-29 that line showed why `reboot` switched the real XO-4 off.
- Sound: a card appears and takes a tone, but there is no sound chip, so `rt5631` errors are normal.
- `XO4_EC_STUCK=1` in the environment makes the EC's port busy until it is reset. A kernel without `patches/linux-xo4/0004` then shows what the real XO-4 showed: "Flush failed" every 3 s.
- A chip register that is missing here reads 0. `NAME.log` lists every one touched for the first time.
