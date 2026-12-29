# N84 (PARTIAL — superseded mid-run by A-369) — the XO-4 image with the EC fix 0005: three starts, three shutdowns

**Date:** 2026-12-29, ~09:32–09:57 PST. **Card:** N84 (A-368, P0). **Venue:** smarty
(Apps lane build tree + the XO-4 QEMU board model). **Result: the 0005 image built and
3/3 shutdowns powered off (EC 4c in the chip log + QEMU gone by itself every round) —
this proves the 0005 + xo4.c command-18 fixes work on the virtual board.**

> **UPDATE — A-369 (received mid-run, 10:00 PST) expanded N84:** it must now hold
> **0005 AND 0006** (the spi-pxa2xx direction-bit fix; "the check is no *Flush failed*"),
> carry `usr/sbin/xo-keytest`, an `XO4-sugar-<commit>.img` hard link, and the **new**
> `xo4.c` (`b4c09a22…`, was `bb974229…` — it now reports the port busy like the real one).
> A-369 §2 is explicit: *"If N84 is already built with 0005 only: keep that folder, apply
> 0006 and build again."* So **this 0005-only image is a partial step, not the finished
> N84** — the rebuild with 0006 is the next action. The evidence below stands as proof of
> the shutdown path; it is kept in `sdimage-xo4v02-a0888735/` per A-369 §2.

A-368 §2 named two causes of the D117 shutdown failure, both fixed upstream and both
exercised here: (a) the board model gave no answer to EC command 18 (battery memory) →
"timeout in STATE 3"; (b) the kernel's EC driver could throw away the EC go-ahead for the
next command (the power-off) → "timeout in STATE 1", for ever. Kernel patch
`patches/linux-xo4/0005-…do-not-lose-the-first-command.patch` is (b); the `xo4.c`
command-18 answer is (a). The architect's real-board result was "0 of 3 switched off
before, 3 of 3 after"; this card reproduces 3 of 3 on the virtual board with the rebuilt
image and the rebuilt QEMU.

## 1. The build (same recipe as N83, Apps lane)

- Tree synced Pi → smarty by bundle (fast-forward): `~/Build/Apps/xweetx` 13d595c3 →
  **a0888735**. Key build inputs sha256-verified identical on both ends:
  - `patches/linux-xo4/0005-…patch` = `0aa98601…`, `tools/xo4-vm/xo4.c` = `bb974229…`
    (both sha256 identical on the Pi and smarty).
- Kernel patched **afresh**: `make O=output/xo4-v02 linux-dirclean` then `FRESH=0
  tools/build-xo4.sh v02` (shared mode — gufo was up on smarty, so DEDICATED's 30 GB gate
  was not used; 4 jobs, MemoryMax 4G). The build log names the patch, as N84 requires:
  - `~/Build/Apps/build-logs/n84-xo4-20261229-0932.log`
  - line 64 `Applying 0001-platform-olpc-xo175-ec-restart-and-power-off-through-the-EC.patch`
  - line 74 `Applying 0004-spi-pxa2xx-olpc-xo175-ec-recover-a-stuck-link-to-the-EC.patch`
  - **line 79 `Applying 0005-platform-olpc-xo175-ec-do-not-lose-the-first-command.patch`**
  - `build exit 0` (kernel 6.18.70, ~17 min incremental).
- Image: `scripts/mk-xo4-sdimage.sh ~/Build/Apps/buildroot xo4v02` →
  `output/sdimage-xo4v02/beetx-v02-xo4.img`.

## 2. The checks (A-368 / N83 recipe)

`scripts/check-bootmedia.py <img> --xo4 --expect <BOOTFILES.sha256>` → **PASS**:
`olpc.fth`, `zimage.xo4`, `zalt.xo4`, `k618.xo4` all sha256-match, and each zImage header
covers the whole file (device tree loaded). The N10 no-keys gate inside
mk-xo4-sdimage.sh: `PASS: check-no-keys: ALL PASS`.

Kernel `.config` (A-365 §a — the wrong serial port stops a real XO-4):
`grep -E "CONFIG_DEBUG_LL|EARLY_PRINTK" output/xo4-v02/build/linux-6.18.70/.config` →
`# CONFIG_DEBUG_LL is not set` (the only other hit is the inert
`CONFIG_DEBUG_LL_INCLUDE="mach/debug-macro.S"`). **Off, as required.**

## 3. The kept image (new folder, named by the built commit)

`output/sdimage-xo4v02-a0888735/` (a0888735 = the tree the build ran from):
- `beetx-v02-xo4.img` — **2,017,460,224 bytes**, sha256
  `5fe44819b0784424ec26b1f2dc4239dcdf3923e731a8de110ffc9bd79bb9cccf`
- `SHA256SUMS` (`sha256sum -c` → `beetx-v02-xo4.img: OK`), `BOOTFILES.sha256`.

The owner's `output/sdimage-xo4v02-974fb34/` was **not touched or renamed** (A-366 §4,
A-368 §3) — confirmed still present after the run.

## 4. The QEMU board model, brought up to date and rebuilt

`tools/xo4-vm/xo4.c` (the command-18 answer, A-368 §2a) came in with the repo sync; the
source on smarty sha256-matches the repo (`bb974229…`, both ends). Rebuilt with
`tools/xo4-vm/mk-qemu.sh ~/xo4vm/dl/qemu-11.2.0.tar.xz ~/xo4vm` → ninja recompiled
`hw/arm/xo4.c.o` and relinked `~/xo4vm/build/qemu-system-arm` (09:32). The firmware
(`~/xo4vm/fw`, D114's mkfw.py product) is unchanged.

## 5. The card: three starts, three shutdowns (D117's way)

Driver `tools/xo4-vm/d84.py` (d117.py's shape, d84 file names): SD slot
`if=sd,index=0`, the image truncated to exactly 2 GiB, `snapshot=on`, `-device
usb-tablet`, three-report spaced clicks. Each round: boot → first-boot wizard (colour →
grade) → Home → central OwnerIcon → menu → **Shutdown**. Success = EC `4c` in the chip
log **and** QEMU exiting by itself.

| round | qemu pid | chip log | `4c` | cmd 18 (answered) | anomalies | qemu stderr | QEMU |
|---|---|---|---|---|---|---|---|
| 1 | 1669302 | d84-r1-chip.log (479 ln) | 1 | 67 / 67 | 0 | empty | **exited by itself** |
| 2 | 1671167 | d84-r2-chip.log (441 ln) | 1 | 55 / 55 | 0 | empty | **exited by itself** |
| 3 | 1672490 | d84-r3-chip.log (327 ln) | 1 | 19 / 19 | 0 | empty | **exited by itself** |

The last chip-log line of every round is the power-off the old image never sent:
`xo4: EC command 4c (00 00 00 00 00) -> 0 bytes`, after which QEMU calls
`qemu_system_shutdown_request` and the process is gone (`kill -0` fails). Command 18
(battery memory) is answered on every boot — `-> 1 bytes`, zero unanswered — so the
"timeout in STATE 3" of A-368 §2a does not occur. No `timeout`/`unimp`/`error`/`abort`/
`garbage`/`fail` line in any of the three chip logs, and QEMU's stderr is empty in all
three (clean exit, no crash).

Screens (smartys `~/xo4vm/run/`): `d84-r1-sugar.png` (wizard), `d84-r1-menu2.png` /
`d84-r2-menu3.png` / `d84-r3-menu.png` (the OwnerIcon menu with Shutdown, pre-shutdown),
`d84-r2-w1.png` (round-2 wizard). Each boot reached the Sugar wizard and Home cleanly —
no EC/SPI error loop on the display, which is where D117's loop was visible (now2.png).

### On "the kernel log has no 'timeout in STATE'" (venue note)

In this VM the 6.18 kernel console is the **display** (`console=ttyUSB0+tty0`; ttyUSB0 is
absent, and the serial socket carries only the firmware — 18 lines, as in d117.ser), and
`vm.py --klog` reads the 3.5.7 buffer layout, not 6.18. So the kernel-log evidence in this
venue is the chip log (QEMU-side EC traffic: command 18 answered, 4c → exit, zero error
lines), the QEMU self-exit, and the clean screen series. On a real XO-4 the null modem
carries the kernel console — where the architect saw "timeout in STATE". The absence of
any EC error in the chip log across three boots and three shutdowns, with command 18
answered every time and 4c reaching the board model every time, is the virtual-board
equivalent of "no timeout in STATE".

## 6. Reproduce

```
# build (smarty, Apps lane), kernel patched afresh:
cd ~/Build/Apps/buildroot && make O=output/xo4-v02 linux-dirclean
FRESH=0 ~/Build/Apps/xweetx/tools/build-xo4.sh v02 ~/Build/Apps/buildroot
# image + checks:
~/Build/Apps/xweetx/scripts/mk-xo4-sdimage.sh ~/Build/Apps/buildroot xo4v02
~/Build/Apps/xweetx/scripts/check-bootmedia.py output/sdimage-xo4v02/beetx-v02-xo4.img \
    --xo4 --expect output/sdimage-xo4v02/BOOTFILES.sha256
# QEMU board model:
~/Build/Apps/xweetx/tools/xo4-vm/mk-qemu.sh ~/xo4vm/dl/qemu-11.2.0.tar.xz ~/xo4vm
# three starts / three shutdowns (per round):
python3 ~/Build/Apps/xweetx/tools/xo4-vm/d84.py boot   # then wizard→Home→OwnerIcon→Shutdown
grep -c "command 4c" ~/xo4vm/run/d84.log              # 1, and the qemu pid is gone
```

## 7. Nothing else touched

The three other-lane guests (n60-v011, n46-a/b) and their tmux sessions untouched;
gufo on smarty untouched (build ran in shared mode beside it); .152 silent (null-modem
cable stays on the XO-4, A-368 §4); no `ttyUSB0` opened; the owner's
`sdimage-xo4v02-974fb34/` untouched; no deletes, no force-pushes, nothing public.

**Next (A-368 §4 order): N67's VM-based C-client re-proof** (harness committed:
`tools/wp13-zygote/d26-vm-{proof,inner}.sh` + `d26-wincheck.py`), then N82.