#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# d72-run-x86-leg.sh — D72 sub-step 2 (A-157 §3): the x86_64 leg of the
# oops-rate measurement, standalone (the main suite already ran its i586
# legs before this script existed; re-running them would only burn time).
#
# WHY A SCRIPT VARIANT: the field S01growhome-v6 refuses to run unless
# `uname -m` matches i?86 (XO-1-only guard, line 104). Under an x86_64
# kernel uname reports x86_64, so the script bails at the guard and the
# recipe never starts. The x86_64 leg therefore uses
# ~/d71-vm/S01growhome-v6-x86_64 = v6 with EXACTLY that one case-line
# extended (verified by diff; both shas recorded in the report). The guard
# exists to keep the field script off XO-4s; a QEMU x86_64 test box is not
# an XO-4, and the ext4 code under test is arch-independent C. Everything
# else about the recipe is byte-identical to the i586 legs and D71.
set -u
D72=$HOME/d72
MIRROR=$HOME/Build/Apps/xweetx
H=$MIRROR/tools/d71-vm-harness.sh
V6X=$HOME/d71-vm/S01growhome-v6-x86_64
XK=$D72/kernels/var-61869-x86_64.xo1
LOGDIR=$D72/logs
mkdir -p "$LOGDIR"
STAMP=$(date -u +%Y%m%dT%H%M%SZ)
LOG=$LOGDIR/x86leg-$STAMP.log
exec >> "$LOG" 2>&1
echo "=== D72 x86_64 leg start $(date -u +%FT%TZ) on $(hostname) ==="
[ -f "$H" ]  || { echo "FATAL: harness missing (sync the mirror)"; exit 1; }
[ -f "$V6X" ] || { echo "FATAL: script variant missing at $V6X"; exit 1; }
[ -f "$XK" ] || { echo "FATAL: kernel missing at $XK"; exit 1; }

echo "=== self-test boot (qemu-system-x86_64/-cpu max/512MB, override $(sha256sum "$V6X" | cut -c1-16)…) ==="
SELFLOG=$LOGDIR/selftest-x86-$STAMP.log
( export D71_KERNEL="$XK" D71_SCRIPT_OVERRIDE="$V6X" \
         D71_QEMU=qemu-system-x86_64 D71_CPU=max D71_MEM=512
  sh "$H" selftest-x86 ) > "$SELFLOG" 2>&1
if grep -q "SELFTEST: PASS" "$SELFLOG"; then
    echo "selftest PASS -- running the x86_64 leg (10 trials)"
    echo "=== 61869-x86_64: START $(date -u +%FT%TZ) kernel=$XK ==="
    ( export D71_KERNEL="$XK" D71_SCRIPT_OVERRIDE="$V6X" D71_TRIALS=10 \
             D71_QEMU=qemu-system-x86_64 D71_CPU=max D71_MEM=512
      sh "$H" f-oops-rate )
    rc=$?
    art=$HOME/d71-vm/artifacts/f
    if [ -d "$art" ]; then
        mv "$art" "$HOME/d71-vm/artifacts/f-61869-x86_64-$STAMP"
        echo "=== 61869-x86_64: artifacts -> f-61869-x86_64-$STAMP ==="
    fi
    echo "=== 61869-x86_64: DONE rc=$rc $(date -u +%FT%TZ) ==="
else
    echo "selftest FAIL -- x86_64 leg NOT run (see $SELFLOG)"
    tail -8 "$SELFLOG"
fi
echo "=== D72 x86_64 leg end $(date -u +%FT%TZ) ==="