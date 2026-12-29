# D116 — the virtual XO-4 session (A-366)

**Result: the VM boots to the first-boot wizard (colour step) and the display is
live, but the two input devices the card specifies (`-device usb-tablet
-device usb-kbd`) cannot be attached on the current board model — the wizard
cannot be advanced. This is the card's escape clause ("if clicks don't arrive:
report what the kernel log shows for the two USB devices and stop there").**

Same image as D114 (`beetx-v02-xo4.img`, `snapshot=on`), same board (`-M xo4`),
same firmware (`fw/stub.bin` + `fw/dropins.bin`). Driver: `tools/xo4-vm/d116.py`
(new — a persistent QMP + serial + input-injection driver; `vm.py` is one-shot
and takes no input).

## What was run

Disk-only config first (D114's exact argument set) to get a clean boot and the
kernel log, then the HID configs to characterise why input cannot arrive.

## Evidence (`d116-evidence-20261229/`)

| file | what it is |
|---|---|
| `d116-wizard-colour-2026-12-29.png` | the display: wizard **colour step** — "Click to change color:", red/cyan logo, Back/Next, a cursor. Identical md5 over 7+ min (a static screen — advancing needs a click). |
| `d116-klog.txt` | kernel printk buffer recovered from guest memory (`pmemsave` + scan, the `--klog` trick from `vm.py`). |
| `d116.ser` | firmware serial log (OpenFirmware Q7C07, "Boot device: /usb/disk:...", loads `zimage.xo4`). |
| `d116.log` | chip log (`-d unimp,guest_errors`): EC command traffic, M25P80 Read-ID "not supported" ×2 (non-fatal, as D114 found). |
| `d116-qemu-attach-errors.txt` | the two HID attach failures, regenerated fresh (below). |

## Finding 1 — the VM boots; the wizard is reachable but stuck at the colour step

The kernel log shows a complete boot: `sda` (the 2.02 GB stick) enumerated,
`EXT4-fs (sda3)` mounted, `VFS: Mounted root`, `Run /sbin/init`. The display
reaches the wizard colour step and stays there. Advancing it (and everything
after: Home, two activities, shutdown) needs a click; there is no pointer.

## Finding 2 — the two USB devices never reach the guest

Kernel log, USB section (verbatim):

```
usb 1-1: new full-speed USB device number 2 using mv-ehci
scsi host0: usb-storage 1-1:1.0
sd 0:0:0:0: [sda] 3940352 512-byte logical blocks: (2.02 GB/1.88 GiB)
sd 0:0:0:0: [sda] Attached SCSI disk
```

Device number 2 is the **only** USB device (1 is the root hub) — the storage
stick. The input subsystem shows no USB HID device at all:

```
usbcore: registered new interface driver usbhid     <- driver only, no device
usbhid: USB HID core driver                         <- driver only, no device
input: Power Button as .../spi0.0/input/input3      <- SPI, not USB
input: gpio-keys as .../input/input4                <- GPIO, not USB
atkbd serio1: keyboard reset failed on sp/serio1    <- PS/2, and it failed
```

So the answer to the card's question is: **the kernel log shows no USB HID
devices — only the storage stick.** The tablet and keyboard were never on the
bus for the guest to enumerate.

## Finding 3 — why they cannot attach (QEMU side)

The board's USB controller (`xo4.c` instantiates `TYPE_CHIPIDEA` bare) presents
**one high-speed-only port**, and the disk takes it. Two attach failures, fresh
(`d116-qemu-attach-errors.txt`):

```
### storage + usb-tablet (no hub) ###
qemu-system-arm: -device usb-tablet: tried to attach usb device QEMU USB Tablet
  to a bus with no free ports                          (exit 1)

### usb-hub + storage + usb-tablet + usb-kbd (hub first) ###
qemu-system-arm: -device usb-hub: Warning: speed mismatch trying to attach
  usb device "QEMU USB Hub" (full speed) to bus "usb-bus.0", port "1"
  (high speed)                                         (exit 1)
```

- **Port exhaustion:** storage + tablet → "no free ports". One port, the disk
  owns it.
- **The hub cannot multiply the port:** QEMU's `usb-hub` carries a full-speed
  USB descriptor (`usb_desc_init` sets `dev->speedmask` from the descriptor);
  the chipidea port is high-speed; `hw/usb/bus.c` (~499) intersects the two
  masks and, on a miss, prints the "Warning:" and then `error_setg` + return —
  so it is **fatal**, not a warning (exit 1). The hub can never attach to this
  bus, so the tablet+keyboard pair has nowhere to go.
- Individually `usb-tablet` and `usb-kbd` *do* attach (verified: each exits
  clean when it is the only USB device) — it is purely the port count plus the
  full-speed hub that blocks the pair.
- Keys cannot be faked either: HMP `sendkey` → `qmp_send_key` → the input
  layer, which needs a keyboard *device*; with none attached the events go
  nowhere.

## Finding 4 — serial silence, and the shutdown question

- The kernel prints nothing to the QEMU serial socket because the image's
  command line puts the console elsewhere (recovered from memory):
  `console=ttyUSB0,115200 ... console=ttyS2,115200` — neither is the UART
  `-serial` exposes. (Confirms D114's "serial silence = cmdline console
  config", now with the exact command line.) The firmware log *is* on serial.
- Shutdown: QMP `system_powerdown` at the wizard was accepted (`{'return': {}}`)
  but the guest did **not** power off (still running after 6 s, no EC command
  4c in the chip log). The card's menu-driven shutdown + EC-4c check could not
  be exercised (no input), and the QMP alternative did not fire at this boot
  stage.

## Options for the architect (all need a call — none taken)

1. **Board change** (`tools/xo4-vm/xo4.c` / the chipidea model): give the board
   a second USB port, or a port that accepts full-speed. Board identity is
   proof-relevant (D114 tracks "xo4.c unchanged"), so this needs sign-off.
2. **QEMU change + rebuild:** make `usb-hub` high-speed-capable (one line in
   `dev-hub.c` realize) so it attaches and its 8 downstream ports serve
   storage+tablet+keyboard. This drifts the recorded QEMU build (D114 logs
   "QEMU 11.2.0 sha baae6eac…"), so it needs sign-off too.
3. **Run without input:** screenshots of whatever boot stage is reachable
   (done here — the colour step), no wizard completion.
4. **SD boot + a single HID device:** `vm.py` documents `-drive if=sd` as a disk
   option; if the image boots from SD the USB port frees for *one* HID device —
   but that is clicks *or* keys, not both, and the firmware already logged
   "SD card did not power up", so the SD path is unproven.

## Not done (blocked, not skipped)

Wizard name/colour completion, Home, Calculate, Write (typing), Terminal
(`free -m`, `uname -a`, `dmesg`), My Settings, menu shutdown — all require
input that cannot be delivered on the current board model. Stopped at the
escape clause, as the card directs.