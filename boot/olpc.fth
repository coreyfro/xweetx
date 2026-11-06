\ OLPC Modern -- one boot script for both XO-1 (x86) and XO-4 (ARM)
\
\ Location on the SD card: partition 1 (FAT32, label XOBOOT), file \boot\olpc.fth
\ Both firmwares search  ext:\boot\olpc.fth  (XO-4) / sd:\boot\olpc.fth (XO-1)
\ on their own; nothing has to be changed in firmware settings.
\
\ Files next to this script on the same partition:
\     \boot\bzImage-xo1     XO-1 kernel (no initrd)
\     \boot\zImage-xo4      XO-4 kernel with the device tree appended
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

\ ---------------------------------------------------------------- targets

: om-boot-xo4  ( -- )
   cr ." OLPC Modern: XO-4 (ARM) -- loading \boot\zImage-xo4" cr
   " ${DN}\boot\zImage-xo4" expand$  to boot-device
   " "  to ramdisk
   \ Kernel command line comes from the appended device tree (chosen/bootargs).
   " "  to boot-file
   boot
;

: om-boot-xo1  ( -- )
   cr ." OLPC Modern: XO-1 (x86) -- loading \boot\bzImage-xo1" cr
   " ${DN}\boot\bzImage-xo1" expand$  to boot-device
   " "  to ramdisk
   " console=ttyUSB0,115200 console=tty0 root=PARTUUID=4f4c5043-02 rootwait fbcon=font:SUN12x22 loglevel=6"
      to boot-file
   boot
;

\ ---------------------------------------------------------------- main

om-set-device-name
om-xo4?  if  om-boot-xo4  else  om-boot-xo1  then
