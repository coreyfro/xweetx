#!/bin/bash
# m2_stock_run.sh — Instruction 39, item 4. DRAFT v0.1 (skeleton).
# Pi-side runner for the REAL stock XOs (M2a: .152-on-stock-883, M2b: .65 stock
# 13.2.11). Reuses the i38 measurement scripts with STOCK parameters, over SSH,
# under the hard rule: NOTHING written to stock internal storage —
#   * tools are PIPED (ssh dev 'python -' < tool.py) or staged in the device's /tmp
#     ONLY IF /tmp is tmpfs (checked at runtime, refused otherwise),
#   * all results on stdout (captured here), screenshots piped (never stored on-device),
#   * no package installs, no config edits, no writes outside /tmp-if-tmpfs.
# Dry-run target: the xo-sugar-chroot trees stock113/stock1311 on .152 (item 3 proved
# the pipe path there; the same code runs against the real devices).
#
# Usage: m2_stock_run.sh <device-ip> <tree-or-native> <activity-bundle> <icon-x> <icon-y> [shots-dir]
#   device-ip      : stock XO address (e.g. 192.168.3.65)
#   tree-or-native : "native" = tools run on the stock device's own python;
#                    (chroot mode is rehearsal-only, handled by the dry-run wrapper)
#   activity-bundle: e.g. Calculate-37 (883) / Calculate-45.1 (13.2.11)
#   icon-x/y       : coordinates IN THE ACTUAL SCREEN MODE (never hardcoded;
#                    re-derived per run — DCON anomaly means mode may vary)
# Exit: 0 ok; nonzero = a stage failed (message on stdout).
set -u
DEV="$1"; BUNDLE="$3"; IX="$4"; IY="$5"
SSH="ssh -o BatchMode=yes -o ConnectTimeout=10 root@$DEV"
TOOLS_DIR="$(cd "$(dirname "$0")/../tools" && pwd)"   # xwdump.py i38_measure.py i38_waitgone.py
SHOTS="${6:-/tmp/m2-shots-$$}"
mkdir -p "$SHOTS"

fail() { echo "=M2-FAIL $1"; exit 1; }

echo "== [0] device identity + read-only sanity"
$SSH 'uname -a; cat /etc/redhat-release 2>/dev/null || head -2 /etc/os-release 2>/dev/null; id' || fail "ssh-identity"
# Confirm which python the stock device has (must be 2.x for our tools)
$SSH 'command -v python python2 python2.7 2>/dev/null; python -V 2>&1' || fail "python-probe"
# libX11/libXtst presence (ctypes needs them)
$SSH 'ls /usr/lib/libX11.so.6* /usr/lib/i386-linux-gnu/libX11.so.6* /usr/lib/libXtst.so.6* /usr/lib/i386-linux-gnu/libXtst.so.6* 2>/dev/null' || echo "=WARN no-libX11-libXtst-found"
# xwd availability (shot strategy depends on it)
$SSH 'command -v xwd' >/dev/null 2>&1 && XWD=yes || XWD=no
echo "xwd-in-stock-tree: $XWD"
# /tmp tmpfs check (only place we may ever stage files on a stock device)
TMPFS=$($SSH 'grep " /tmp " /proc/mounts' | grep -q tmpfs && echo yes || echo no)
echo "tmp-is-tmpfs: $TMPFS"
[ "$TMPFS" = yes ] || echo "=NOTE /tmp not tmpfs — staging refused; pipe-only mode (tools via stdin, shots via stdout pipe)"

echo "== [1] stage tools (pipe-only; no device writes)"
# xwdump.py + i38_waitgone.py + i38_measure.py must sit together (waitgone imports measure).
# Pipe-only mode: cat each to a temp NAME on the device ONLY IF tmpfs; else run via
# `python -` stdin where possible. i38_waitgone needs i38_measure importable -> in
# pipe-only mode we inline both: send measure first as module via PYTHONPATH trick is
# impossible without writes -> therefore: tmpfs REQUIRED for waitgone; if /tmp is not
# tmpfs, waitgone is replaced by an equivalent stdin-safe single-file variant.
# [FILL after item 3 dry-run: exact mechanism proven in chroot]
if [ "$TMPFS" = yes ]; then
  STAGE=/tmp/m2-tools-$$
  $SSH "mkdir -p $STAGE" || fail "stage-mkdir"
  for t in xwdump.py i38_measure.py i38_waitgone.py; do
    $SSH "cat > $STAGE/$t" < "$TOOLS_DIR/$t" || fail "stage-$t"
  done
else
  STAGE=""  # stdin-pipe mode [FILL]
fi

echo "== [2] window dump (stock python + stock libX11)"
if [ -n "$STAGE" ]; then
  $SSH "python $STAGE/xwdump.py" > "$SHOTS/windump.txt" || fail "xwdump"
else
  $SSH 'python -' < "$TOOLS_DIR/xwdump.py" > "$SHOTS/windump.txt" || fail "xwdump-pipe"
fi
cat "$SHOTS/windump.txt"

echo "== [3] wait-gone baseline (should be GONE pre-launch)"
# [FILL: exact invocation proven in item 3]

echo "== [4] launch + measure (5a/5b)"
# i38_measure.py <bundle> <ix> <iy> <shot-path-on-device-or-stdout> [timeout] [poll]
# In pipe/tmpfs mode the shot goes to the device tmpfs then is cat'd back and deleted;
# in stdin-pipe mode shots come back on stdout via the capture fallback [FILL item 4].
# [FILL: exact invocation + shot handling proven in item 3/4 dry-run]

echo "== [5] cleanup (device side)"
[ -n "$STAGE" ] && $SSH "rm -rf $STAGE /tmp/m2-shot-*" && echo "device cleaned"

echo "=M2-RUN-DONE dev=$DEV bundle=$BUNDLE"