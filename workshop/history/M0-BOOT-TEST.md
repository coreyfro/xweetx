# M0: prove the shared `olpc.fth` on both XOs

*Status at v0.1 (2026-12-24): M0 is done on the XO-1, and v0.1's card boots the XO-1 this way. The XO-4 half (its
kernel doesn't come up yet) is v0.2 work; the v0.1 card has no XO-4 partition.*

Goal: one SD card. The XO-1 and the XO-4 each pick their own kernel from it.
Nothing on the internal storage is touched, and pulling the card restores
stock behaviour.

## What the real machines told us (recon 2026-11-09)

| | XO-4 (Q7C07) | XO-1 (Q2F20) |
|---|---|---|
| Root `compatible` | `olpc,xo-cl4` (script takes the XO-4 branch) | **none** (only `model "C2"`; script takes the XO-1 branch, as intended) |
| Firmware `boot-device` | `u:\boot\olpc.fth ext:\boot\olpc.fth int:\boot\olpc.fth ...`: **finds our SD card by itself** | `/pci/nandflash@c:\boot\vmlinuz`: **boots internal NAND directly, never looks at the SD card** |
| Security | `ww` tag: off | developer key installed: unsigned kernels allowed |

**XO-4:** insert the card and power on. It should print `BEETX: XO-4 (ARM)`.

**XO-1: start our card by hand, once per boot.** Card in the slot **before** power-on. Power on, press **Esc**
during the countdown, then at `ok`:
```
ok boot sd:\boot\olpc.fth
```
It should print `BEETX: XO-1 (x86)`. **Fallback** if the firmware still can't read the card in the slot: the
boot stick (`olpc-modern-bootstick.img`, boot files only) in a USB port and `ok boot u:\boot\olpc.fth`; Linux
then takes its root from the card in the slot. (2026-11-10: the slot failed with the old card image, whose boot
partition the firmware misparsed; a card from the corrected image has not been tried in the slot yet. See below.) This changes nothing permanently. (`setenv boot-device ...` would make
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

**Pass:** the screen prints `BEETX: XO-4 (ARM)` on the XO-4 and
`BEETX: XO-1 (x86)` on the XO-1, and each kernel starts loading.
The kernel is expected to panic shortly after, because there is no root
filesystem and the stock kernels need their initrd. That's fine: M0 tests
the boot script, not the kernels.

**Found on the XO-1 (2026-11-10), causes confirmed in the Open Firmware source (openbios/openfirmware):**
1. `boot sd:\boot\olpc.fth` said `can't open boot device` and `dir sd:\` showed garbage names. Our boot partition
   was FAT16 with 65399 clusters (mkfs.fat's default for 128 MB). The firmware counts clusters without subtracting
   the reserved and FAT sectors (`ofw/fs/fatfs/device.fth`), got 65528, which is over its FAT32 threshold of 65525,
   and parsed the FAT16 volume as FAT32. The partition type byte plays no part (which is why relabelling it with
   `sfdisk` changed nothing). Fixed: `genimage-sd.cfg` forces FAT32, far from the boundary.
2. On a USB stick the script ran but the kernel gave `Can't open boot device`: the firmware skips FAT long-name
   entries (`ofw/fs/fatfs/lookup.fth`: "ignore a VFAT long file name"), so only 8.3 names can be opened.
   Kernels are now `bzimage.xo1` / `zimage.xo4`.
3. **Not established:** that the firmware can't read cards in the XO-1's SD slot. Its SD driver supports
   high-capacity cards and the XO-1's controller. Cause 1 explains the 16 GB card by itself; the one 2 GB test
   (`Can't open directory`, hand-formatted) is a single unexplained data point. **Test the corrected card in the
   slot first** (WP-HW3); the boot stick is the fallback.

`scripts/check-bootmedia.py` checks 1 and 2 on any card, stick or image, using the firmware's own arithmetic.
Read-only checks at `ok`: `dir sd:\`, `dir sd:\boot`, `dir u:\boot`.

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
