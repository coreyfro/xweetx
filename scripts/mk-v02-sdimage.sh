#!/bin/sh
# mk-v02-sdimage.sh BUILDROOT_DIR [OUTPUT_DIR] [FLAVOUR] -- the v0.2-pre SD card image
# (A-29 / Instruction 43 B1), and since A-41/B6b (2026-12-14) the v02chat card image.
# FLAVOUR is v02 (default), v02chat, v02cy (A-49/N6, 2026-12-16: the v02chat
# stack with cythonized sugar3 leaves), or v02zy (WP-13/N25, A-98, 2026-12-17:
# the v02chat stack with the D26-proven activity zygote -- K8's card image
# after O14); each writes its own directory with its own
# SHA256SUMS: output/sdimage-v02/beetx-v02pre-xo1.img,
# output/sdimage-v02chat/beetx-v02chat-xo1.img, or output/sdimage-v02cy/beetx-v02cy-xo1.img.
# The v02 directory stays the owner's
# write source until an image carries its changes and passes C7 (A-33 pattern);
# a v02chat build NEVER touches output/sdimage-v02/.
# Combines output/xo1-<flavour> into one XO-1-only SD image: boot partition (olpc.fth + the
# xo-kernel file set) + the rootfs + shared /home. Layout matches genimage-v02.cfg's
# XO-1 side: MBR disk signature 4f4c5043, root on partition 2 (PARTUUID 4f4c5043-02, what
# olpc.fth boots with), home found by LABEL=xo-home in fstab.
# Called by tools/build.sh after the checks; can also be re-run on a finished build.
# Writing the card is the owner's (raw dd) -- RULES THAT BITE.
set -eu
BR=$1; O=${2:-$BR/output/xo1-v01}; FL=${3:-v02}
EXT=$(cd "$(dirname "$0")/.." && pwd)
case "$FL" in
  v02)     IMG=beetx-v02pre-xo1.img;  CFG=$EXT/board/common/genimage-v02.cfg ;;
  v02chat) IMG=beetx-v02chat-xo1.img; CFG=$EXT/board/common/genimage-v02chat.cfg ;;
  # A-49/N6 (2026-12-16): v02cy = the v02chat stack with cythonized sugar3 leaves;
  # same genimage layout as v02chat, own image name + output/sdimage-v02cy directory.
  # Own cfg (N6 lesson: genimage names the output from the CFG's image block, not from
  # IMG here -- reusing the v02chat cfg wrote beetx-v02chat-xo1.img and failed the
  # sha256sum step; first run 2026-12-16 caught exactly that).
  v02cy)   IMG=beetx-v02cy-xo1.img;   CFG=$EXT/board/common/genimage-v02cy.cfg ;;
  # WP-13/N25 (A-98, 2026-12-17): v02zy = the v02chat stack plus the D26-proven
  # activity zygote; same genimage layout as v02chat/v02cy, own image name +
  # output/sdimage-v02zy directory. This is K8's card image after O14.
  v02zy)   IMG=beetx-v02zy-xo1.img;   CFG=$EXT/board/common/genimage-v02zy.cfg ;;
  *) echo "mk-v02-sdimage: unknown flavour '$FL' (v02 | v02chat | v02cy | v02zy)" >&2; exit 1 ;;
esac
X=$O/images
[ -d "$O" ] || { echo "no output dir $O: run tools/build.sh $FL first" >&2; exit 1; }
[ -f "$X/bzImage" ] || { echo "no $X/bzImage: the kernel did not build" >&2; exit 1; }
[ -f "$X/rootfs.ext4" ] || { echo "no $X/rootfs.ext4: the rootfs did not build" >&2; exit 1; }
W=$BR/output/sdimage-$FL; rm -rf "$W"; mkdir -p "$W/input/boot" "$W/root/home" "$W/tmp"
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
"$GENIMAGE" --config "$CFG" --rootpath "$W/root" \
    --tmppath "$W/tmp" --inputpath "$W/input" --outputpath "$W"
( cd "$W" && sha256sum "$IMG" > SHA256SUMS )
SZ=$(du -h "$W/$IMG" | cut -f1)
echo "SD image ($FL): $W/$IMG ($SZ)"
echo "Checksums:     $W/SHA256SUMS"
echo "The image is self-contained: any card at least as large as the image takes it;"
echo "leftover capacity stays unallocated (no resize step needed)."