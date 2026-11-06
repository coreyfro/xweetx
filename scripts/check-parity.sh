#!/bin/sh
# Board fragments may only carry hardware-specific options. Anything else
# belongs in board/common/packages.fragment so both XOs get it.
set -eu
cd "$(dirname "$0")/.."
allowed='^(BR2_i386|BR2_x86_|BR2_arm=|BR2_pj4|BR2_ARM_|BR2_LINUX_KERNEL_|BR2_PACKAGE_XDRIVER_XF86_VIDEO_|BR2_PACKAGE_LINUX_FIRMWARE_)'
rc=0
for f in board/*/board.fragment; do
    bad=$(grep -E '^BR2_' "$f" | grep -vE "$allowed" || true)
    [ -n "$bad" ] && { printf '%s\n' "$bad" | sed "s#^#PARITY VIOLATION $f: #"; rc=1; }
done
[ $rc = 0 ] && echo "parity OK: board fragments contain only hardware-specific options"
exit $rc
