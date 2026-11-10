# M0: prove the shared `olpc.fth` on both XOs

Goal: one SD card. The XO-1 and the XO-4 each pick their own kernel from it.
Nothing on the internal storage is touched, and pulling the card restores
stock behaviour.

## What the real machines told us (recon 2026-11-09)

| | XO-4 (Q7C07) | XO-1 (Q2F20) |
|---|---|---|
| Root `compatible` | `olpc,xo-cl4` (script takes the XO-4 branch) | **none** (only `model "C2"`; script takes the XO-1 branch, as intended) |
| Firmware `boot-device` | `u:\boot\olpc.fth ext:\boot\olpc.fth int:\boot\olpc.fth ...`: **finds our SD card by itself** | `/pci/nandflash@c:\boot\vmlinuz`: **boots internal NAND directly, never looks at the SD card** |
| Security | `ww` tag: off | developer key installed: unsigned kernels allowed |

**XO-4:** insert the card and power on. It should print `OLPC Modern: XO-4 (ARM)`.

**XO-1: card in the slot, boot stick in USB, start it by hand once per boot.** The XO-1 firmware can't read
cards in its own SD slot (found 2026-11-10; stock Linux reads the slot fine), so it starts from the **boot stick**
(`olpc-modern-bootstick.img`, boot files only) and Linux takes its root from the card in the slot. Power on,
press **Esc** during the countdown, then at `ok`:
```
ok boot u:\boot\olpc.fth
```
It should print `OLPC Modern: XO-1 (x86)`. This changes nothing permanently. (`setenv boot-device ...` would make
it permanent; don't, unless the owner decides to.) The XO-1's firmware console is on its keyboard and screen;
the USB null-modem only carries Linux's console once our kernel runs (`console=ttyUSB0`), so start the serial
broker on the agent before typing `boot`.

## Step 1: test the detection by hand (no card needed)

Power on and press **Esc** during the countdown to get to the `ok` prompt.
Type each line and note the output. Each line is read-only.

```
ok " /" find-package drop " compatible" rot get-package-property drop get-encoded-string type
```
Expected output: `olpc,xo-cl4` on the XO-4. On the XO-1 this line fails (its tree has no root
`compatible`, per the recon); that is expected and harmless, and it is exactly why `om-xo4?` returns false there.

```
ok " olpc,xo-cl4" " olpc,xo-cl4" $= .
```
Expected output: `-1` (true). If it says `$=` is unknown, tell the architect. The
fallback is `compare 0=`.

```
ok " /chosen" find-package drop " bootpath" rot get-package-property drop get-encoded-string type
```
This shows the device the stock script booted from. With the SD card
inserted and booting from it, it should name the SD controller
(`/sd/sdhci@d4280000/disk` on the XO-4).

```
ok printenv boot-device
```
This confirms that the firmware searches the SD card for `\boot\olpc.fth`
(XO-4: `ext:`; XO-1: record it).

## Step 2: card with stock kernels (no new kernels yet)

1. Partition the 16 GB card as described in `board/common/genimage-sd.cfg`. For this
   test only partition 1 (FAT32, label `XOBOOT`) matters.
2. Copy `boot/olpc.fth` to `\boot\olpc.fth`.
3. Copy each machine's **stock** kernel there under our names:
   * XO-4: from the stock `/boot/` copy the kernel `vmlinuz` and save it as `zimage.xo4`.
   * XO-1: copy its stock `/boot/vmlinuz` and save it as `bzimage.xo1`.
4. Boot each XO with the card inserted.

**Pass:** the screen prints `OLPC Modern: XO-4 (ARM)` on the XO-4 and
`OLPC Modern: XO-1 (x86)` on the XO-1, and each kernel starts loading.
The kernel is expected to panic shortly after, because there is no root
filesystem and the stock kernels need their initrd. That's fine: M0 tests
the boot script, not the kernels.

**Found on the XO-1 (2026-11-10):** `boot sd:\boot\olpc.fth` said `can't open boot device` and `dir sd:\` showed
garbage names. Cause: our boot partition was FAT16 (mkfs.fat's default for 128 MB) but labelled FAT32 (type 0x0C),
and the firmware believed the label. Fixed in `genimage-sd.cfg` (forced FAT32); regenerate with
`scripts/mk-sdimage.sh` (no rebuild needed). Quick fix for an already-written card, from a Linux PC:
`sudo sfdisk --part-type /dev/sdX 1 e` (relabels partition 1 as FAT16; undo with `... 1 c`).
Read-only checks at `ok`: `dir sd:\`, `dir sd:1,\`, `dir sd:\boot`.

**Found on the XO-1 (2026-11-10), part 2:** the XO-1 firmware's SD slot can't read our cards (stock Linux reads the
same slot fine), so the XO-1 boots the script from a **USB stick** (`ok boot u:\boot\olpc.fth`) while Linux uses the
card in the slot. On the stick the script ran but `Can't open boot device` at the kernel: the firmware doesn't read FAT
long file names. Kernels are now `bzimage.xo1` / `zimage.xo4` (8.3 names, like the stock `vmlinuz`).

**Fail modes to report:** `$=` unknown; file not found (send the bootpath
output from step 1); the wrong branch taken on either machine.

## Step 3 (optional): network boot

The XO-4's firmware `boot-device` list includes `/usb/ethernet` and `/wlan`.
If loading the kernel over HTTP from the build host works, every kernel
test becomes "build, then power-cycle" with no card swapping. To try it at
the `ok` prompt with the USB-Ethernet adapter plugged in:

```
ok boot http:\\<build-host-ip>\zimage.xo4
```

(This syntax is from memory and has not been tested. If it is wrong, record
the error.)
