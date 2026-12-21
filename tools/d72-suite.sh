#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# d72-suite.sh — D72 sub-steps 1+2 (A-157 §3): re-run scenario f-oops-rate
# (the A-152 §2 recipe: 64 GiB disk, v6 retry script, cut +1 s into the grow,
# one retry boot per trial) on every D72 kernel that built, 10 trials each,
# then the x86_64 leg. Sequential: one VM at a time (measurement fidelity).
#
# The v6 retry-path script override is REQUIRED: the shipped v7 has the
# one-attempt started-marker gate (the D71 mitigation), which suppresses the
# very retry whose oops we are counting. Same override the D71 measurement
# runs used (f-summary.txt: script_override=.../S01growhome-v6).
#
# Runs from the smarty mirror so artifacts reference the committed tool
# version. Each kernel's artifacts/f is moved aside afterwards (console logs
# would otherwise overwrite); summary.txt lines accumulate with the kernel
# path, as in D71.
set -u
D72=$HOME/d72
MIRROR=$HOME/Build/Apps/xweetx
H=$MIRROR/tools/d71-vm-harness.sh
V6=$HOME/d71-vm/S01growhome-v6
LOGDIR=$D72/logs
mkdir -p "$LOGDIR"
STAMP=$(date -u +%Y%m%dT%H%M%SZ)
LOG=$LOGDIR/suite-$STAMP.log
exec >> "$LOG" 2>&1
echo "=== D72 suite start $(date -u +%FT%TZ) on $(hostname) ==="
[ -f "$H" ]  || { echo "FATAL: harness missing (sync the mirror)"; exit 1; }
[ -f "$V6" ] || { echo "FATAL: v6 retry script missing at $V6"; exit 1; }

# move D71-era artifacts out of the way once (f/ is reused by every run)
if [ -d "$HOME/d71-vm/artifacts/f" ] && [ ! -e "$HOME/d71-vm/artifacts/f-pre-d72-$STAMP" ]; then
    mv "$HOME/d71-vm/artifacts/f" "$HOME/d71-vm/artifacts/f-pre-d72-$STAMP"
    echo "moved pre-existing artifacts/f -> f-pre-d72-$STAMP"
fi

run_f() { # LABEL KERNEL [EXTRA_ENV...]
    label=$1; kern=$2; shift 2
    if [ ! -f "$kern" ]; then echo "SKIP $label: no kernel at $kern"; return 0; fi
    echo "=== $label: START $(date -u +%FT%TZ) kernel=$kern ==="
    ( export D71_KERNEL="$kern" D71_SCRIPT_OVERRIDE="$V6" D71_TRIALS=10 "$@"
      sh "$H" f-oops-rate )
    rc=$?
    art=$HOME/d71-vm/artifacts/f
    if [ -d "$art" ]; then
        mv "$art" "$HOME/d71-vm/artifacts/f-$label-$STAMP"
        echo "=== $label: artifacts -> f-$label-$STAMP ==="
    fi
    echo "=== $label: DONE rc=$rc $(date -u +%FT%TZ) ==="
}

run_f 61869-i586   "$D72/kernels/var-61869.xo1"
run_f 7310-i586    "$D72/kernels/var-7310.xo1"
run_f 74-i586      "$D72/kernels/var-74.xo1"

# --- x86_64 leg (D72 sub-step 2). NOTE: the field v6 script refuses non-i?86
# (XO-1 arch guard, line 104), so this leg needs the ONE-LINE variant
# S01growhome-v6-x86_64 (diff-verified; shas in the report). Self-test gate
# first: if the i386 rootfs does not boot+reach the grow under IA32 emulation,
# do NOT burn 10 doomed trials. See tools/d72-run-x86-leg.sh (the standalone
# runner used when the i586 legs predate this fix).
XK=$D72/kernels/var-61869-x86_64.xo1
V6X=$HOME/d71-vm/S01growhome-v6-x86_64
if [ ! -f "$XK" ]; then
    echo "SKIP 61869-x86_64: kernel not built"
elif [ ! -f "$V6X" ]; then
    echo "SKIP 61869-x86_64: script variant missing at $V6X"
else
    echo "=== 61869-x86_64: self-test boot (override: $(basename "$V6X")) ==="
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
        tail -5 "$SELFLOG"
    fi
fi

echo "=== D72 suite end $(date -u +%FT%TZ) ==="