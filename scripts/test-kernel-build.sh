#!/bin/sh
# test-kernel-build.sh KSRC OUTDIR -- build XO-4 zImage+dtb and XO-1 bzImage
# with distro cross compilers (smoke test outside Buildroot).
set -eu
K=$1; OUT=$2; EXT=$(cd "$(dirname "$0")/.." && pwd); J=$(nproc)
mkdir -p "$OUT"
# --- XO-4
O4=$OUT/xo4; mkdir -p $O4
make -s -C $K O=$O4 ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- mmp2_defconfig
$K/scripts/kconfig/merge_config.sh -m -O $O4 $O4/.config $EXT/board/common/linux-common.fragment $EXT/board/xo4/linux.fragment >/dev/null
make -s -C $K O=$O4 ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- olddefconfig
cp $EXT/board/xo4/mmp3-olpc-xo-4.dts $K/arch/arm/boot/dts/marvell/
grep -q mmp3-olpc-xo-4 $K/arch/arm/boot/dts/marvell/Makefile || echo 'dtb-$(CONFIG_MACH_MMP3_DT) += mmp3-olpc-xo-4.dtb' >> $K/arch/arm/boot/dts/marvell/Makefile
{ s=$(date +%s); make -C $K O=$O4 ARCH=arm CROSS_COMPILE=arm-linux-gnueabihf- -j$J zImage marvell/mmp3-olpc-xo-4.dtb > $O4/build.log 2>&1; r=$?; echo "build took $(( $(date +%s) - s )) s" >> $O4/build.log; [ $r = 0 ]; } || { echo "XO-4 BUILD FAILED"; grep -E "error|Error" $O4/build.log | head -20; }
[ -f $O4/arch/arm/boot/zImage ] && cat $O4/arch/arm/boot/zImage $O4/arch/arm/boot/dts/marvell/mmp3-olpc-xo-4.dtb > $O4/zImage-xo4 && python3 -I $EXT/scripts/zimage-dtb-fix.py $O4/zImage-xo4 && ls -l $O4/zImage-xo4
# --- XO-1
O1=$OUT/xo1; mkdir -p $O1
make -s -C $K O=$O1 ARCH=x86 CROSS_COMPILE=i686-linux-gnu- allnoconfig
$K/scripts/kconfig/merge_config.sh -m -O $O1 $O1/.config $EXT/board/xo1/linux-base.fragment $EXT/board/common/linux-common.fragment $EXT/board/xo1/linux.fragment >/dev/null
make -s -C $K O=$O1 ARCH=x86 CROSS_COMPILE=i686-linux-gnu- olddefconfig
{ s=$(date +%s); make -C $K O=$O1 ARCH=x86 CROSS_COMPILE=i686-linux-gnu- -j$J bzImage > $O1/build.log 2>&1; r=$?; echo "build took $(( $(date +%s) - s )) s" >> $O1/build.log; [ $r = 0 ]; } || { echo "XO-1 BUILD FAILED"; grep -E "error|Error" $O1/build.log | head -20; }
[ -f $O1/arch/x86/boot/bzImage ] && ls -l $O1/arch/x86/boot/bzImage
tail -n 3 $O4/build.log; tail -n 3 $O1/build.log
