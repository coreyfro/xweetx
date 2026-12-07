#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# qemu-import-probe.sh OUTDIR — Instruction 9 part 3: import the modern stack under
# qemu-i386 user mode (the attempt-8 probe mechanism: -cpu pentium2, -L target as sysroot),
# then `sugar --help`. GI typelibs and site-packages point at the target tree.
# Usage: qemu-import-probe.sh <buildroot-output-dir e.g. output/xo1-modern>
O=$1
T=$O/target
Q=$O/host/bin/qemu-i386
export GI_TYPELIB_PATH=$T/usr/lib/girepository-1.0
export PYTHONPATH=$T/usr/lib/python3.14/site-packages
echo "=== typelibs of interest ==="
ls $T/usr/lib/girepository-1.0/ | grep -iE "wnck|telepathyglib|^Gst-1|sugar" | head -6
echo "=== imports ==="
run() {
    echo "--- $1"
    timeout 120 "$Q" -cpu pentium2 -L "$T" "$T/usr/bin/python3" -c "$1" > /tmp/qip-out.$$ 2>&1
    rc=$?
    tail -4 /tmp/qip-out.$$
    echo "    exit=$rc"
    rm -f /tmp/qip-out.$$
}
run "import sugar3; print('sugar3 OK')"
run "import jarabe; print('jarabe OK')"
run "import gi; gi.require_version('TelepathyGLib','0.12'); from gi.repository import TelepathyGLib; print('TelepathyGLib OK')"
run "import gi; gi.require_version('Wnck','3.0'); from gi.repository import Wnck; print('Wnck OK')"
run "import gi; gi.require_version('Gst','1.0'); from gi.repository import Gst; print('Gst OK')"
echo "=== sugar --help ==="
timeout 120 "$Q" -cpu pentium2 -L "$T" "$T/usr/bin/python3" "$T/usr/bin/sugar" --help > /tmp/qip-sugar.$$ 2>&1
echo "exit=$?"
head -12 /tmp/qip-sugar.$$
rm -f /tmp/qip-sugar.$$