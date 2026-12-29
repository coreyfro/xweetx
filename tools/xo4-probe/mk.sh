#!/bin/bash
# mk.sh KERNEL_TREE [OUT_DIR]: build the probe for the XO-4 and for the emulator test (font from the kernel tree)
set -e
K=$(realpath "$1"); cd "$(dirname "$0")"; O=${2:-/tmp/xo4-probe}; mkdir -p "$O"
CC=${CROSS_COMPILE:-arm-linux-gnueabihf-}gcc; OC=${CROSS_COMPILE:-arm-linux-gnueabihf-}objcopy
F="-march=armv7-a -marm -mfloat-abi=soft -Os -fPIC -fvisibility=hidden -ffreestanding -nostdlib -fno-stack-protector -fno-builtin -Wall -Wno-array-bounds -Wno-unused-function -mno-unaligned-access"
python3 - "$K/lib/fonts/font_8x16.c" "$O/font.c" <<'P'
import re, sys
b = re.findall(r'^\s*(0x[0-9a-f]{2}),', open(sys.argv[1]).read(), re.M); assert len(b) == 4096
open(sys.argv[2], 'w').write('const unsigned char font[4096] __attribute__((visibility("hidden"))) = {' + ','.join(b) + '};\n')
P
for v in xo4 qemu; do
  if [ $v = qemu ]; then D="-DQEMU -DRAMBASE=0x40000000u -DSLOW=1000"; else D="-DRAMBASE=0u -DSLOW=60000000u"; fi
  $CC $F $D -c probe.c -o "$O/p.$v.o"; $CC $F -c "$O/font.c" -o "$O/f.o"; $CC $F -c start.S -o "$O/s.o"
  $CC -nostdlib -static -Wl,-T,link.ld,--build-id=none,-z,noexecstack,--no-warn-rwx-segments -o "$O/probe.$v.elf" "$O/s.o" "$O/p.$v.o" "$O/f.o" -lgcc
  $OC -O binary "$O/probe.$v.elf" "$O/probe.$v.bin"
done
$CC $F -c fakeofw.S -o "$O/fo.o"; $OC -O binary "$O/fo.o" "$O/fakeofw.bin"; $CC $F -c fakeofw-low.S -o "$O/fl.o"; $OC -O binary "$O/fl.o" "$O/fakeofw-low.bin"
ls -l "$O"/*.bin
