#!/bin/sh
# mk-v01-sdimage.sh BUILDROOT_DIR [OUTPUT_DIR] -- the v0.1 SD card image (Instruction 41).
# Combines output/xo1-v01 into one XO-1-only SD image: boot partition (olpc.fth + the
# xo-kernel file set) + the v0.1 rootfs + shared /home. Layout matches genimage-sd.cfg's
# XO-1 side: MBR disk signature 4f4c5043, root on partition 2 (PARTUUID 4f4c5043-02, what
# olpc.fth boots with), home found by LABEL=xo-home in fstab.
# Called by tools/build.sh v01 after the checks; can also be re-run on a finished build.
# Writing the card is the owner's (raw dd) -- RULES THAT BITE.
set -eu
BR=$1; O=${2:-$BR/output/xo1-v01}
EXT=$(cd "$(dirname "$0")/.." && pwd)
X=$O/images
[ -d "$O" ] || { echo "no output dir $O: run tools/build.sh v01 first" >&2; exit 1; }
[ -f "$X/bzImage" ] || { echo "no $X/bzImage: the kernel did not build" >&2; exit 1; }
[ -f "$X/rootfs.ext4" ] || { echo "no $X/rootfs.ext4: the rootfs did not build" >&2; exit 1; }
W=$BR/output/sdimage-v01; rm -rf "$W"; mkdir -p "$W/input/boot" "$W/root/home" "$W/tmp"
# The xo-kernel tooling (kept in v0.1) expects the release kernel three times: active,
# alternate slot, and the k618 tag. v0.1 has ONE kernel (the devmem-capable 6.18 build),
# so all three copies are the same file. There is no trial kernel in v0.1.
for f in bzimage.xo1 bzalt.xo1 k618.xo1; do cp "$X/bzImage" "$W/input/boot/$f"; done
cp "$EXT/boot/olpc.fth" "$W/input/boot/olpc.fth"
cp "$X/rootfs.ext4" "$W/input/xo1-rootfs.ext4"
GENIMAGE=$O/host/bin/genimage
[ -x "$GENIMAGE" ] || { echo "no genimage at $GENIMAGE (BR2_PACKAGE_HOST_GENIMAGE=y needed)" >&2; exit 1; }
# genimage calls mkdosfs, mcopy, mke2fs: use the host tools Buildroot built (as mk-sdimage.sh does)
export PATH="$O/host/bin:$O/host/sbin:$PATH"
# N10/A-70: no SSH key material may ship in the image inputs (boot tree, rootfs, root skeleton)
"$EXT/tools/check-no-keys.sh" "$W"
"$GENIMAGE" --config "$EXT/board/common/genimage-v01.cfg" --rootpath "$W/root" \
    --tmppath "$W/tmp" --inputpath "$W/input" --outputpath "$W"
( cd "$W" && sha256sum beetx-v01-xo1.img > SHA256SUMS )
SZ=$(du -h "$W/beetx-v01-xo1.img" | cut -f1)
echo "v0.1 SD image: $W/beetx-v01-xo1.img ($SZ)"
echo "Checksums:     $W/SHA256SUMS"
echo "The image is self-contained: any card at least as large as the image takes it;"
echo "leftover capacity stays unallocated (no resize step needed for v0.1)."