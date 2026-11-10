#!/bin/sh
# mk-sdimage.sh BUILDROOT_DIR -- combine output/xo1 + output/xo4 into one SD image,
# plus a small boot-stick image (boot files only; see genimage-sd.cfg).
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
# Checksums: of the images, and of each boot file (to verify a written stick/card)
( cd "$W" && sha256sum olpc-modern-sd.img olpc-modern-bootstick.img > SHA256SUMS )
( cd "$W/input/boot" && sha256sum olpc.fth bzimage.xo1 zimage.xo4 > "$W/BOOTFILES.sha256" )
echo "SD image:   $W/olpc-modern-sd.img"
echo "Boot stick: $W/olpc-modern-bootstick.img"
echo "Checksums:  $W/SHA256SUMS, boot files: $W/BOOTFILES.sha256"
echo "After writing it: grow partition 4 to fill the card (docs/SPEC.md, 'SD card')."
