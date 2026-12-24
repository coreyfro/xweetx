#!/bin/sh
# d35-kernel-build.sh v4 — D35 (boot-to-Home timing): qemu-test kernel from
# the N26 (edcc9629) config chain. LESSON from v3: the in-tree shipped .config
# lacks the explicit "# CONFIG_64BIT is not set" line (buildroot stripped it),
# so olddefconfig defaulted to 64-bit. Correct base = the repo's own chain:
#   board/xo1/linux-6.18.config + board/common/linux-common.fragment
#   + board/xo1/linux.fragment   (exactly what BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES names)
#   + qemu-test.fragment (virtio drivers for QEMU)
# built in a COPY of the N26 kernel tree (original untouched).
# Result: 6.18.66-olpcmodern 32-bit + virtio => modules match edcc9629 rootfs.
set -eu
BOOT=$HOME/Build/Apps/buildroot/output
SRC=$BOOT/xo1-v02chat/build/linux-6.18.66
COPY=$BOOT/qemu-d35-src
O=$BOOT/qemu-d35-kernel
CFG=$HOME/d35-cfgs
CC=$BOOT/xo1-v02chat/host/bin/i586-buildroot-linux-musl-

[ -x "${CC}gcc" ] || { echo "FAIL: no toolchain at ${CC}gcc"; exit 1; }
for f in linux-6.18.config linux-common.fragment linux.fragment qemu-test.fragment; do
    [ -f "$CFG/$f" ] || { echo "FAIL: missing $CFG/$f"; exit 1; }
done

if [ ! -d "$COPY" ]; then
    echo "=== copying kernel tree (~2 GB) ==="
    cp -a "$SRC" "$COPY"
fi
echo "=== mrproper the COPY ==="
make -s -C "$COPY" ARCH=x86 mrproper
mkdir -p "$O"
echo "=== merge chain: base + common + xo1 fragment + qemu-test ==="
cp "$CFG/linux-6.18.config" "$O/.config"
"$COPY/scripts/kconfig/merge_config.sh" -m -O "$O" "$O/.config" \
    "$CFG/linux-common.fragment" "$CFG/linux.fragment" "$CFG/qemu-test.fragment"
cp "$O/.config" "$COPY/.config"
echo "=== olddefconfig ==="
make -s -C "$COPY" ARCH=x86 CROSS_COMPILE="$CC" olddefconfig
echo "=== arch check (must be 32-bit) ==="
grep -E "^CONFIG_64BIT|^CONFIG_X86_32=|^# CONFIG_X86_32=" "$COPY/.config" || true
grep -qE "^CONFIG_X86_32=y" "$COPY/.config" || { echo "FAIL: config is not 32-bit"; exit 1; }
grep -qE "^# CONFIG_64BIT is not set" "$COPY/.config" || { echo "WARN: no explicit 64BIT=n line (X86_32=y present, ok)"; }
echo "=== building bzImage -j12 ==="
make -s -C "$COPY" ARCH=x86 CROSS_COMPILE="$CC" -j12 bzImage
echo "=== build done ==="
echo "kernel.release: $(cat "$COPY/include/config/kernel.release")"
ls -la "$COPY/arch/x86/boot/bzImage"
grep -E "^CONFIG_VIRTIO_BLK=|^CONFIG_VIRTIO_NET=|^CONFIG_M586MMX=" "$COPY/.config"
echo "D35 KERNEL BUILD DONE"