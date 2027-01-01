#!/bin/sh
# mk-v02-both-sdimage.sh BR_XO1 BR_XO4 COMMIT -- ONE SD card for BOTH XOs, v0.2
# (N87 / A-375, owner asked 2026-12-29). The parts exist; this is the script
# for the v0.2 flavours, after mk-v02-sdimage.sh (XO-1 side) and
# mk-xo4-sdimage.sh (XO-4 side):
#   XO-1 half: BR_XO1/output/xo1-v02next -- the v02next build with ALL its
#              kernels (6.18 LTS as bzimage.xo1/k618.xo1, the 7.x first-class
#              alt kernel as bzalt.xo1 + its tagged copy, its module tree
#              injected into the rootfs copy -- A-191/A-176 checks included).
#   XO-4 half: BR_XO4/output/xo4-v02 -- the N86 image's build (zImage with the
#              appended DTB, rootfs).
# Layout: board/common/genimage-sd.cfg, unchanged (the architect's layout):
#   MBR disk signature 0x4f4c5043 ("OLPC"): 1 boot FAT32 "XOBOOT" (olpc.fth
#   + both kernel sets), 2 xo1-root (PARTUUID 4f4c5043-02, what olpc.fth
#   boots on the XO-1), 3 xo4-root (PARTUUID 4f4c5043-03, what the XO-4's
#   appended DTB boots), 4 home ext4 "xo-home" (found by LABEL in fstab).
#   olpc.fth picks the machine (om-xo4?) and the kernel set, so ONE image
#   file starts on both machines. The cfg also emits the small boot-stick
#   image (olpc-modern-bootstick.img, "OLSB") -- boot files only, as in
#   mk-sdimage.sh; both outputs land in our own folder.
# The build folders can be overridden (N101, 2027-01-01: its images live in
#   the -n112 folders, not the N88 defaults): set XO1_BUILD_DIR / XO4_BUILD_DIR
#   to the full output/<folder> paths. Unset, the defaults below stay -- the
#   N87/N88 behaviour is unchanged.
# Output: BR_XO1/output/sdimage-v02both-<COMMIT>/ with SHA256SUMS (both
#   images) and BOOTFILES.sha256 (every boot file, for --expect).
#   N87 rule: NEVER a rm -rf of an existing folder -- if the folder exists
#   the script exits; pick a new COMMIT (the folder name carries it).
# The two buildroot trees are different (the XO-1 v02next build lives in
# BR_XO1, the XO-4 v02 build in BR_XO4); host tools (genimage, debugfs,
# e2fsck) come from BR_XO1's tree, as mk-sdimage.sh does.
# Writing the card is the owner's (raw dd) -- RULES THAT BITE.
set -eu
BR1=${1:?usage: mk-v02-both-sdimage.sh BR_XO1 BR_XO4 COMMIT}
BR4=${2:?usage: mk-v02-both-sdimage.sh BR_XO1 BR_XO4 COMMIT}
COMMIT=${3:?usage: mk-v02-both-sdimage.sh BR_XO1 BR_XO4 COMMIT}
EXT=$(cd "$(dirname "$0")/.." && pwd)
die() { echo "mk-v02-both-sdimage: $*" >&2; exit 1; }

X1=${XO1_BUILD_DIR:-$BR1/output/xo1-v02next}
X4=${XO4_BUILD_DIR:-$BR4/output/xo4-v02}
[ -d "$X1" ] || die "no $X1: run tools/build.sh v02next in that buildroot first"
[ -f "$X1/images/bzImage" ] || die "no $X1/images/bzImage: the XO-1 kernel did not build"
[ -f "$X1/images/rootfs.ext4" ] || die "no $X1/images/rootfs.ext4: the XO-1 rootfs did not build"
[ -d "$X4" ] || die "no $X4: run tools/build-xo4.sh v02 in that buildroot first"
[ -f "$X4/images/rootfs.ext4" ] || die "no $X4/images/rootfs.ext4: the XO-4 rootfs did not build"
z=$(ls "$X4"/images/zImage.* 2>/dev/null | head -1); [ -n "$z" ] || z=$X4/images/zImage
{ [ -n "$z" ] && [ -f "$z" ]; } || die "no zImage in $X4/images"

W=$BR1/output/sdimage-v02both-$COMMIT
# N87: never a rm -rf of an existing folder -- refuse instead.
[ -e "$W" ] && die "$W exists -- refusing to remove it (N87); use a new COMMIT"
mkdir -p "$W/input/boot" "$W/root/home" "$W/tmp"

# ---- boot partition: both kernel sets + olpc.fth -------------------------
# The release kernel three times each (xo-kernel tooling expects active,
# alternate and the k618 tag; mk-v02-sdimage.sh / mk-xo4-sdimage.sh pattern).
for f in bzimage.xo1 bzalt.xo1 k618.xo1; do cp "$X1/images/bzImage" "$W/input/boot/$f"; done
# The firmware only loads what the zImage header declares: make it cover the
# appended device tree (idempotent; the xo4-v02 build already ran it).
python3 -I "$EXT/scripts/zimage-dtb-fix.py" "$z" >/dev/null
for f in zimage.xo4 zalt.xo4 k618.xo4; do cp "$z" "$W/input/boot/$f"; done
cp "$EXT/boot/olpc.fth" "$W/input/boot/olpc.fth"
# A-205: LICENSES.txt rides the boot partition when the build produced it;
# warn-not-fail, exactly as mk-v02-sdimage.sh does (the v02next image shipped
# without it -- its build dir has no LICENSES.txt).
if [ -f "$X1/LICENSES.txt" ]; then
    cp "$X1/LICENSES.txt" "$W/input/boot/LICENSES.txt"
else
    echo "mk-v02-both-sdimage: WARNING: $X1/LICENSES.txt not found -- boot partition ships WITHOUT it (A-205; v02next precedent)" >&2
fi

# ---- rootfs copies --------------------------------------------------------
cp "$X1/images/rootfs.ext4" "$W/input/xo1-rootfs.ext4"
cp "$X4/images/rootfs.ext4" "$W/input/xo4-rootfs.ext4"

# ---- the XO-1 alt kernel (A-191: EVERY flavour ships two kernels) ---------
# Same staging block as mk-v02-sdimage.sh: tag validated against FIRST_CLASS
# before any work, checksum verified, module tree injected into the rootfs
# COPY with debugfs (no mount, no sudo), landed slot re-checked after.
AKWANT=$(sh "$EXT/scripts/alt-kernel-slot-check.sh" want) || exit 1
AKT=${ALT_KERNEL_TAR:-$BR1/output/alt-kernels/kernel-xo1-$AKWANT.tar}
[ -f "$AKT" ] || die "no alt-kernel tarball $AKT
  (N31: build it with scripts/build-alt-kernel.sh xo1 <7.x-src> $AKWANT $BR1)"
[ -f "$AKT.sha256" ] || die "missing $AKT.sha256"
( cd "$(dirname "$AKT")" && sha256sum -c "$(basename "$AKT").sha256" ) \
    || die "alt-kernel tarball FAILED its checksum"
AKX=$W/work/altkernel; mkdir -p "$W/work" "$AKX"
tar -xf "$AKT" -C "$AKX"
AKK=$(find "$AKX/boot/boot" -name 'k*.xo1' | head -n1)
[ -n "$AKK" ] || die "$AKT has no boot/boot/k*.xo1"
AKTAG=${AKK##*/}; AKTAG=${AKTAG#k}; AKTAG=${AKTAG%.xo1}
cp "$AKK" "$W/input/boot/k$AKTAG.xo1"
cp "$AKK" "$W/input/boot/bzalt.xo1"   # the O-key slot holds 7.x while 6.18 is active (A-127)
REL=$(find "$AKX/lib/modules" -mindepth 1 -maxdepth 1 -type d | head -n1)
[ -n "$REL" ] || die "$AKT has no lib/modules/<release>"
REL=${REL##*/}
# A-176 image postcheck: what landed must BE the tagged, first-class kernel.
sh "$EXT/scripts/alt-kernel-slot-check.sh" landed "$AKWANT" "$AKTAG" "$REL" || exit 1
RF=$W/input/xo1-rootfs.ext4
DBG=$X1/host/sbin/debugfs; [ -x "$DBG" ] || DBG=$(command -v debugfs || true)
[ -n "$DBG" ] || die "no debugfs (host-e2fsprogs needed)"
CMDS=$W/work/inject.cmds
# Two passes: every directory first (sorted, so parents precede children),
# then every file (mk-v02-sdimage.sh: write preserves mode, mkdir makes 0755).
{ echo "mkdir /lib/modules/$REL"
  ( cd "$AKX/lib/modules/$REL" && find . -mindepth 1 -type d | sort ) | while IFS= read -r p; do
    echo "mkdir /lib/modules/$REL/${p#./}"
  done
  ( cd "$AKX/lib/modules/$REL" && find . -mindepth 1 -type f | sort ) | while IFS= read -r p; do
    echo "write $AKX/lib/modules/$REL/${p#./} /lib/modules/$REL/${p#./}"
  done
} > "$CMDS"
"$DBG" -w -f "$CMDS" "$RF"
# Verify what landed: every entry present, every regular file readable, every
# directory 0755 (stat per entry; ls -l is not recursive).
STCMDS=$W/work/stat.cmds
( cd "$AKX/lib/modules/$REL" && find . -mindepth 1 | sort ) | while IFS= read -r p; do
  echo "stat /lib/modules/$REL/${p#./}"
done > "$STCMDS"
STOUT=$("$DBG" -f "$STCMDS" "$RF" 2>/dev/null || true)
NF_FILE=$(find "$AKX/lib/modules/$REL" -type f | wc -l)
NF_DIR=$(find "$AKX/lib/modules/$REL" -mindepth 1 -type d | wc -l)
NF_ENTRY=$(wc -l < "$STCMDS")
NF_INODE=$(printf '%s\n' "$STOUT" | grep -c '^Inode:')
NF_READ=$(printf '%s\n' "$STOUT" | grep 'Type: regular' | grep -cE 'Mode: *0[0-7]*[4567]')
NF_DIR755=$(printf '%s\n' "$STOUT" | grep 'Type: directory' | grep -cE 'Mode: *0755')
{ [ "$NF_INODE" = "$NF_ENTRY" ] && [ "$NF_READ" = "$NF_FILE" ] && [ "$NF_DIR755" = "$NF_DIR" ]; } \
    || die "injection mismatch: $NF_INODE/$NF_ENTRY entries present, $NF_READ/$NF_FILE files readable, $NF_DIR755/$NF_DIR dirs at 755"
E2F=$X1/host/sbin/e2fsck; [ -x "$E2F" ] || E2F=$(command -v e2fsck || true)
if [ -n "$E2F" ]; then "$E2F" -fy "$RF" >/dev/null || die "e2fsck FAILED on the injected rootfs"
else echo "mk-v02-both-sdimage: warning: e2fsck unavailable, skipped post-injection check" >&2; fi
( cd "$(dirname "$AKT")" && sha256sum "$(basename "$AKT")" ) > "$W/alt-kernel.sha256"
echo "N87: k$AKTAG (7.x) -> bzalt.xo1 + k$AKTAG.xo1; /lib/modules/$REL ($NF_FILE files) injected into the XO-1 rootfs copy"

# ---- genimage (host tools from the XO-1 tree, mk-sdimage.sh pattern) ------
GENIMAGE=$X1/host/bin/genimage
[ -x "$GENIMAGE" ] || die "no genimage at $GENIMAGE (BR2_PACKAGE_HOST_GENIMAGE=y needed)"
export PATH="$X1/host/bin:$X1/host/sbin:$PATH"
# N10/A-70: no SSH key material may ship in the image inputs
"$EXT/tools/check-no-keys.sh" "$W"
"$GENIMAGE" --config "$EXT/board/common/genimage-sd.cfg" --rootpath "$W/root" \
    --tmppath "$W/tmp" --inputpath "$W/input" --outputpath "$W"

# ---- checksums ------------------------------------------------------------
( cd "$W" && sha256sum olpc-modern-sd.img olpc-modern-bootstick.img > SHA256SUMS )
( cd "$W/input/boot" && sha256sum olpc.fth bzimage.xo1 bzalt.xo1 k618.xo1 "k$AKTAG.xo1" \
    zimage.xo4 zalt.xo4 k618.xo4 > "$W/BOOTFILES.sha256" )
SZ=$(du -h "$W/olpc-modern-sd.img" | cut -f1)
echo "N87 card image:  $W/olpc-modern-sd.img ($SZ)"
echo "Boot stick:      $W/olpc-modern-bootstick.img"
echo "Checksums:       $W/SHA256SUMS, boot files: $W/BOOTFILES.sha256"
echo "The image is self-contained: any card at least as large as the image takes it."
echo "On an XO-1 first boot S01growhome (rootfs overlay) grows partition 4 to fill"
echo "the card when >=512 MiB is free beyond it (once per card, A-152); a 4 GB card"
echo "leaves ~355 MiB free, below that threshold, so nothing changes there. On the"
echo "XO-4 S01growhome never runs (uname gate, board/common/rootfs-overlay)."