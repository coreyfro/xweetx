#!/bin/sh
# mk-sdimage.sh BUILDROOT_DIR -- combine output/xo1 + output/xo4 into one SD image.
# Expects: make O=output/xo1 xo1_defconfig all ; make O=output/xo4 xo4_defconfig all
set -eu
BR=$1; EXT=$(cd "$(dirname "$0")/.." && pwd)
X1=$BR/output/xo1/images; X4=$BR/output/xo4/images
W=$BR/output/sdimage; rm -rf "$W"; mkdir -p "$W/input/boot" "$W/root/home" "$W/tmp"   # root/home: genimage mountpoint for xo-home
cp "$X1/bzImage" "$W/input/boot/bzimage.xo1"
z=$(ls "$X4"/zImage.* 2>/dev/null | head -1); [ -n "$z" ] || z=$X4/zImage
cp "$z" "$W/input/boot/zimage.xo4"
cp "$EXT/boot/olpc.fth" "$W/input/boot/olpc.fth"
cp "$X1/rootfs.ext4" "$W/input/xo1-rootfs.ext4"
cp "$X4/rootfs.ext4" "$W/input/xo4-rootfs.ext4"
GENIMAGE=$BR/output/xo1/host/bin/genimage
# genimage calls mkdosfs, mcopy, mke2fs: use the host tools Buildroot built
export PATH="$BR/output/xo1/host/bin:$BR/output/xo1/host/sbin:$PATH"
"$GENIMAGE" --config "$EXT/board/common/genimage-sd.cfg" --rootpath "$W/root" \
    --tmppath "$W/tmp" --inputpath "$W/input" --outputpath "$W"
echo "SD image: $W/olpc-modern-sd.img"
echo "After writing it: grow partition 4 to fill the card (docs/SPEC.md, 'SD card')."
