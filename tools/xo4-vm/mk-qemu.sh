#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# mk-qemu.sh QEMU_SOURCE_TARBALL BUILD_DIR: QEMU 11.2.0 with the "xo4" board. Result: BUILD_DIR/build/qemu-system-arm
set -e
T=$(realpath "$1"); D=$2; H=$(cd "$(dirname "$0")" && pwd)
echo "baae6eac4a6dbeffaff194e23f0fe7f72514480071bb2d0f0e9b70c3b4aaded5  $T" | sha256sum -c -
mkdir -p "$D/src" "$D/build"; [ -f "$D/src/configure" ] || tar -xJf "$T" -C "$D/src" --strip-components=1
cp "$H/xo4.c" "$D/src/hw/arm/xo4.c"; cd "$D/src"
grep -q "'xo4.c'" hw/arm/meson.build || sed -i "/^hw_arch += {'arm'/i arm_common_ss.add(when: 'CONFIG_ZYNQ', if_true: files('xo4.c'))" hw/arm/meson.build
grep -q "'xo4.c'" hw/arm/meson.build || echo "arm_common_ss.add(when: 'CONFIG_ZYNQ', if_true: files('xo4.c'))" >> hw/arm/meson.build
python3 - <<'P'
import re
f='hw/arm/Kconfig'; s=open(f).read()
i=s.index('config ZYNQ\n'); j=s.index('\nconfig ',i+5); b=s[i:j]
for x in ('DS1338','BITBANG_I2C','PL310'):
    if 'select '+x not in b: b=b.replace('    select XILINX # UART\n','    select %s\n    select XILINX # UART\n'%x,1)
s=s[:i]+b+s[j:]; assert b.count('select DS1338')==1; open(f,'w').write(s)
f='hw/block/m25p80.c'; s=open(f).read()
if 'w25q16xo' not in s:     # the XO-4's flash chip
    s,n=re.subn(r'(    \{ INFO\("w25x16".*\n)',r'\1    { INFO("w25q16xo", 0xef4015, 0, 64 << 10, 32, ER_4K) },\n',s); assert n==1; open(f,'w').write(s)
f='target/arm/tcg/translate-vfp.c'; s=open(f).read()
a='if (IS_USER(s) || dc_isar_feature(aa32_fpsp_v3, s)) {\n            return false;\n        }\n        break;\n    default:'
if a in s: s=s.replace(a,a.replace(' || dc_isar_feature(aa32_fpsp_v3, s)','')); open(f,'w').write(s)   # the PJ4B has FPINST
P
# fdt: 'internal' builds libfdt from the pinned dtc wrap instead of asking the
# host for libfdt-dev. D114 2026-12-29: smarty has the libfdt1 runtime only and
# no sudo for the -dev package, and 'system' hard-fails there ("C shared or
# static library 'fdt' not found"). Same libfdt code either way.
cd "$D/build"; [ -f build.ninja ] || "$D/src/configure" --target-list=arm-softmmu --without-default-features --enable-tcg --enable-system --enable-fdt=internal --enable-pixman --enable-hmp --enable-slirp --enable-png
ninja qemu-system-arm; ls -l qemu-system-arm
