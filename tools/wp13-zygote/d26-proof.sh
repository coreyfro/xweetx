#!/bin/bash
# D26 proof harness — OUTER (runs on smarty, host bash).
# Sets up Xvfb + a fresh D-Bus session, runs the proof body (d26-inner.sh)
# inside it, cleans up, and reports. Evidence lands in $EV.
#
# Usage: bash d26-proof.sh   (all paths derived below; override with env)
set -u

O="${O:-$HOME/Build/Apps/buildroot/output/xo1-v02chat}"
T="$O/target"
Q="$O/host/bin/qemu-i386"
SRC="${SRC:-$HOME/Build/Apps/xweetx/tools/wp13-zygote}"
RUN="${RUN:-$HOME/Build/Apps/scratch/d26-zygote}"
EV="$RUN/evidence-$(date +%Y%m%d-%H%M%S)"
ACTS_DIR="$T/usr/share/sugar/activities"

fail() { echo "PRECONDITION-FAIL: $*" >&2; exit 3; }
[ -x "$Q" ]                 || fail "no qemu-i386 at $Q"
[ -x "$T/usr/bin/python3" ] || fail "no target python3 at $T/usr/bin/python3"
[ -d "$ACTS_DIR" ]          || fail "no activities dir at $ACTS_DIR"
[ -f "$SRC/zygote.py" ]     || fail "no zygote.py at $SRC/zygote.py"
[ -f "$SRC/sugar-activity3" ] || fail "no client at $SRC/sugar-activity3"
[ -f "$SRC/d21-datastore-stub.py" ] || fail "no stub at $SRC/d21-datastore-stub.py"
[ -f "$SRC/d26-inner.sh" ]  || fail "no d26-inner.sh at $SRC/d26-inner.sh"
command -v Xvfb >/dev/null || fail "no Xvfb"
command -v dbus-run-session >/dev/null || fail "no dbus-run-session"
command -v xwininfo >/dev/null || fail "no xwininfo"
mkdir -p "$EV" "$RUN/home" "$RUN/sugar-home"

# Pick a free display (90-99) — never delete stale locks (cron-mode rule).
D=""
for n in 97 96 95 94 93 92 91 90 99 98; do
    if [ ! -e "/tmp/.X${n}-lock" ] && [ ! -e "/tmp/.X11-unix/X${n}" ]; then
        D=$n; break
    fi
done
[ -n "$D" ] || fail "no free display in 90-99"

echo "=== D26 proof: display :$D, evidence $EV"
Xvfb ":$D" -screen 0 1024x600x24 -nolisten tcp > "$EV/xvfb.log" 2>&1 &
XVFB_PID=$!
up=0
for _ in $(seq 1 40); do
    if [ -S "/tmp/.X11-unix/X${D}" ] && xwininfo -root -display ":$D" >/dev/null 2>&1; then
        up=1; break
    fi
    sleep 0.5
done
if [ "$up" != 1 ]; then
    echo "XVFB-FAIL: display :$D never came up" >&2
    kill "$XVFB_PID" 2>/dev/null
    exit 3
fi
echo "XVFB: up on :$D (pid $XVFB_PID)"

export O T Q SRC RUN EV
export D
dbus-run-session -- bash "$SRC/d26-inner.sh" > "$EV/proof.log" 2>&1
RC=$?

kill "$XVFB_PID" 2>/dev/null
wait "$XVFB_PID" 2>/dev/null

echo "=== proof rc=$RC; summary:"
grep -E "^PROOF:|^MARKER|VERDICT" "$EV/proof.log" 2>/dev/null | tail -60
echo "=== evidence: $EV"
exit $RC