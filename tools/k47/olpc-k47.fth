\ BEETX -- one boot script for both XO-1 (x86) and XO-4 (ARM)
\ K47 VERSION (made from boot/olpc.fth): never ship this one. k47.sh puts it on the card and takes it off.
\
\ Location on the SD card: partition 1 (FAT32, label XOBOOT), file \boot\olpc.fth
\ The XO-4 firmware (Q7C07) finds  ext:\boot\olpc.fth  on its own.
\ The XO-1 firmware (Q2F20) boots internal NAND by default: start this script
\ by hand with  ok boot sd:\boot\olpc.fth  (or from the boot stick with
\ ok boot u:\boot\olpc.fth ).  See docs/M0-BOOT-TEST.md.
\
\ Files next to this script on the same partition:
\     \boot\bzimage.xo1     XO-1 kernel, active (no initrd)
\     \boot\zimage.xo4      XO-4 kernel, active, with the device tree appended
\     \boot\bzalt.xo1, \boot\zalt.xo4     ALTERNATE slot: one boot via `xo-kernel try`, or the O key;
\                                         holds the release kernel outside a trial
\     \boot\k<tag>.xo1 / .xo4             kernels `xo-kernel use|try <tag>` can pick
\ File names stay 8.3 (like the stock vmlinuz / olpcrd.img): Open Firmware's
\ FAT code skips long-name entries (ofw/fs/fatfs/lookup.fth; M0, 2026-11-10).
\
\ Root filesystems are found by MBR partition UUID (disk signature 4f4c5043):
\     4f4c5043-02  XO-1 root      4f4c5043-03  XO-4 root
\
\ STATUS: DRAFT. Words used here are the same ones the stock 13.2 olpc.fth
\ uses (find-package, get-package-property, get-encoded-string, dn-buf,
\ expand$, boot-device, boot-file, ramdisk).  The only new one is $= .
\ Test interactively first -- see docs/M0-BOOT-TEST.md.

\ ---------------------------------------------------------------- helpers

\ Device part of the path the firmware loaded THIS script from, e.g.
\ "/sd/sdhci@d4280000/disk" -- so we load kernels from the same card.
: om-set-device-name  ( -- )
   " /chosen" find-package  if                       ( phandle )
      " bootpath" rot  get-package-property  0=  if  ( propval$ )
         get-encoded-string                          ( bootpath$ )
         [char] \ left-parse-string  2nip            ( dn$ )
         dn-buf place                                ( )
      then
   then
;

\ True on the XO-4: the root node's compatible string is "olpc,xo-cl4".
: om-xo4?  ( -- flag )
   " /" find-package  if                             ( phandle )
      " compatible" rot  get-package-property  0=  if  ( propval$ )
         get-encoded-string  " olpc,xo-cl4"  $=  exit
      then
   then
   false
;

\ ALTERNATE boot: the firmware's own one-shot "boot the alternate image" flag.
\ alternate? is true when the O game key is held at power-on, or when CMOS byte
\ 0x82 holds 'A' (XO-1: CMOS bank 1; XO-4: RTC RAM 0x12) -- the firmware then
\ writes 'N' back, so it applies to ONE boot only (ofw: cpu/x86/pc/olpc/
\ security.fth, set-alternate).  `xo-kernel try <tag>` (Linux) puts kernel <tag>
\ in the alternate slot (bzalt.xo1 / zalt.xo4) and sets the flag; the boot after
\ the trial is back on the active kernel whatever happened.  Outside a trial the
\ alternate slot holds the release kernel, so the O key is also the manual rescue.
[ifdef] alternate?
: om-alt?  ( -- flag )  alternate?  ;
[else]
: om-alt?  ( -- flag )  false  ;
[then]

\ ---------------------------------------------------------------- targets

: om-boot-xo4  ( -- )
   om-alt?  if
      cr ." BEETX: XO-4 (ARM) -- ALTERNATE (one boot): \boot\zalt.xo4" cr
      " ${DN}\boot\zalt.xo4" expand$  to boot-device
   else
      cr ." BEETX: XO-4 (ARM) -- loading \boot\zimage.xo4" cr
      " ${DN}\boot\zimage.xo4" expand$  to boot-device
   then
   " "  to ramdisk
   \ Kernel command line comes from the appended device tree (chosen/bootargs).
   " "  to boot-file
   boot
;

\ ttyUSB0: our USB null-modem cable (the XO-1 sees its end as ttyUSB0; the console attaches when
\ USB comes up and replays the boot log).  ttyS0: the internal UART, for anyone with an internal
\ serial adapter.  tty0 last, so /dev/console stays on the screen.
\ An alternate (trial) boot also turns a kernel panic, an oops or a soft lockup into a reboot after
\ 10 s, which lands back on the active kernel because the firmware has already cleared the flag.
\ The XO-1 touchpad stays in its default Mouse mode. GlideSensor (A-67, set here from 2026-12-15) reported
\ touches but no position on the real pad, so the pointer never moved; the owner's probe and live switch back
\ to Mouse proved it (O15, A-103, 2026-12-17). Do not add psmouse.hgpk_mode back without a hand test.
: om-boot-xo1  ( -- )
   om-alt?  if
      \ K47 ONLY (tools/k47): the ORIGINAL system in the internal flash, for one boot. Its own kernel and root;
      \ the ramdisk is its own initrd plus our pointer (tools/k47/ogclick.c). Its olpc.fth is NOT run: that one
      \ can update the firmware. Nothing here writes to the flash. panic=15: if it can't start, we come back.
      \ The message is held 3 s for the film: a start of the original without it means the firmware did not read our card.
      visible  cr ." K47: the original system in the internal flash, one boot" cr  d# 3000 ms
      " nand:\boot\vmlinuz"  to boot-device
      " ${DN}\boot\og.img" expand$  to ramdisk
      " ro root=mtd0 rootfstype=jffs2 console=ttyS0,115200 console=tty0 fbcon=font:SUN12x22 panic=15"  to boot-file
      ['] boot catch                      \ only comes back if it could not start: say so, then restart into ours
      visible  cr ." K47: the original did not start: "  ?dup  if  .error  then  cr  d# 15000 ms
      reset-all  exit
   else
      cr ." BEETX: XO-1 (x86) -- loading \boot\bzimage.xo1" cr
      " ${DN}\boot\bzimage.xo1" expand$  to boot-device
      " console=ttyS0,115200 console=ttyUSB0,115200 console=tty0 root=PARTUUID=4f4c5043-02 rootwait fbcon=font:SUN12x22 loglevel=6"
   then
   to boot-file
   " "  to ramdisk
   boot
;

\ ---------------------------------------------------------------- main

om-set-device-name
om-xo4?  if  om-boot-xo4  else  om-boot-xo1  then
