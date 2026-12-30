#!/bin/sh
# Board fragments may only carry hardware-specific options. Anything else
# belongs in board/common/packages.fragment so both XOs get it.
set -eu
cd "$(dirname "$0")/.."
allowed='^(BR2_i386|BR2_x86_|BR2_arm=|BR2_pj4|BR2_ARM_|BR2_LINUX_KERNEL_|BR2_PACKAGE_XDRIVER_XF86_VIDEO_|BR2_PACKAGE_LINUX_FIRMWARE_|BR2_PACKAGE_KEXEC=)'
rc=0
for f in board/*/board.fragment; do
    bad=$(grep -E '^BR2_' "$f" | grep -vE "$allowed" || true)
    [ -n "$bad" ] && { printf '%s\n' "$bad" | sed "s#^#PARITY VIOLATION $f: #"; rc=1; }
done
# Rule 1 (never write internal storage): no driver for the XO-1's internal NAND. cafe_nand writes a
# bad-block table to the flash when it can't read the stock one (first XO-1 boot, 2026-11-10).
if grep -qE '^CONFIG_MTD_NAND_CAFE=[ym]' board/xo1/*.fragment board/xo1/linux-*.config 2>/dev/null; then
    echo "RULE-1 VIOLATION: CONFIG_MTD_NAND_CAFE is enabled for the XO-1 (it writes to the internal NAND)"; rc=1
fi
# ... and the XO-4's internal eMMC (mmc3) stays disabled in its device tree.
if ! awk '/^&mmc3 *\{/{f=1} f&&/status/{print; exit}' board/xo4/mmp3-olpc-xo-4.dts | grep -q '"disabled"'; then
    echo "RULE-1 VIOLATION: &mmc3 (XO-4 internal eMMC) is not disabled in board/xo4/mmp3-olpc-xo-4.dts"; rc=1
fi
[ $rc = 0 ] && echo "parity OK: board fragments contain only hardware-specific options"
exit $rc
