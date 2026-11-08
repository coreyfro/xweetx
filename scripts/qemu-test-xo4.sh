#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# qemu-test-xo4.sh KSRC ROOTFS [SECONDS]
#
# Boot the real XO-4 root filesystem in QEMU's generic ARM board (-M virt) on a
# Cortex-A15: a superset of the XO-4's PJ4B (ARMv7, NEON, VFPv3), 2 GB like the XO-4.
# QEMU cannot emulate the MMP3 itself, so the kernel is a test-only build: the real
# XO-4 kernel config (mmp2_defconfig + linux-common + xo4 fragments) plus
# board/xo4/qemu-test.fragment (virt board, PL011 serial, virtio).
#
# PASS = no "Illegal instruction", no "Function not implemented", every init
# script reports OK.  The root filesystem is never modified (-snapshot).
set -eu
K=$1; ROOTFS=$2; SECS=${3:-120}
EXT=$(cd "$(dirname "$0")/.." && pwd)
O=${QEMU_KDIR:-$EXT/output/qemu-xo4-kernel}
LOG=$O/console.log
mkdir -p "$O"
# Compiler: Buildroot's own ARM toolchain if present (absolute path: kconfig runs from O=),
# else a distro arm-linux-gnueabihf cross compiler.  Override with CROSS_COMPILE=...
BRTC=$(cd "$(dirname "$ROOTFS")/.." && pwd)/host/bin/arm-buildroot-linux-musleabihf-
if [ -z "${CROSS_COMPILE:-}" ]; then
    if [ -x "${BRTC}gcc" ]; then CROSS_COMPILE=$BRTC; else CROSS_COMPILE=arm-linux-gnueabihf-; fi
fi
make -s -C "$K" O="$O" ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" mmp2_defconfig
"$K/scripts/kconfig/merge_config.sh" -m -O "$O" "$O/.config" \
    "$EXT/board/common/linux-common.fragment" "$EXT/board/xo4/linux.fragment" \
    "$EXT/board/xo4/qemu-test.fragment" >/dev/null
make -s -C "$K" O="$O" ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" olddefconfig
make -s -C "$K" O="$O" ARCH=arm CROSS_COMPILE="$CROSS_COMPILE" -j"$(nproc)" zImage

rm -f "$LOG"
timeout "$SECS" qemu-system-arm -M virt,highmem=off -cpu cortex-a15 -m 2048 -smp 2 \
    -kernel "$O/arch/arm/boot/zImage" \
    -append "console=ttyAMA0,115200 root=/dev/vda rw rootwait loglevel=6" \
    -drive file="$ROOTFS",format=raw,if=none,id=hd0 -device virtio-blk-device,drive=hd0 -snapshot \
    -netdev user,id=n0 -device virtio-net-device,netdev=n0 \
    -display none -serial file:"$LOG" -monitor none < /dev/null || true

ill=$(grep -c "Illegal instruction" "$LOG" || true)
nosys=$(grep -c "Function not implemented" "$LOG" || true)
fail=$(grep -cE "^Starting .*FAIL" "$LOG" || true)
ok=$(grep -cE "^Starting .*OK" "$LOG" || true)
echo "console log: $LOG"
echo "init scripts OK=$ok FAIL=$fail  illegal-instruction=$ill  ENOSYS=$nosys"
grep -E "^Starting " "$LOG" | sed 's/^/  /'
[ "$ill" = 0 ] && [ "$nosys" = 0 ] && [ "$fail" = 0 ] && [ "$ok" -gt 0 ] && echo PASS && exit 0
echo FAIL; exit 1
