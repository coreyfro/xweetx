#!/bin/bash
# n95-prepare.sh -- build the two N95 test images from the N88 both-image.
#   n95-prepare.sh base   -> n95-base.img  (N88 kernel, checks injected)
#   n95-prepare.sh test   -> n95-test.img  (N95 kernel in ZIMAGE.XO4)
# Source and injection follow the N88 VM round exactly (workshop/reports/
# n88-vm-round-2026-12-29.md): rootfs = MBR part 3 (sector 3416064, 1536 MiB),
# /root/n95checks.sh + one inittab ::once line via /sbin/debugfs. The boot
# partition (part 1, sector 8192, 128 MiB, FAT32) gets the new kernel with
# n95-fatreplace.py -- test image only. Everything lands in ~/scratch/n95/run;
# the source image is never written.
set -eu
TAG=${1:?usage: n95-prepare.sh base|test [new-kernel-file]}
NEW=${2:-}
RUN=$HOME/scratch/n95/run
SRC=$HOME/Build/Personal/buildroot/output/sdimage-v02both-dd20290/olpc-modern-sd.img
IMG=$RUN/n95-$TAG.img

[ -f "$SRC" ] || { echo "missing $SRC"; exit 1; }
echo "source sha256: $(sha256sum "$SRC" | cut -d' ' -f1)"
echo "expect:        a4bf4b5feb443791ca091d5a484685db613e4ef8a987196ae186f13ea0685804"
sha256sum "$SRC" | grep -q a4bf4b5feb443791ca091d5a484685db613e4ef8a987196ae186f13ea0685804 \
  || { echo "SOURCE HASH MISMATCH -- stop"; exit 1; }

cp "$SRC" "$IMG"
echo "copy done: $(stat -c %s "$IMG") bytes"

# --- rootfs injection (part 3) ---
RFS=$RUN/rfs-$TAG.img
dd if="$IMG" of="$RFS" bs=1M skip=1668 count=1536 conv=sparse status=none
# sanity: the source must NOT already carry an injection
if /sbin/debugfs -R "cat /etc/inittab" "$RFS" 2>/dev/null | grep -q "n88checks\|n95checks"; then
  echo "source inittab already injected -- wrong source image"; exit 1
fi
/sbin/debugfs -w -R "write $HOME/scratch/n95/n95checks.sh /root/n95checks.sh" "$RFS" 2>/dev/null
/sbin/debugfs -R "cat /etc/inittab" "$RFS" > "$RUN/inittab-$TAG.orig" 2>/dev/null
cp "$RUN/inittab-$TAG.orig" "$RUN/inittab-$TAG.new"
echo "::once:/bin/sh /root/n95checks.sh" >> "$RUN/inittab-$TAG.new"
/sbin/debugfs -w -R "rm /etc/inittab" "$RFS" 2>/dev/null
/sbin/debugfs -w -R "write $RUN/inittab-$TAG.new /etc/inittab" "$RFS" 2>/dev/null
# verify injection inside the partition image before writing it back
/sbin/debugfs -R "cat /etc/inittab" "$RFS" 2>/dev/null | tail -1 | grep -q "n95checks" \
  || { echo "inittab injection failed"; exit 1; }
/sbin/debugfs -R "ls /root" "$RFS" 2>/dev/null | grep -q "n95checks.sh" \
  || { echo "checks script injection failed"; exit 1; }
dd if="$RFS" of="$IMG" bs=1M seek=1668 conv=notrunc status=none
rm -f "$RFS"
echo "rootfs injected"

# --- boot partition kernel swap (test only) ---
if [ "$TAG" = "test" ]; then
  [ -n "$NEW" ] || { echo "test image needs the new kernel file"; exit 1; }
  BOOT=$RUN/boot-$TAG.img
  dd if="$IMG" of="$BOOT" bs=512 skip=8192 count=262144 conv=sparse status=none
  python3 "$HOME/scratch/n95/n95-fatreplace.py" "$BOOT" ZIMAGE.XO4 "$NEW"
  dd if="$BOOT" of="$IMG" bs=512 seek=8192 conv=notrunc status=none
  rm -f "$BOOT"
  echo "boot partition: ZIMAGE.XO4 replaced with $(basename "$NEW")"
fi

echo "final: $IMG"
sha256sum "$IMG"