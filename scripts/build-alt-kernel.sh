#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# build-alt-kernel.sh BOARD KSRC TAG [BUILDROOT_DIR]
#
# Build a test kernel for one XO from any kernel source tree, for side-by-side (A/B) testing
# against the release kernel (WP-11).  Uses the same config recipe as the release kernel
# (XO-1: allnoconfig + base/common/xo1 fragments; XO-4: mmp2_defconfig + common/xo4 fragments
# and our device tree appended), the board's Buildroot toolchain (output/BOARD/host, so the
# result matches the rootfs), and builds our out-of-tree olpc_dcon module too.
#
#   BOARD  xo1 | xo4
#   KSRC   unpacked kernel source, e.g. ~/Build/Personal/linux-7.3.4
#   TAG    1-7 letters/digits, e.g. 73 -> \boot\k73.xo1 and kernel release <ver>-olpcmodern-k73
#
# Output: BUILDROOT_DIR/output/alt-kernels/kernel-BOARD-TAG.tar (+ .sha256), unpacking at / on
# the XO to boot/boot/kTAG.<board> and lib/modules/<release>/ (with .xo-tag = TAG).
# Deploy with tools/xo-kernel-deploy.sh, switch with `xo-kernel use TAG` on the XO.
#
# ALT_KERNEL_HOST_DIR overrides the toolchain location (N31: point it at a flavour's output
# dir, e.g. .../output/xo1-v02chat/host, so modules match the rootfs that shipped); the
# default is $BUILDROOT_DIR/output/$BOARD/host.
#
# ALT_KERNEL_EXTRA_FRAGS: more config fragments (absolute paths, with spaces between), for a kernel
# that differs in an option or two.
set -eu
. "$(dirname "$0")/../tools/sanitize-ldpath.sh"   # A-189
BOARD=${1:?usage: build-alt-kernel.sh xo1|xo4 KSRC TAG [BUILDROOT_DIR]}
KSRC=$(cd "${2:?KSRC}" && pwd)
TAG=${3:?TAG}
EXT=$(cd "$(dirname "$0")/.." && pwd)
BR=$(cd "${4:-$(dirname "$EXT")/buildroot}" && pwd)
case "$TAG" in *[!A-Za-z0-9]*|"") echo "TAG: letters and digits only" >&2; exit 2 ;; esac
[ ${#TAG} -le 7 ] || { echo "TAG: 7 characters or fewer (8.3 file name k<TAG>.<board>)" >&2; exit 2; }

# W2 rehearsal finding (2026-12-24): a RELATIVE ALT_KERNEL_HOST_DIR broke the kernel's
# configure ("C compiler ... not found") because make runs the check from the build dir;
# normalise to absolute like KSRC/BR above. The documented relative-path invocation stays valid.
H=$(cd "${ALT_KERNEL_HOST_DIR:-$BR/output/$BOARD/host}" && pwd)
case $BOARD in
  xo1) ARCH=x86; CROSS=$H/bin/i586-buildroot-linux-musl-;  BASE=allnoconfig
       FRAGS="$EXT/board/xo1/linux-base.fragment $EXT/board/common/linux-common.fragment $EXT/board/xo1/linux.fragment"
       IMAGE=bzImage ;;
  xo4) ARCH=arm; CROSS=$H/bin/arm-buildroot-linux-musleabihf-; BASE=mmp2_defconfig
       FRAGS="$EXT/board/common/linux-common.fragment $EXT/board/xo4/linux.fragment"
       IMAGE=zImage ;;
  *) echo "BOARD: xo1 or xo4" >&2; exit 2 ;;
esac
FRAGS="$FRAGS ${ALT_KERNEL_EXTRA_FRAGS:-}"
[ -x "${CROSS}gcc" ] || { echo "no toolchain at ${CROSS}gcc: build output/$BOARD first" >&2; exit 1; }
DEPMOD=$H/sbin/depmod

W=$BR/output/alt-kernels
O=$W/build-$BOARD-$TAG
S=$W/stage-$BOARD-$TAG
mkdir -p "$O"
rm -rf "${S:?}"; mkdir -p "$S/boot/boot"
K() { make -s -C "$KSRC" O="$O" ARCH=$ARCH CROSS_COMPILE="$CROSS" "$@"; }

KVER=$(make -s -C "$KSRC" kernelversion)
echo "== $BOARD: $KVER from $KSRC, tag $TAG"
# Our kernel patches: patches/linux-BOARD (every kernel, also used by the release build) and
# patches/linux-BOARD-MAJOR (carried only on that major, e.g. linux-xo1-7: the HGPK touchpad).
# Applied to KSRC in place, and noted there in .xweetx-patches: a tree that already has exactly this series is left alone.
# (Asking each patch "are you in?" by reversing it alone fails when a later patch changed the same lines: N60.)
# A-130 (2026-12-19): check AND apply with Buildroot's exact flags (-F0 -g0 -p1, no fuzz), so a
# patch that only fits with fuzz stops us here instead of shipping a fuzzy kernel.
set --
for p in "$EXT/patches/linux-$BOARD"/*.patch "$EXT/patches/linux-$BOARD-${KVER%%.*}"/*.patch; do [ -f "$p" ] && set -- "$@" "$p"; done
NOTE=$KSRC/.xweetx-patches
SERIES=$(for p in "$@"; do sha256sum < "$p" | cut -c1-64; done)
if [ -f "$NOTE" ]; then
  [ "$(cat "$NOTE")" = "$SERIES" ] || { echo "$KSRC has other patches than ours of today: unpack a fresh $KVER there (or remove a half-patched tree)" >&2; exit 1; }
  echo "   our $# patches: already in the tree"
elif [ $# -gt 0 ]; then
  echo "unfinished" > "$NOTE"
  for p in "$@"; do
    if patch -d "$KSRC" -F0 -g0 -p1 -s -f --dry-run < "$p" >/dev/null 2>&1; then
      patch -d "$KSRC" -F0 -g0 -p1 -s -f < "$p"; echo "   patch ${p#"$EXT"/}: applied"
    else
      echo "patch ${p#"$EXT"/} does not apply to $KVER." >&2
      echo "Was this tree patched before? Then unpack a fresh one. If it is fresh: refresh the patch (rule 7: don't force it)." >&2; exit 1
    fi
  done
  printf '%s\n' "$SERIES" > "$NOTE"
fi
K $BASE >/dev/null
"$KSRC/scripts/kconfig/merge_config.sh" -m -O "$O" "$O/.config" $FRAGS >/dev/null
# A distinct release string per tag, so its modules never mix with the release kernel's.
"$KSRC/scripts/config" --file "$O/.config" --set-str LOCALVERSION "-olpcmodern-k$TAG"
K olddefconfig
echo "== options that did not survive on this kernel (expected ones are listed in WP-11):"
"$EXT/scripts/check-kconfig.sh" "$KSRC" $ARCH $BASE $FRAGS 2>/dev/null || true

if [ $BOARD = xo4 ]; then
  # our board file goes into this source tree, as scripts/test-kernel-build.sh does
  cp "$EXT/board/xo4/mmp3-olpc-xo-4.dts" "$KSRC/arch/arm/boot/dts/marvell/"
  grep -q mmp3-olpc-xo-4 "$KSRC/arch/arm/boot/dts/marvell/Makefile" ||
    echo 'dtb-$(CONFIG_MACH_MMP3_DT) += mmp3-olpc-xo-4.dtb' >> "$KSRC/arch/arm/boot/dts/marvell/Makefile"
  K -j"$(nproc)" $IMAGE modules marvell/mmp3-olpc-xo-4.dtb
  cat "$O/arch/arm/boot/zImage" "$O/arch/arm/boot/dts/marvell/mmp3-olpc-xo-4.dtb" > "$S/boot/boot/k$TAG.xo4"
  python3 -I "$EXT/scripts/zimage-dtb-fix.py" "$S/boot/boot/k$TAG.xo4"   # else the firmware drops the DTB
else
  K -j"$(nproc)" $IMAGE modules
  cp "$O/arch/x86/boot/bzImage" "$S/boot/boot/k$TAG.xo1"
fi
REL=$(cat "$O/include/config/kernel.release")

K INSTALL_MOD_PATH="$S" INSTALL_MOD_STRIP=1 DEPMOD="$DEPMOD" modules_install
# our out-of-tree DCON driver, built against this kernel
D=$O/olpc-dcon; rm -rf "${D:?}"; cp -r "$EXT/package/olpc-dcon/src" "$D"
K M="$D" modules
K M="$D" INSTALL_MOD_PATH="$S" INSTALL_MOD_STRIP=1 DEPMOD="$DEPMOD" modules_install
rm -f "$S/lib/modules/$REL/build" "$S/lib/modules/$REL/source"   # links into the build host
echo "$TAG" > "$S/lib/modules/$REL/.xo-tag"
# N31: normalise the shipped module tree -- modules_install/depmod inherit the builder's umask
# (the D61 tarball's .ko files came out 0664); a shipped image wants 0644 files / 0755 dirs.
find "$S/lib/modules/$REL" -type d -exec chmod 755 {} +
find "$S/lib/modules/$REL" -type f -exec chmod 644 {} +

T=$W/kernel-$BOARD-$TAG.tar
tar -C "$S" --owner=0 --group=0 -cf "$T" boot lib
( cd "$W" && sha256sum "kernel-$BOARD-$TAG.tar" > "kernel-$BOARD-$TAG.tar.sha256" )
echo "== built $REL"
printf '   kernel  %s bytes  ->  \\boot\\k%s.%s\n' "$(wc -c < "$S/boot/boot/k$TAG.$BOARD")" "$TAG" "$BOARD"
echo "   modules $(find "$S/lib/modules/$REL" -name '*.ko' | wc -l) files, olpc_dcon: $(find "$S/lib/modules/$REL" -name 'olpc_dcon.ko' | wc -l)"
echo "   $T"
echo "Deploy: tools/xo-kernel-deploy.sh <xo-address> $BOARD $T"
