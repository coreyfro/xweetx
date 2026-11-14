#!/bin/sh
# Buildroot post-image hook (runs for both boards). $1 = images dir.
# XO-4: Buildroot appends the device tree to the zImage (zImage.<dtb>); OLPC Open Firmware loads only
# the range the zImage header declares, which drops that tree. Make the header cover it.
# (scripts/zimage-dtb-fix.py; XO-4 first boot, 2026-11-12.) The XO-1's bzImage is not affected.
set -eu
EXT=$(cd "$(dirname "$0")/../.." && pwd)
for z in "$1"/zImage.*; do
    [ -f "$z" ] || continue
    python3 -I "$EXT/scripts/zimage-dtb-fix.py" "$z"
done
