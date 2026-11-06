#!/bin/sh
# check-brconfig.sh BUILDROOT_DIR -- run each defconfig through Buildroot's
# Kconfig and report requested options that were dropped (unmet deps/typos).
set -eu
BR=$1; EXT=$(cd "$(dirname "$0")/.." && pwd)
for b in xo1 xo4; do
    O=$(mktemp -d)
    make -s -C "$BR" BR2_EXTERNAL="$EXT" O="$O" ${b}_defconfig >/dev/null
    echo "== $b"
    grep -E '^BR2_[A-Za-z0-9_]+=' "$EXT/configs/${b}_defconfig" | while IFS= read -r line; do
        sym=${line%%=*}
        exp=$(printf '%s' "$line" | sed "s#\$(BR2_EXTERNAL_OLPC_MODERN_PATH)#$EXT#g")
        grep -qxF "$exp" "$O/.config" || grep -qxF "$line" "$O/.config" || \
            echo "  DROPPED/CHANGED: $line  -> $(grep -E "^$sym=|^# $sym is not set" "$O/.config" || echo absent)"
    done
    rm -rf "$O"
done
