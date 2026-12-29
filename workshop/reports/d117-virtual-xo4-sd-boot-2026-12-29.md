# D117 — the virtual XO-4 from the SD slot, with clicks (A-367 §1)

2026-12-29, on smarty (`~/xo4vm/run/`), driver `tools/xo4-vm/d117.py`. This run recovered the previous
run's session (A-313: it was cut at the cron boundary ~07:35 with the guest up and the work half-done) and
completed the card's steps. The guest ran ~88 minutes end to end.

## What was run

QEMU `-M xo4` (the recorded build), the image mounted in the **SD slot**:
`-drive if=sd,index=0,file=~/xo4vm/run/d117.img,format=raw,snapshot=on` — a copy of the v02 image truncated
to exactly 2 GiB (`truncate -s 2G`), `snapshot=on` so the retained image is never written — **no USB disk**,
and `-device usb-tablet` on the high-speed chipidea port the disk used to own. Clicks are three separate
spaced HID reports (move, press, release) per `825393a`.

## Evidence (`d117-evidence-20261229/`)

| file | what it is |
|---|---|
| `d117-boot.ser` | firmware serial: **the SD boot** — `Boot device: /sd/sdhci@d4280000/disk:\boot\olpc.fth`, `BEETX: XO-4 (ARM) -- loading \boot\zimage.xo4` |
| `d117-boot1.png` | Sugar's first-boot wizard ("Click to change color:") — it booted and is running Sugar |
| `d117-nav3.png` | the Home ring (reached via the activity's Stop button) |
| `d117-list.png` | List view — Calculate's row |
| `d117-calc2.png` | Calculate open |
| `d117-calc4.png` | the **"2+3" = "5"** equation card, typed with Calculate's own buttons |
| `d117-stop1.png` | Stop (the octagon) closes Calculate → Home |
| `d117-umenu.png` | the user menu (OwnerIcon): Shutdown / Restart / Logout / My Settings / Register |
| `d117-settings.png` | My Settings (the control panel) open |
| `d117-back.png` | back at Home after My Settings |
| `d117-umenu2.png` | the user menu again, for the Shutdown step |
| `d117-off.png` | the shutdown log — ends "Requesting system poweroff" |
| `d117-now2.png` | the EC error loop **after** the poweroff request — the machine never powered off |
| `d117-chip.log` | the chip log: all EC traffic; **no 0x4c anywhere** |

## Finding 1 — it starts from the SD slot

The serial log (`d117-boot.ser`) shows OFw booting from the SD slot: `Boot device:
/sd/sdhci@d4280000/disk:\boot\olpc.fth`, then `BEETX: XO-4 (ARM) -- loading \boot\zimage.xo4`. It reaches
Sugar's first-boot wizard (`d117-boot1.png`) — the very step D116 was stuck on; D117's working input
(usb-tablet + spaced clicks) gets through it.

Note for the real XO-4 (O10): the firmware still prints **"SD card did not power up"** during its early
probe (`d117-boot.ser` lines 6 and 10) *even though the SD boot then succeeds* — that line is not a
reliable indicator of whether the card will boot.

## Finding 2 — clicks arrive (the spaced-report fix)

`825393a`: a click is three separate spaced HID reports (abs move, press, release); a batched
press+release delivers only the final state (usb-hid keeps one pending report and the FS interrupt endpoint
is polled every 10 ms), so the cursor moves but nothing clicks. With the spaced shape every click landed;
all navigation in this session was click-driven.

## Finding 3 — the card's steps, completed

| step | picture | result |
|---|---|---|
| starts from SD | `d117-boot.ser`, `d117-boot1.png` | yes — OFw loads `\boot\zimage.xo4` from `/sd`; reaches the Sugar wizard |
| Next to Home | `d117-nav3.png` | Home ring reached (via the activity Stop button) |
| Calculate from the List | `d117-list.png`, `d117-calc2.png` | List view (hamburger) → Calculate opens |
| `2+3=` with its own buttons | `d117-calc4.png` | keypad 2, +, 3, = → the "2+3" = "5" equation card |
| Stop | `d117-stop1.png` | the octagon Stop closes Calculate → Home |
| My Settings and back | `d117-umenu.png`, `d117-settings.png`, `d117-back.png` | OwnerIcon → user menu → My Settings (control panel) opens; its X returns to Home |
| Shutdown from the menu | `d117-umenu2.png`, `d117-off.png`, `d117-now2.png` | userland shuts down cleanly; **the machine does not power off — Finding 4** |

## Finding 4 — Shutdown does not complete: no EC 0x4c, the guest hangs in an EC error loop

The menu's Shutdown ran a clean userland shutdown (`d117-off.png`): "Stopping network / dbus-daemon /
udevd / klogd / syslogd", "EXT4-fs (mmcblk1p2): unmounting filesystem", "The system is going down NOW!",
"Sent SIGTERM … SIGKILL to all processes", "Requesting system poweroff".

- **EC 0x4c never appears in the chip log** (`d117-chip.log`, the whole log). The only EC traffic is the
  routine poll (0x15, 0x18, 0x16, 0x10, 0x17, 0x13, 0x11, 0x1f, 0x08, 0x4a, 0x54, 0x53, 0x38, 0x19).
- The board model would act on it: `xo4.c` line 287 —
  `if (c[0] == 0x4c || c[0] == 0x4b || c[0] == 0x28) qemu_system_shutdown_request(...)`. The guest never sent it.
- After "Requesting system poweroff" the guest fell into a repeating EC/SPI error loop (`d117-now2.png`):
  `olpc-xo175-ec spi0.0: EC cmd error: timeout in STATE 1` / `pxa2xx-spi d4037000.spi: transfer aborted` /
  `olpc-xo175-ec spi0.0: 2 bytes of garbage in Tx FIFO!`, with kernel timestamps still advancing
  (5258 → 5337 s). The machine stayed powered; QEMU kept running (104% CPU).
- The same EC/SPI flakiness was present at boot ("timeout in STATE 3", "garbage in Tx FIFO", "transfer aborted").

**Reading (interpretation, not proven):** the guest's power-off path goes through the `olpc-xo175-ec`
driver, and that SPI channel does not complete against the virtual EC — so the power-off command never
reaches the board model and `qemu_system_shutdown_request()` never fires. Whether the XO-4 guest kernel
powers off via EC 0x4c at all, or via a register the model does not implement, is not established here.

**VM stopped** (QMP `quit`) once the evidence was captured; it was hung at 104% CPU and every card step was
done. The driver and the 2 GiB scratch copy are left in `~/xo4vm/run/` for a re-run.

## Options for the architect (rule 12 — none taken)

The power-off gap is a board-model / EC fidelity question, relevant to O10 (the real XO-4):

1. Establish what the XO-4 guest kernel actually uses to power off (EC 0x4c? a PM register?) and implement
   that path in `xo4.c` so the VM can power off.
2. Accept that the VM halts but does not power off (enough for most testing) and record it.
3. Investigate the `olpc-xo175-ec` SPI flakiness (timeouts at boot and shutdown) as a separate fidelity item.

None taken; the shutdown finding is reported as-is.

## Not done

Nothing within the card's scope was skipped. The card's open question — "EC command 4c in the chip log?" —
is answered: **no** — and why (Finding 4).