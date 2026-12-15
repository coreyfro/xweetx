#!/bin/sh
# mk-xo4-sdimage.sh BUILDROOT_DIR [FLAVOUR] -- the XO-4 SD card image (A-50 B12a; A-54 item 1).
# FLAVOUR xo4 (default, B12a): writes output/sdimage-xo4/beetx-v01-xo4.img with its own
# SHA256SUMS (+ BOOTFILES.sha256 for the boot files); inputs from output/xo4
# (make O=output/xo4 xo4_defconfig all). This stays the first-boot XO-4 image.
# FLAVOUR xo4v02 (A-54 item 1, B12b stack): inputs from output/xo4-v02 (the xo4 base +
# sugar-v02chat.fragment verbatim: sqlite3, gabble, espeak-ng, autoaudiosink), writes
# output/sdimage-xo4v02/beetx-v02-xo4.img with its own SHA256SUMS + BOOTFILES.sha256.
# output/sdimage-v02/, output/sdimage-v02chat/ and the combined output/sdimage/ are never
# touched by either flavour (A-33 pattern), and xo4v02 never touches sdimage-xo4/.
# Layout rationale: board/common/genimage-xo4.cfg -- the appended
# DTB's bootargs say root=PARTUUID=4f4c5043-03, so the XO-4 rootfs goes on MBR slot 3;
# /home (LABEL=xo-home) takes slot 2.
# The kernel set follows olpc.fth's convention: active zimage.xo4, alternate zalt.xo4,
# and the k618 tag -- all three the same file (v0.1 has ONE XO-4 kernel; the xo-kernel
# tooling expects all three copies, as in mk-v02-sdimage.sh for the XO-1).
# The DTB is appended by the build and the zImage header fixed by the post-image hook
# (scripts/zimage-dtb-fix.py); re-run here for safety -- it is idempotent.
# The SD8787 Wi-Fi firmware needs no boot-media copy: it ships in the rootfs at
# /lib/firmware/mrvl/sd8787_uapsta.bin (BR2_PACKAGE_LINUX_FIRMWARE_MWIFIEX_SD8787=y).
# Writing the card is the owner's (raw dd) -- RULES THAT BITE.
set -eu
BR=$1
FL=${2:-xo4}
EXT=$(cd "$(dirname "$0")/.." && pwd)
case "$FL" in
  xo4)    IN=xo4;     SD=sdimage-xo4;     IMG=beetx-v01-xo4.img; CFG=genimage-xo4.cfg ;;
  xo4v02) IN=xo4-v02; SD=sdimage-xo4v02; IMG=beetx-v02-xo4.img; CFG=genimage-xo4v02.cfg ;;
  *) echo "unknown flavour '$FL' (known: xo4, xo4v02)" >&2; exit 2 ;;
esac
O=$BR/output/$IN
X=$O/images
[ -d "$O" ] || { echo "no output dir $O: run make O=output/xo4 xo4_defconfig all first" >&2; exit 1; }
[ -f "$X/rootfs.ext4" ] || { echo "no $X/rootfs.ext4: the rootfs did not build" >&2; exit 1; }
z=$(ls "$X"/zImage.* 2>/dev/null | head -1); [ -n "$z" ] || z=$X/zImage
{ [ -n "$z" ] && [ -f "$z" ]; } || { echo "no zImage in $X" >&2; exit 1; }
W=$BR/output/$SD; rm -rf "$W"; mkdir -p "$W/input/boot" "$W/root/home" "$W/tmp"
# The zImage header must declare the appended DTB or OFW's loader drops it (post-image.sh
# does this at build time; the fix is idempotent, so re-running it here is harmless).
python3 -I "$EXT/scripts/zimage-dtb-fix.py" "$z" >/dev/null
for f in zimage.xo4 zalt.xo4 k618.xo4; do cp "$z" "$W/input/boot/$f"; done
cp "$EXT/boot/olpc.fth" "$W/input/boot/olpc.fth"
cp "$X/rootfs.ext4" "$W/input/xo4-rootfs.ext4"
# genimage calls mkdosfs, mcopy, mke2fs: use the host tools Buildroot built (mk-sdimage.sh pattern)
GENIMAGE=$O/host/bin/genimage
GH=$O/host/bin; GS=$O/host/sbin
if [ ! -x "$GENIMAGE" ]; then
  # the xo4 flavour may not carry host-genimage; fall back to the xo1 build's (as mk-sdimage.sh does)
  GENIMAGE=$BR/output/xo1/host/bin/genimage; GH=$BR/output/xo1/host/bin; GS=$BR/output/xo1/host/sbin
fi
[ -x "$GENIMAGE" ] || { echo "no genimage (checked $O/host/bin and the xo1 fallback)" >&2; exit 1; }
export PATH="$GH:$GS:$PATH"
# N10/A-70: no SSH key material may ship in the image inputs (boot tree, rootfs, root skeleton)
"$EXT/tools/check-no-keys.sh" "$W"
"$GENIMAGE" --config "$EXT/board/common/$CFG" --rootpath "$W/root" \
    --tmppath "$W/tmp" --inputpath "$W/input" --outputpath "$W"
( cd "$W" && sha256sum "$IMG" > SHA256SUMS )
( cd "$W/input/boot" && sha256sum olpc.fth zimage.xo4 zalt.xo4 k618.xo4 > "$W/BOOTFILES.sha256" )
SZ=$(du -h "$W/$IMG" | cut -f1)
echo "SD image ($FL): $W/$IMG ($SZ)"
echo "Checksums:     $W/SHA256SUMS, boot files: $W/BOOTFILES.sha256"
echo "The image is self-contained: any card at least as large as the image takes it;"
echo "leftover capacity stays unallocated (no resize step needed)."