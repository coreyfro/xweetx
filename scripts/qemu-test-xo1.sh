#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# qemu-test-xo1.sh KSRC ROOTFS [SECONDS]
#
# Boot the real XO-1 root filesystem in QEMU on an SSE-less, CMOV-capable CPU
# (-cpu pentium2, closest QEMU model to the Geode LX; NOT -cpu pentium, which
# lacks CMOV that the Geode does have) with 256 MB, using a test-only kernel
# (board/xo1/linux-6.18.config + board/xo1/qemu-test.fragment).
#
# PASS = no "Illegal instruction", no "Function not implemented", every init
# script reports OK.  The root filesystem is never modified (-snapshot).
set -eu
K=$1; ROOTFS=$2; SECS=${3:-90}
EXT=$(cd "$(dirname "$0")/.." && pwd)
O=${QEMU_KDIR:-$EXT/output/qemu-xo1-kernel}
LOG=$O/console.log
mkdir -p "$O"
# Compiler: Buildroot's own i586 toolchain if present (works on ARM64 build hosts such as a Pi 5),
# else a distro i686 cross compiler.  Override with CROSS_COMPILE=...
# Absolute: the kernel's kconfig runs `command -v $(CC)` from the build dir
# (O=...), where a relative path would not resolve.
BRTC=$(cd "$(dirname "$ROOTFS")/.." && pwd)/host/bin/i586-buildroot-linux-musl-
if [ -z "${CROSS_COMPILE:-}" ]; then
    if [ -x "${BRTC}gcc" ]; then CROSS_COMPILE=$BRTC; else CROSS_COMPILE=i686-linux-gnu-; fi
fi
cp "$EXT/board/xo1/linux-6.18.config" "$O/.config"
"$K/scripts/kconfig/merge_config.sh" -m -O "$O" "$O/.config" "$EXT/board/xo1/qemu-test.fragment" >/dev/null
make -s -C "$K" O="$O" ARCH=x86 CROSS_COMPILE="$CROSS_COMPILE" olddefconfig
make -s -C "$K" O="$O" ARCH=x86 CROSS_COMPILE="$CROSS_COMPILE" -j"$(nproc)" bzImage

rm -f "$LOG"
timeout "$SECS" qemu-system-i386 -M pc -cpu pentium2 -m 256 -smp 1 \
    -kernel "$O/arch/x86/boot/bzImage" \
    -append "console=ttyS0,115200 root=/dev/vda rw rootwait loglevel=6" \
    -drive file="$ROOTFS",format=raw,if=virtio -snapshot \
    -netdev user,id=n0 -device virtio-net-pci,netdev=n0 \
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
