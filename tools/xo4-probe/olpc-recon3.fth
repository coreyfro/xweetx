\ XWEETX XO-4 recon stick 2 (2026-12-29). Reads and prints only; writes to no storage and changes no setting.
\ Every line runs under "try", so a word this firmware does not know cannot stop the rest.
\ Finding the stick and starting the file are the same words as in boot/olpc.fth, which this XO-4 has run.
: try  ( $ -- )  ['] evaluate catch  if  2drop ."  (not known)" cr  then  ;
" no-page" try
" visible unfreeze" try
cr ." XWEETX XO-4 recon 2" cr
" .rom cr" try
" dev /openprom .properties dend" try
" dev /memory .properties dend" try
" cr load-base ." try
" linux-base . cr" try

: om-set-device-name  ( -- )
   " /chosen" find-package  if                       ( phandle )
      " bootpath" rot  get-package-property  0=  if  ( propval$ )
         get-encoded-string                          ( bootpath$ )
         [char] \ left-parse-string  2nip            ( dn$ )
         dn-buf place                                ( )
      then
   then
;
: om-boot-probe  ( -- )
   " ${DN}\boot\zimage.xo4" expand$  to boot-device
   " "  to ramdisk
   " "  to boot-file
   boot
;
om-set-device-name
cr ." Linux starts in 5 seconds. Keep filming." cr
d# 5000 ms
om-boot-probe
