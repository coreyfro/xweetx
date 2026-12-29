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

## 2026-12-29: on the real XO-4 (firmware Q7P01)

**First Linux text on a real XO-4.** Probe complete, kernel INTACT, all five blocks, the kernel's text up to `legacy console [tty0] enabled` at 0.010 s;
nothing after it. From there on that kernel writes only to a console the screen didn't show, so the stop lies between 0.01 s and the screen driver
(about 1.2 s in the emulator). The next step there is the processor's own timer (TWD), which OLPC's kernel doesn't use on this machine: suspected, not proven.

**Recon 2** (`timer-check.patch` on top of `kernel-diag.patch`, the same script with 5 s wait; added to the kernel command line: `keep_bootcon initcall_debug log_buf_len=1M
initcall_blacklist=simpledrm_platform_driver_init`): text stays visible to the end; before the first wait it checks that the timer interrupt arrives, tries cures one
by one and names the one that worked; it tests the TWD by hand and goes on without it; every 20 s a summary line. Tested on the virtual XO-4: healthy, and
with three faults put in on purpose (`xo_break=1` interrupt off, `2` timer stopped, `3` TWD dead; `xo_halt` stops there for reading).

**Recon 2's answer (same night, real XO-4):** the normal timer is healthy (24 ticks in 0.1 s, 25 is right). The last line on the screen comes just before the
first access to the TWD at e0000600: touching it stops the machine for good. So the kernel must leave it alone (`board/xo4/mmp3-olpc-xo-4.dts`).

**Recon 3** (`timer-check.patch`, `olpc-recon3.fth`) doesn't touch the TWD (its node is disabled in the kit's device tree) and names each step, also the SCU next to it. `xo_break=3` is gone.

**Recon 3's answer (same night): our Linux 6.18 runs on a real XO-4.** It got through its whole start and was still running after 88 s ("XO SUMMARY 3", 25 ticks); the display,
the timer, USB and an FTDI null modem (`ttyUSB0`) work. The stick holds no system, so it waits for one. New fault: the port to the EC stays busy, "Flush failed" every 3.2 s, and
the machine stands still for that long each time. `patches/linux-xo4/0004` should cure it: proven on the virtual XO-4 only. Not known yet: SD card, keyboard, touch, Wi-Fi, sound,
the second processor, the normal screen driver (simpledrm, switched off in the kit).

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
