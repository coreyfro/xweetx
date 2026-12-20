#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# d74-vm-kernel.sh — D74: QEMU-video variant of the 6.18.68 test kernel.
#
# Same recipe as tools/d62-variant-kernel.sh (private mrproper'd copy of the
# shipped tree + shipped config + qemu-test.fragment + 32-bit pin + gates +
# LOCALVERSION untouched so the rootfs module tree still loads), PLUS
# board/xo1/qemu-video.fragment (DRM_BOCHS) so QEMU's Bochs VGA gives Xorg a
# screen. Output goes to ~/d74/kernels/ — the d62/K19 artifacts are NOT
# touched. Runs on smarty, inside the usual memory scope, JLEVEL=4.
set -eu
D74=$HOME/d74
BR=$HOME/Build/Apps/buildroot
MIRROR=$HOME/Build/Apps/xweetx
CC=$BR/output/xo1-v02chat/host/bin/i586-buildroot-linux-musl-
FRAG1=$MIRROR/board/xo1/qemu-test.fragment
FRAG2=$MIRROR/board/xo1/qemu-video.fragment
LOGDIR=$D74/logs
mkdir -p "$D74/kernels" "$LOGDIR"
LOG=$LOGDIR/kernel-$(date -u +%Y%m%dT%H%M%SZ).log
exec >> "$LOG" 2>&1
echo "=== D74 video variant kernel $(date -u +%FT%TZ) ==="

[ -x "${CC}gcc" ] || { echo "FAIL: no toolchain at ${CC}gcc"; exit 1; }
[ -f "$FRAG1" ] && [ -f "$FRAG2" ] || { echo "FAIL: missing fragment (sync mirror)"; exit 1; }

SRC=$HOME/d62/src-6.18.68
SHIPPED6=$BR/output/xo1-v02chat/build/linux-6.18.68
[ -f "$SRC/Makefile" ] || { echo "FAIL: no private src copy at $SRC"; exit 1; }
[ -f "$SHIPPED6/.config" ] || { echo "FAIL: no shipped config"; exit 1; }

O=$D74/var-618-vm
rm -rf "$O"; mkdir -p "$O"
echo "=== mrproper the private copy (shipped tree untouched) ==="
( cd "$SRC" && make ARCH=x86 mrproper ) || echo "WARN: mrproper rc=$?"

cp "$SHIPPED6/.config" "$O/.config"
"$SRC/scripts/kconfig/merge_config.sh" -m -O "$O" "$O/.config" "$FRAG1" "$FRAG2"
# 32-bit pin BEFORE olddefconfig (d62 lesson: missing CONFIG_64BIT resolves to y)
if grep -q "^CONFIG_64BIT=y" "$O/.config"; then
    echo "FAIL: config is 64-bit"; exit 1
fi
sed -i '/^CONFIG_64BIT=/d; /^# CONFIG_64BIT is not set$/d' "$O/.config"
printf '%s\n' '# CONFIG_64BIT is not set' >> "$O/.config"
make -s -C "$SRC" O="$O" ARCH=x86 CROSS_COMPILE="$CC" olddefconfig

# 64-bit pin insurance: one observed non-deterministic flip of 64BIT to y
# after olddefconfig (2026-12-20, likely a race with a concurrent make in
# the shared source tree). Re-pin + re-run once; the gate below stays
# authoritative.
if ! grep -q "^CONFIG_X86_32=y" "$O/.config"; then
    echo "WARN: X86_32 missing after first olddefconfig -- re-pinning and retrying once"
    sed -i '/^CONFIG_64BIT=/d; /^# CONFIG_64BIT is not set$/d' "$O/.config"
    printf '%s\n' '# CONFIG_64BIT is not set' >> "$O/.config"
    make -s -C "$SRC" O="$O" ARCH=x86 CROSS_COMPILE="$CC" olddefconfig
fi

# gates (d62's + the video one)
grep -q "^CONFIG_X86_32=y" "$O/.config" || { echo "FAIL: not 32-bit"; exit 1; }
grep -q "^CONFIG_VIRTIO_BLK=y" "$O/.config" || { echo "FAIL: no VIRTIO_BLK"; exit 1; }
grep -q "^CONFIG_VIRTIO_NET=y" "$O/.config" || { echo "FAIL: no VIRTIO_NET"; exit 1; }
grep -q "^CONFIG_DRM_BOCHS=y" "$O/.config" \
    || { echo "FAIL: DRM_BOCHS not set after olddefconfig (dependency chain?)"; exit 1; }
lv=$(grep "^CONFIG_LOCALVERSION=" "$O/.config" || true)
echo "localversion: ${lv:-<none>}"
case "$lv" in *'="-olpcmodern"'*) ;; *) echo "FAIL: LOCALVERSION != -olpcmodern"; exit 1 ;; esac

echo "=== building bzImage (JLEVEL=4) ==="
make -s -C "$SRC" O="$O" ARCH=x86 CROSS_COMPILE="$CC" -j4 bzImage
cp "$O/arch/x86/boot/bzImage" "$D74/kernels/var-618-vm.xo1"
cp "$O/.config" "$D74/kernels/var-618-vm.config"
echo "built:"
sha256sum "$D74/kernels/var-618-vm.xo1"
echo "=== done $(date -u +%FT%TZ) ==="