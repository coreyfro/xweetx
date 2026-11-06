#!/bin/sh
# gen-xo1-kconfig.sh KSRC -- regenerate board/xo1/linux-<ver>.config from
# allnoconfig + XO-1 base + common + XO-1 fragments (lean kernel).
set -eu
K=$1; EXT=$(cd "$(dirname "$0")/.." && pwd); O=$(mktemp -d)
make -s -C "$K" O="$O" ARCH=x86 allnoconfig
"$K/scripts/kconfig/merge_config.sh" -m -O "$O" "$O/.config" "$EXT/board/xo1/linux-base.fragment" \
    "$EXT/board/common/linux-common.fragment" "$EXT/board/xo1/linux.fragment" >/dev/null
make -s -C "$K" O="$O" ARCH=x86 olddefconfig
V=$(make -s -C "$K" kernelversion | cut -d. -f1-2)
cp "$O/.config" "$EXT/board/xo1/linux-$V.config"; rm -rf "$O"
echo "wrote board/xo1/linux-$V.config"
