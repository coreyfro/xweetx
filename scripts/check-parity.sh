#!/bin/sh
# Both XOs get the same software (owner, 2026-12-29), also what only one of them uses: a program that finds nothing
# to do costs a little space, a missing one costs a search. Board fragments may only choose the processor, the kernel
# and the graphics driver. scripts/compare-images.py checks the finished images.
set -eu
cd "$(dirname "$0")/.."
allowed='^(BR2_i386|BR2_x86_|BR2_arm=|BR2_pj4|BR2_ARM_|BR2_LINUX_KERNEL_|BR2_PACKAGE_XDRIVER_XF86_VIDEO_)'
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
