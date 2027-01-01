#!/bin/sh
# Lid, power button and e-book mode (package/xo-power/src/xo-buttons.c).
#
#   sh scripts/test-xo-buttons.sh                 the rules only; any PC
#   sh scripts/test-xo-buttons.sh KERNEL [CC]     and the real program in a tiny virtual computer with a made-up lid, power
#                                                 button, keyboard and touch screen (about ten seconds)
#
# KERNEL: the one our virtual XO-1 starts with (tools/d74-vm-harness.sh), or any for PCs with CONFIG_INPUT_UINPUT, VIRTIO_BLK
# and EXT4_FS built in. CC: a compiler for that kernel, for example
# output/xo1-v02next/host/bin/i586-buildroot-linux-musl-gcc. Ends with 0 if all is well.
set -eu
SRC=$(cd "$(dirname "$0")/../package/xo-power/src" && pwd)
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

cc -Wall -Wno-unused-function -o "$T/rules" "$SRC/test-xo-buttons.c"
"$T/rules"
[ $# -gt 0 ] || exit 0

KERNEL=$1
CC=${2:-cc}
mkdir "$T/root" "$T/root/dev" "$T/root/proc" "$T/root/sys"
"$CC" -static -O2 -Wall -o "$T/root/xo-buttons" "$SRC/xo-buttons.c"
"$CC" -static -O2 -Wall -o "$T/root/init" "$SRC/scenario-xo-buttons.c"
PATH=$PATH:/sbin:/usr/sbin mke2fs -q -t ext4 -d "$T/root" "$T/disk" 16M
QEMU="qemu-system-i386 -cpu pentium2"
file -b "$T/root/init" | grep -q 64-bit && QEMU=qemu-system-x86_64
timeout 60 $QEMU -m 256 -nographic -no-reboot -net none -kernel "$KERNEL" -drive file="$T/disk",format=raw,if=virtio \
    -append "console=ttyS0 root=/dev/vda rw init=/init quiet panic=-1 reboot=t" </dev/null | tr -d '\r' | tee "$T/log"
grep -q "^xo-buttons: PASS" "$T/log"
