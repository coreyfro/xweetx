\ OLPC Modern -- one boot script for both XO-1 (x86) and XO-4 (ARM)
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
\     \boot\bzsafe.xo1, \boot\zsafe.xo4   release kernels, booted with the O key held
\     \boot\k<tag>.xo1 / .xo4             kernels `xo-kernel use <tag>` can activate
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

\ Hold the O game key at power-on to boot the SAFE kernel (bzsafe.xo1 / zsafe.xo4,
\ always the release kernel) instead of the active one (bzimage.xo1 / zimage.xo4,
\ which `xo-kernel use <tag>` switches between test kernels).  alternate? is the
\ firmware's own "O key held" test: the stock scripts of both XOs use it.
[ifdef] alternate?
: om-safe?  ( -- flag )  alternate?  ;
[else]
: om-safe?  ( -- flag )  false  ;
[then]

\ ---------------------------------------------------------------- targets

: om-boot-xo4  ( -- )
   om-safe?  if
      cr ." OLPC Modern: XO-4 (ARM) -- O key: SAFE kernel \boot\zsafe.xo4" cr
      " ${DN}\boot\zsafe.xo4" expand$  to boot-device
   else
      cr ." OLPC Modern: XO-4 (ARM) -- loading \boot\zimage.xo4" cr
      " ${DN}\boot\zimage.xo4" expand$  to boot-device
   then
   " "  to ramdisk
   \ Kernel command line comes from the appended device tree (chosen/bootargs).
   " "  to boot-file
   boot
;

: om-boot-xo1  ( -- )
   om-safe?  if
      cr ." OLPC Modern: XO-1 (x86) -- O key: SAFE kernel \boot\bzsafe.xo1" cr
      " ${DN}\boot\bzsafe.xo1" expand$  to boot-device
   else
      cr ." OLPC Modern: XO-1 (x86) -- loading \boot\bzimage.xo1" cr
      " ${DN}\boot\bzimage.xo1" expand$  to boot-device
   then
   " "  to ramdisk
   \ ttyUSB0: our USB null-modem cable (the XO-1 sees its end as ttyUSB0; the console attaches when
   \ USB comes up and replays the boot log).  ttyS0: the internal UART, for anyone with an internal
   \ serial adapter.  tty0 last, so /dev/console stays on the screen.
   " console=ttyS0,115200 console=ttyUSB0,115200 console=tty0 root=PARTUUID=4f4c5043-02 rootwait fbcon=font:SUN12x22 loglevel=6"
      to boot-file
   boot
;

\ ---------------------------------------------------------------- main

om-set-device-name
om-xo4?  if  om-boot-xo4  else  om-boot-xo1  then
