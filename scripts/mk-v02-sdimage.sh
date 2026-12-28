#!/bin/sh
# mk-v02-sdimage.sh BUILDROOT_DIR [OUTPUT_DIR] [FLAVOUR] -- the v0.2-pre SD card image
# (A-29 / Instruction 43 B1), and since A-41/B6b (2026-12-14) the v02chat card image.
# FLAVOUR is v02 (default), v02chat, v02cy (A-49/N6, 2026-12-16: the v02chat
# stack with cythonized sugar3 leaves), v02zy (WP-13/N25, A-98, 2026-12-17:
# the v02chat stack with the D26-proven activity zygote -- K8's card image
# after O14), or v02share (N58/A-246, redirected by A-250, 2026-12-24: the
# v02chat stack with AbiWord's collab plugin, Sugar/OLPC backend -- Write's
# text sharing); or v02next (N60/A-251, 2026-12-28: the v0.2 TEST image -- the
# v02share stack plus patches/v0.2 and the zygote with N65's start); each writes
# its own directory with its own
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
  # N58 (A-246; A-250, 2026-12-24): v02share = the v02chat stack plus AbiWord's collab
  # plugin (Sugar/OLPC backend); same genimage layout as v02chat, own image name +
  # output/sdimage-v02share directory (N6 lesson: genimage names the output from the
  # CFG's image block, so v02share gets its own cfg).
  v02share) IMG=beetx-v02share-xo1.img; CFG=$EXT/board/common/genimage-v02share.cfg ;;
  # N60 (A-251, 2026-12-28): v02next = the v0.2 TEST image: the v02share stack plus
  # patches/v0.2 (the low-battery warning, the TurtleBlocks startup fix, the Calculate
  # digit tables; D96's udev rule is installed by post-build.sh) and the zygote with
  # N65's start; own image name + output/sdimage-v02next directory (N6 lesson:
  # genimage names the output from the CFG's image block, so v02next gets its own cfg).
  v02next) IMG=beetx-v02next-xo1.img;   CFG=$EXT/board/common/genimage-v02next.cfg ;;
  *) echo "mk-v02-sdimage: unknown flavour '$FL' (v02 | v02chat | v02cy | v02zy | v02share | v02next)" >&2; exit 1 ;;
esac
X=$O/images
[ -d "$O" ] || { echo "no output dir $O: run tools/build.sh $FL first" >&2; exit 1; }
[ -f "$X/bzImage" ] || { echo "no $X/bzImage: the kernel did not build" >&2; exit 1; }
[ -f "$X/rootfs.ext4" ] || { echo "no $X/rootfs.ext4: the rootfs did not build" >&2; exit 1; }
W=$BR/output/sdimage-$FL; rm -rf "$W"; mkdir -p "$W/input/boot" "$W/root/home" "$W/tmp"
# The xo-kernel tooling (kept in v0.1) expects the release kernel three times: active,
# alternate slot, and the k618 tag. Below those three copies (the 6.18 LTS build), v02chat
# -- the v0.1 candidate -- adds the 7.x stable kernel as a second first-class citizen (N31,
# A-127/A-128/A-129); every other flavour stays one-kernel.
for f in bzimage.xo1 bzalt.xo1 k618.xo1; do cp "$X/bzImage" "$W/input/boot/$f"; done
cp "$EXT/boot/olpc.fth" "$W/input/boot/olpc.fth"
# A-205: LICENSES.txt rides the boot partition. The launcher generates it at
# $O/LICENSES.txt (scripts/mk-licenses-txt.sh from the build's legal-info
# output) BEFORE the image step; genimage's files={"boot"} copies the whole
# directory. Warning-not-fail so other flavours' rebuilds are not blocked;
# the N37 launcher enforces its presence as a postcheck.
if [ -f "$O/LICENSES.txt" ]; then
    cp "$O/LICENSES.txt" "$W/input/boot/LICENSES.txt"
else
    echo "mk-v02-sdimage: WARNING: $O/LICENSES.txt not found -- boot partition ships WITHOUT it (A-205)" >&2
fi
cp "$X/rootfs.ext4" "$W/input/xo1-rootfs.ext4"
# N31 (A-127, 2026-12-19): the v0.1 image is TWO-kernel. The release kernel (6.18 LTS,
# $X/bzImage) stays active/default; the current 7.x stable arrives as scripts/build-alt-kernel.sh's
# tarball and ships twice: as its tagged copy (for `xo-kernel use`/`try`) AND the alternate slot,
# so holding the O game key at power-on boots 7.x while 6.18 is active. Its module tree is injected
# into the rootfs copy below (debugfs writes -- no mount, no sudo) so the 7.x kernel finds its
# modules at boot. ALT_KERNEL_TAR overrides the tarball location; the checksum is verified first.
# A-176 (2026-12-21): the O-key slot's kernel has ONE source of truth,
# board/xo1/alt-kernel.tag. N38's build #2 caught the trap this replaces: the old
# hardcoded default (kernel-xo1-73d61.tar) is the never-ship display-bug kernel
# (A-173 §2), and a respin that forgets ALT_KERNEL_TAR would ship it in bzalt
# while FIRST_CLASS="618 74" makes the trial guard reboot an O-key 7.x boot after
# 15 minutes. The tag is validated against FIRST_CLASS before any work, and the
# LANDED slot is re-checked after extraction (postcheck below), so even an explicit
# ALT_KERNEL_TAR cannot silently ship the wrong kernel.
# A-191 (2026-12-22): EVERY FLAVOUR SHIPS TWO KERNELS (SPEC 6; K8/K12 must measure
# what v0.1 ships). This staging block was gated `FL = v02chat` since N31/de3a3fd,
# so v02cy/v02zy images silently skipped it and exited 0 -- N44's single-kernel
# image, caught by postcheck 2. The gate is REMOVED (A-191 §1): all flavours stage
# the alt kernel, run the tag/FIRST_CLASS check and the landed postcheck. The
# fail-closed shape stays: a missing or untagged tarball still exits 1.
  AKWANT=$(sh "$EXT/scripts/alt-kernel-slot-check.sh" want) || exit 1
  AKT=${ALT_KERNEL_TAR:-$BR/output/alt-kernels/kernel-xo1-$AKWANT.tar}
  [ -f "$AKT" ] || { echo "mk-v02-sdimage: no alt-kernel tarball $AKT" >&2
                     echo "  (N31: build it with scripts/build-alt-kernel.sh xo1 <7.x-src> $AKWANT <BUILDROOT_DIR>)" >&2; exit 1; }
  [ -f "$AKT.sha256" ] || { echo "mk-v02-sdimage: missing $AKT.sha256" >&2; exit 1; }
  ( cd "$(dirname "$AKT")" && sha256sum -c "$(basename "$AKT").sha256" ) \
      || { echo "mk-v02-sdimage: alt-kernel tarball FAILED its checksum" >&2; exit 1; }
  AKX=$W/work/altkernel; mkdir -p "$W/work" "$AKX"
  tar -xf "$AKT" -C "$AKX"
  AKK=$(find "$AKX/boot/boot" -name 'k*.xo1' | head -n1)
  [ -n "$AKK" ] || { echo "mk-v02-sdimage: $AKT has no boot/boot/k*.xo1" >&2; exit 1; }
  AKTAG=${AKK##*/}; AKTAG=${AKTAG#k}; AKTAG=${AKTAG%.xo1}
  cp "$AKK" "$W/input/boot/k$AKTAG.xo1"
  cp "$AKK" "$W/input/boot/bzalt.xo1"   # the O-key slot holds 7.x while 6.18 is active (A-127)
  REL=$(find "$AKX/lib/modules" -mindepth 1 -maxdepth 1 -type d | head -n1)
  [ -n "$REL" ] || { echo "mk-v02-sdimage: $AKT has no lib/modules/<release>" >&2; exit 1; }
  REL=${REL##*/}
  # A-176 image postcheck: what landed must BE the tagged, first-class kernel.
  # bzalt.xo1's uname -r is carried by the injected module dir's -k<TAG> suffix;
  # it, the tarball's tagged copy and the tree's tag must all agree, and the tag
  # must be first-class -- or the build fails here, before injection and genimage.
  sh "$EXT/scripts/alt-kernel-slot-check.sh" landed "$AKWANT" "$AKTAG" "$REL" || exit 1
  RF=$W/input/xo1-rootfs.ext4
  DBG=$O/host/sbin/debugfs; [ -x "$DBG" ] || DBG=$(command -v debugfs || true)
  [ -n "$DBG" ] || { echo "mk-v02-sdimage: no debugfs (host-e2fsprogs needed)" >&2; exit 1; }
  CMDS=$W/work/inject.cmds
  # Two passes: every directory first (sorted, so parents precede children), then every file.
  # debugfs write preserves the source file's mode and mkdir makes 0755 (both tested
  # 2026-12-19); relying on write-with-a-directory-source recursing is not.
  { echo "mkdir /lib/modules/$REL"
    ( cd "$AKX/lib/modules/$REL" && find . -mindepth 1 -type d | sort ) | while IFS= read -r p; do
      echo "mkdir /lib/modules/$REL/${p#./}"
    done
    ( cd "$AKX/lib/modules/$REL" && find . -mindepth 1 -type f | sort ) | while IFS= read -r p; do
      echo "write $AKX/lib/modules/$REL/${p#./} /lib/modules/$REL/${p#./}"
    done
  } > "$CMDS"
  "$DBG" -w -f "$CMDS" "$RF"
  # Verify what landed: every entry present, every regular file readable (the D61 tarball's
  # .ko files came out 0664 under the builder's umask -- what matters is readable-at-boot,
  # and build-alt-kernel.sh normalises to 0644 from N31 on), every directory at 0755.
  # (ls -l is not recursive, so verify by stat per entry.)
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
      || { echo "mk-v02-sdimage: injection mismatch: $NF_INODE/$NF_ENTRY entries present, $NF_READ/$NF_FILE files readable, $NF_DIR755/$NF_DIR dirs at 755" >&2; exit 1; }
  E2F=$O/host/sbin/e2fsck; [ -x "$E2F" ] || E2F=$(command -v e2fsck || true)
  if [ -n "$E2F" ]; then "$E2F" -fy "$RF" >/dev/null || { echo "mk-v02-sdimage: e2fsck FAILED on the injected rootfs" >&2; exit 1; }
  else echo "mk-v02-sdimage: warning: e2fsck unavailable, skipped post-injection check" >&2; fi
  ( cd "$(dirname "$AKT")" && sha256sum "$(basename "$AKT")" ) > "$W/alt-kernel.sha256"
  echo "N31: k$AKTAG (7.x) -> bzalt.xo1 + k$AKTAG.xo1; /lib/modules/$REL ($NF_FILE files) injected into the rootfs"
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