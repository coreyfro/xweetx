# xo4-probe: see where an XO-4 stops

The XO-4 has no serial port we can reach, and a kernel that dies early shows nothing. This kit makes the start visible on the
XO-4's own screen. It reads and draws only: no storage is touched, no setting changed.

| Part | What it shows |
|---|---|
| `olpc.fth` | boot script for the stick: firmware version, memory map, load addresses; then starts the probe after 20 seconds |
| `start.S`, `probe.c` | the probe. The firmware starts it as if it were a kernel. Lower half of the screen: processor state, whether memory mapping and caches are on, where the screen really is, serial port clocks, whether the kernel arrived undamaged. Then it switches mapping and caches off properly and starts the real kernel. A crash before Linux has its own handlers is shown in red |
| `kernel-diag.patch`, `diag.fragment` | diagnostic kernel 6.18: coloured blocks for the unpacker's steps (yellow entered, orange caches on, cyan unpacking, blue unpacked, green jumping, red error), then the kernel's text from its first instruction on, in the upper half |
| `fakeofw.S`, `fakeofw-low.S`, `shot.py` | the test: an emulated ARM board left the way the firmware leaves the XO-4, and a picture of its screen |

`mk.sh KERNEL_TREE` builds the probe; `mkprobe.py` puts a kernel behind it. The kernel is built from `mmp2_defconfig` +
`board/common/linux-common.fragment` + `board/xo4/linux.fragment` + `board/xo4/qemu-test.fragment` + `diag.fragment`, with
`patches/linux-xo4/` and `kernel-diag.patch`; the same file runs in the emulator and on the XO-4. For the XO-4 the device
tree is appended and `scripts/zimage-dtb-fix.py` run on it before `mkprobe.py`.

**Tested 2026-12-28, in the emulator only:** (1) board `virt`: probe, diagnostic kernel, up to "Waiting for root device"; (2) board
`midway` (`BOARD=midway`), memory at address 0: the exact file for the XO-4, up to the console, with warnings for the chips that
board lacks; (3) a kernel that crashes at once: shown in red. Not covered: the XO-4's own chips and its real firmware.
**2026-12-29:** the same two files, unchanged, started by OLPC's real firmware on the virtual XO-4 (`tools/xo4-vm/`): report drawn, kernel INTACT, kernel's text appears.

## Reading the photo

| Photo shows | Meaning |
|---|---|
| firmware text only, no yellow line | the firmware never started the file, or the screen is elsewhere |
| "kernel ... DAMAGED" | loading or copying goes wrong; our kernel was never at fault |
| probe text, no coloured block | the jump into the unpacker fails |
| blocks stop at orange or cyan | the unpacker dies: caches or memory |
| all five blocks, no text above | the kernel dies in its first instructions |
| text above | the last line names the place |
| the whole screen is kernel text | it runs; the earlier black screen came from how the firmware leaves the machine |
