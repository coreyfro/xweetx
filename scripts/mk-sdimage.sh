#!/bin/sh
# mk-sdimage.sh BUILDROOT_DIR -- combine output/xo1 + output/xo4 into one SD image,
# plus a small boot-stick image (boot files only; see genimage-sd.cfg).
# Expects: make O=output/xo1 xo1_defconfig all ; make O=output/xo4 xo4_defconfig all
set -eu
BR=$1; EXT=$(cd "$(dirname "$0")/.." && pwd)
X1=$BR/output/xo1/images; X4=$BR/output/xo4/images
W=$BR/output/sdimage; rm -rf "$W"; mkdir -p "$W/input/boot" "$W/root/home" "$W/tmp"   # root/home: genimage mountpoint for xo-home
z=$(ls "$X4"/zImage.* 2>/dev/null | head -1); [ -n "$z" ] || z=$X4/zImage
# Release kernels three times each: active (what olpc.fth boots), alternate (one-shot trials and the O key), and the k618
# tag that `xo-kernel use 618` switches back to. Test kernels add k<tag>.xo1/.xo4 later.
for f in bzimage.xo1 bzalt.xo1 k618.xo1; do cp "$X1/bzImage" "$W/input/boot/$f"; done
# the firmware only loads what the zImage header declares: make it cover the appended device tree
python3 -I "$EXT/scripts/zimage-dtb-fix.py" "$z" >/dev/null
for f in zimage.xo4 zalt.xo4 k618.xo4; do cp "$z" "$W/input/boot/$f"; done
cp "$EXT/boot/olpc.fth" "$W/input/boot/olpc.fth"
cp "$X1/rootfs.ext4" "$W/input/xo1-rootfs.ext4"
cp "$X4/rootfs.ext4" "$W/input/xo4-rootfs.ext4"
GENIMAGE=$BR/output/xo1/host/bin/genimage
# genimage calls mkdosfs, mcopy, mke2fs: use the host tools Buildroot built
export PATH="$BR/output/xo1/host/bin:$BR/output/xo1/host/sbin:$PATH"
# N10/A-70: no SSH key material may ship in the image inputs (boot tree, rootfs, root skeleton)
"$EXT/tools/check-no-keys.sh" "$W"
"$GENIMAGE" --config "$EXT/board/common/genimage-sd.cfg" --rootpath "$W/root" \
    --tmppath "$W/tmp" --inputpath "$W/input" --outputpath "$W"
# Checksums: of the images, and of each boot file (to verify a written stick/card)
( cd "$W" && sha256sum olpc-modern-sd.img olpc-modern-bootstick.img > SHA256SUMS )
( cd "$W/input/boot" && sha256sum olpc.fth bzimage.xo1 bzalt.xo1 k618.xo1 zimage.xo4 zalt.xo4 k618.xo4 > "$W/BOOTFILES.sha256" )
echo "SD image:   $W/olpc-modern-sd.img"
echo "Boot stick: $W/olpc-modern-bootstick.img"
echo "Checksums:  $W/SHA256SUMS, boot files: $W/BOOTFILES.sha256"
echo "After writing it: grow partition 4 to fill the card (docs/SPEC.md, 'SD card')."
