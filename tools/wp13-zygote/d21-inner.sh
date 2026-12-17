#!/bin/bash
# D21 proof harness — INNER (runs inside dbus-run-session on smarty).
# Env from the outer: O T Q RUN EV D BUNDLE.
#
# Proves, on the v02chat target tree under qemu-i386 against Xvfb:
#   1. the zygote preloads (GI+sugar3) and audits itself X-connection-free,
#   2. Calculate opens from a fork of the zygote (window appears; child's
#      PPID == zygote PID),
#   3. a SECOND launch from the SAME zygote also opens (per-fork freshness —
#      launch 1's X+bus connections never leak into launch 2),
#   4. with the zygote killed, the launcher falls back to a normal launch
#      and Calculate opens that way too.
# No timings are recorded (D21: timings come from the card).
set -u

export DISPLAY=":$D"
export XDG_DATA_DIRS="$T/usr/share"
export GI_TYPELIB_PATH="$T/usr/lib/girepository-1.0"
export GDK_BACKEND=x11
export GDK_GL=disable
export NO_AT_BRIDGE=1
export HOME="$RUN/home"
export SUGAR_HOME="$RUN/sugar-home"
export SUGAR_PROFILE=default
SOCK="$RUN/zygote-$$.sock"
PY="$T/usr/bin/python3"
QEMU="$Q -cpu pentium2 -L $T"
BUNDLE="$BUNDLE"

RESULTS=""
record() { RESULTS="$RESULTS $1=$2"; echo "MARKER: $1=$2"; }

win_ids() {
    xwininfo -root -tree -display "$DISPLAY" 2>/dev/null \
        | grep -oE '0x[0-9a-f]+' | sort -u
}

# wait_new_window <before_ids_file> <timeout_s> <label>
wait_new_window() {
    local before=$1 timeout=$2 label=$3
    local end=$((SECONDS + timeout))
    while [ $SECONDS -lt $end ]; do
        xwininfo -root -tree -display "$DISPLAY" > "$EV/win-$label.txt" 2>/dev/null
        grep -oE '0x[0-9a-f]+' "$EV/win-$label.txt" | sort -u > "$EV/win-$label.ids"
        local newids
        newids=$(comm -13 "$before" "$EV/win-$label.ids")
        if [ -n "$newids" ]; then
            echo "$newids" > "$EV/win-$label.new"
            grep -i 'calculate' "$EV/win-$label.txt" > "$EV/win-$label.named" 2>/dev/null
            return 0
        fi
        sleep 2
    done
    return 1
}

# do_launch <n> <activity_id> <logpath>  — prints launcher output, returns rc
do_launch() {
    local n=$1 aid=$2 logpath=$3
    local bid=org.laptop.Calculate
    local fbcmd="$QEMU $PY $T/usr/bin/sugar-activity3 -b $bid -a $aid calculate.Calculate -s"
    $QEMU "$PY" "$RUN/zygote-launch.py" \
        --socket "$SOCK" --bundle-dir "$BUNDLE" --bundle-id "$bid" \
        --module calculate --class Calculate \
        --single-process --activity-id "$aid" \
        --log-path "$logpath" --timeout 20 \
        --fallback-cmd "$fbcmd" \
        2>&1 | tee "$EV/launch$n.log"
    return "${PIPESTATUS[0]}"
}

pid_from_marker() { sed -n 's/.*pid[= ]\([0-9][0-9]*\).*/\1/p' "$1" | head -1; }

# Activity ids become D-Bus object path segments (/org/laptop/Activity/<id>)
# and the shell's create_activity_id() is hex — keep ours hex too (no '-').
mk_aid() { echo "$1-$$-$RANDOM-$RANDOM" | sha1sum | cut -c1-12; }

echo "=== D21 inner proof start: $(date -u +%FT%TZ) display=$DISPLAY"
echo "dbus: ${DBUS_SESSION_BUS_ADDRESS:-ABSENT}"
[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] || { echo "FATAL: no session bus"; exit 4; }

# ---------- 0. DataStore stub (desk fixture) ----------
# On an XO the jarabe shell owns org.laptop.sugar.DataStore; the proof bus
# has no shell. Without a stub the activity constructor dies at
# _initialize_journal_object (see the D21 report). K8 on the card uses the
# real service — this is a desk-only fixture.
echo "--- step 0: start DataStore stub"
$QEMU "$PY" "$RUN/d21-datastore-stub.py" > "$EV/stub.log" 2>&1 &
STUBPID=$!
stub_ready=0
for _ in $(seq 1 60); do
    if grep -q "STUB-READY" "$EV/stub.log" 2>/dev/null; then stub_ready=1; break; fi
    if ! kill -0 "$STUBPID" 2>/dev/null; then break; fi
    sleep 1
done
if [ "$stub_ready" != 1 ]; then
    echo "STUB-FAIL: never reached STUB-READY (stub.log follows)"
    cat "$EV/stub.log" 2>/dev/null
    kill "$STUBPID" 2>/dev/null
    echo "PROOF: STUB-START=FAIL"
    exit 1
fi
record STUB-START PASS

# ---------- 1. zygote ----------
echo "--- step 1: start zygote (preload GI+sugar3 under qemu-i386)"
$QEMU "$PY" "$RUN/zygote.py" --socket "$SOCK" --log "$EV/zygote.log" &
ZPID=$!
ready=0
for _ in $(seq 1 360); do
    if grep -q "LISTENING" "$EV/zygote.log" 2>/dev/null && [ -S "$SOCK" ]; then
        ready=1; break
    fi
    if ! kill -0 "$ZPID" 2>/dev/null; then break; fi
    sleep 1
done
if [ "$ready" != 1 ]; then
    echo "ZYGOTE-FAIL: never reached LISTENING (zygote.log follows)"
    tail -30 "$EV/zygote.log" 2>/dev/null
    record ZYGOTE-START FAIL
    kill "$ZPID" 2>/dev/null
    echo "PROOF:$RESULTS"
    exit 1
fi
record ZYGOTE-START PASS
grep -E "^\\[zygote\\] (PRELOAD-COMPLETE|AUDIT)" "$EV/zygote.log" | tee "$EV/zygote-audit.txt"
if grep -q "AUDIT-FAIL" "$EV/zygote.log"; then
    echo "HAZARD-FAIL: preload leaked an X connection — stopping (A-49 rule)"
    record AUDIT FAIL
    record ZYGOTE-LAUNCH-1 SKIP
    record ZYGOTE-LAUNCH-2 SKIP
    record PER-FORK-FRESH SKIP
    record FALLBACK SKIP
    kill "$ZPID" 2>/dev/null
    echo "PROOF:$RESULTS"
    exit 2
fi
record AUDIT PASS

# ---------- 2. launch 1 via zygote ----------
echo "--- step 2: launch Calculate #1 via zygote"
AID1=$(mk_aid d21a1)
win_ids > "$EV/win-before1.ids"
do_launch 1 "$AID1" "$EV/child1.log"
LRC=$?
if grep -q "^ZYGOTE: launched" "$EV/launch1.log"; then
    record ZYGOTE-LAUNCH-1 PASS
    CPID1=$(pid_from_marker "$EV/launch1.log")
    echo "child1 pid=$CPID1 (zygote pid=$ZPID)"
    ps -eo pid,ppid,etimes,args | grep -E "sugar-activity3|zygote" | grep -v grep > "$EV/ps1.txt"
    if wait_new_window "$EV/win-before1.ids" 300 "1"; then
        record WINDOW-1 PASS
        cat "$EV/win-before1.ids" >/dev/null  # (files kept as evidence)
    else
        record WINDOW-1 FAIL
    fi
    # lineage: the Calculate child must be a direct fork of the zygote
    if [ -n "${CPID1:-}" ] && ps -o ppid= -p "$CPID1" 2>/dev/null | tr -d ' ' | grep -qx "$ZPID"; then
        record LINEAGE-1 PASS
    else
        record LINEAGE-1 "UNPROVEN(ppid check)"
        ps -o pid,ppid,args -p "$CPID1" >> "$EV/ps1.txt" 2>/dev/null
    fi
else
    record ZYGOTE-LAUNCH-1 FAIL
    record WINDOW-1 SKIP
    record LINEAGE-1 SKIP
fi

# ---------- 3. launch 2 from the SAME zygote ----------
echo "--- step 3: kill launch-1 child, then launch Calculate #2 from the SAME zygote"
if [ -n "${CPID1:-}" ]; then
    kill "$CPID1" 2>/dev/null
    end=$((SECONDS + 30))
    while kill -0 "$CPID1" 2>/dev/null && [ $SECONDS -lt $end ]; do sleep 1; done
fi
AID2=$(mk_aid d21a2)
win_ids > "$EV/win-before2.ids"
do_launch 2 "$AID2" "$EV/child2.log"
if grep -q "^ZYGOTE: launched" "$EV/launch2.log"; then
    record ZYGOTE-LAUNCH-2 PASS
    CPID2=$(pid_from_marker "$EV/launch2.log")
    ps -eo pid,ppid,etimes,args | grep -E "sugar-activity3|zygote" | grep -v grep > "$EV/ps2.txt"
    if wait_new_window "$EV/win-before2.ids" 300 "2"; then
        record WINDOW-2 PASS
        record PER-FORK-FRESH PASS
    else
        record WINDOW-2 FAIL
        record PER-FORK-FRESH FAIL
    fi
else
    record ZYGOTE-LAUNCH-2 FAIL
    record WINDOW-2 SKIP
    record PER-FORK-FRESH FAIL
fi

# ---------- 4. fallback: zygote dead ----------
echo "--- step 4: kill -9 the zygote, launch Calculate #3 (must fall back)"
kill -9 "$ZPID" 2>/dev/null
wait "$ZPID" 2>/dev/null
sleep 1
AID3=$(mk_aid d21a3)
win_ids > "$EV/win-before3.ids"
do_launch 3 "$AID3" "$EV/child3.log"
if grep -q "^ZYGOTE-MISS" "$EV/launch3.log" && grep -q "^FALLBACK: normal launch started" "$EV/launch3.log"; then
    record FALLBACK PASS
    CPID3=$(pid_from_marker "$EV/launch3.log")
    if wait_new_window "$EV/win-before3.ids" 300 "3"; then
        record WINDOW-3 PASS
    else
        record WINDOW-3 FAIL
    fi
else
    record FALLBACK FAIL
    record WINDOW-3 SKIP
fi

# ---------- cleanup (explicit PIDs only) ----------
for p in "${CPID1:-}" "${CPID2:-}" "${CPID3:-}" "${STUBPID:-}"; do
    [ -n "$p" ] && kill "$p" 2>/dev/null
done
sleep 2
for p in "${CPID1:-}" "${CPID2:-}" "${CPID3:-}" "${STUBPID:-}"; do
    [ -n "$p" ] && kill -9 "$p" 2>/dev/null
done

echo "=== D21 inner proof end: $(date -u +%FT%TZ)"
echo "PROOF:$RESULTS"
case "$RESULTS" in
    *"WINDOW-1=PASS"*"WINDOW-2=PASS"*"PER-FORK-FRESH=PASS"*"FALLBACK=PASS"*"WINDOW-3=PASS"*)
        echo "VERDICT: ALL-PASS"; exit 0 ;;
    *)
        echo "VERDICT: INCOMPLETE"; exit 1 ;;
esac
