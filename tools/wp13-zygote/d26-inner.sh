#!/bin/bash
# D26 proof harness — INNER (runs inside dbus-run-session on smarty).
# Env from the outer: O T Q SRC RUN EV D + CLIENT_BIN SHIM_DIR.
#
# Proves, on the v02chat target tree under qemu-i386 against Xvfb, THROUGH
# THE REAL sugar-activity3 ENTRY POINT — the C client (N67/A-267: the client
# moved from Python to C; the outer harness compiles
# tools/wp13-zygote/sugar-activity3.c with the image toolchain and passes the
# binary as CLIENT_BIN; its miss path execs the sugar-activity3.py wrapper,
# the byte copy of the Python client the original D26 proved):
#   1. the zygote (v0.3) preloads, audits itself X-connection-free, LISTENs;
#   2. for ALL NINE shipped activities: a launch via client->zygote opens a
#      window (zygote-hit marker + child lineage PPID==zygote), and the
#      child's resident memory is recorded at window-visible time;
#   3. Stop: SIGTERM to the CLIENT pid (the shell's os.kill(pid, SIGTERM)
#      pattern — jarabe/view/palettes.py) is forwarded to the child, and the
#      client terminates with the child's terminating signal (wait rc 143),
#      exactly as activityfactory._child_watch_cb expects; windows disappear;
#   4. Resume: relaunch with the SAME activity id (the shell's resume path
#      re-runs get_command() with the existing handle) opens a window again;
#   5. Fallback: with the zygote killed, the client execs the wrapper and
#      falls back to the stock in-process launch and the activity opens
#      anyway (the wrapper's python3 is reached through $SHIM_DIR — under
#      qemu-user the host kernel cannot exec i386 binaries; in the image the
#      kernel's binfmt_script execs /usr/bin/python3 directly).
# Per-launch env reproduces activityfactory.get_environment(); per-launch
# command line reproduces get_command() (exec line from activity/info + -b +
# -a); cwd = bundle dir; stdin /dev/null; stdout/stderr = the launch log —
# the factory's Popen parameters, verbatim.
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
export SUGAR_ZYGOTE_SOCKET="$SOCK"
PY="$T/usr/bin/python3"
QEMU="$Q -cpu pentium2 -L $T"
CLIENT="${CLIENT_BIN:-$RUN/bin/sugar-activity3}"
SHIM="${SHIM_DIR:-$RUN/shim}"
STUB="$SRC/d21-datastore-stub.py"
ZYGO="$SRC/zygote.py"
ACTS="Calculate Chat Maze Memorize Paint Read Terminal TurtleBlocks Write"
ACTS_DIR="$T/usr/share/sugar/activities"
WINDOW_WAIT="${WINDOW_WAIT:-240}"

RESULTS=""
record() { RESULTS="$RESULTS $1=$2"; echo "MARKER: $1=$2"; }
ts() { date -u +%FT%TZ; }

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
            return 0
        fi
        sleep 2
    done
    return 1
}

# vmrss <pid> — resident KB of a host-visible process (qemu-i386 included).
vmrss() { awk '/^VmRSS:/{print $2}' "/proc/$1/status" 2>/dev/null || echo "?"; }

# launch <name> <aid> <logpath> [extrapath] — reproduces
# activityfactory._create_activity: cwd=bundle, stdin=/dev/null,
# stdout/stderr=log, env=get_environment(), command = exec-line args +
# -b <bundle_id> -a <activity_id>. The client is the compiled C binary,
# exec'd directly under qemu (no interpreter). On a zygote miss it execs
# the sugar-activity3.py wrapper next to itself; [extrapath] is prepended
# to PATH for that case so the wrapper's "#!/usr/bin/env python3" reaches
# the shim python3 (see d26-proof.sh) instead of the host python.
# Sets LAUNCH_PID (the CLIENT pid — the pid the shell would watch).
LAUNCH_PID=""
launch() {
    local name=$1 aid=$2 logpath=$3 extrapath=${4:-}
    local bundle="$ACTS_DIR/$name.activity"
    local info="$bundle/activity/activity.info"
    local bid exec_line args aroot
    bid=$(sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' "$info" | head -1)
    exec_line=$(sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' "$info" | head -1)
    args=$(printf '%s' "$exec_line" | sed 's/^sugar-activity3[[:space:]]*//')
    aroot="$SUGAR_HOME/$SUGAR_PROFILE/$bid"
    mkdir -p "$aroot/instance" "$aroot/data" "$aroot/tmp"
    (
        cd "$bundle" || exit 9
        export SUGAR_BUNDLE_PATH="$bundle"
        export SUGAR_BUNDLE_ID="$bid"
        export SUGAR_ACTIVITY_ROOT="$aroot"
        export PATH="$bundle/bin:$PATH"
        if [ -n "$extrapath" ]; then
            export PATH="$extrapath:$PATH"
        fi
        exec $QEMU "$CLIENT" $args -b "$bid" -a "$aid"
    ) < /dev/null >> "$logpath" 2>&1 &
    LAUNCH_PID=$!
}

# stop_client <pid> <timeout_s> — SIGTERM like the shell; sets STOP_RC.
STOP_RC=""
stop_client() {
    local pid=$1 timeout=$2
    STOP_RC=""
    kill -TERM "$pid" 2>/dev/null
    local end=$((SECONDS + timeout))
    while kill -0 "$pid" 2>/dev/null && [ $SECONDS -lt $end ]; do
        sleep 1
    done
    if kill -0 "$pid" 2>/dev/null; then
        return 1  # still alive
    fi
    wait "$pid" 2>/dev/null
    STOP_RC=$?
    return 0
}

# child_of_zygote <pid> — 0 when PPID == zygote pid.
child_of_zygote() {
    local ppid
    ppid=$(ps -o ppid= -p "$1" 2>/dev/null | tr -d ' ')
    [ "$ppid" = "$ZPID" ]
}

pid_from_marker() {
    sed -n 's/.*zygote hit, child pid \([0-9][0-9]*\).*/\1/p' "$1" | head -1
}

# windows_gone <label> — 0 when every window id seen for <label> is gone.
windows_gone() {
    local label=$1 id gone=1
    [ -f "$EV/win-$label.new" ] || return 1
    xwininfo -root -tree -display "$DISPLAY" > "$EV/win-$label-after.txt" 2>/dev/null
    while read -r id; do
        [ -n "$id" ] || continue
        if grep -q -- "$id" "$EV/win-$label-after.txt" 2>/dev/null; then
            gone=0
        fi
    done < "$EV/win-$label.new"
    # gone=1 means ALL ids vanished -> success is exit status 0 (the shell
    # convention); returning $gone directly inverted the verdict (D26 run 1
    # recorded nine false WGONE=FAILs while the after-snapshots showed the
    # windows gone).
    return $((1 - gone))
}

mk_aid() { echo "$1-$$-$RANDOM-$RANDOM" | sha1sum | cut -c1-12; }

echo "=== D26 inner proof start: $(ts) display=$DISPLAY"
echo "dbus: ${DBUS_SESSION_BUS_ADDRESS:-ABSENT}"
[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] || { echo "FATAL: no session bus"; exit 4; }

# ---------- 0. DataStore + AccountManager stub (desk fixture) ----------
# On an XO the jarabe shell owns org.laptop.sugar.DataStore and
# mission-control owns the Telepathy AccountManager. The proof bus has
# neither; without the stub the activity constructor dies (D21 report §4.4).
# Desk-only fixture — K8 on the card uses the real services.
echo "--- step 0 ($(ts)): start stub"
$QEMU "$PY" "$STUB" > "$EV/stub.log" 2>&1 &
STUBPID=$!
stub_ready=0
for _ in $(seq 1 60); do
    if grep -q "STUB-READY" "$EV/stub.log" 2>/dev/null; then stub_ready=1; break; fi
    if ! kill -0 "$STUBPID" 2>/dev/null; then break; fi
    sleep 1
done
if [ "$stub_ready" != 1 ]; then
    echo "STUB-FAIL: never reached STUB-READY"
    cat "$EV/stub.log" 2>/dev/null
    kill "$STUBPID" 2>/dev/null
    echo "PROOF: STUB-START=FAIL"
    exit 1
fi
record STUB-START PASS

# ---------- 1. zygote ----------
# SUGAR_ZYGOTE_NO_GTK=1 ("set by our own re-exec, or by hand" -- zygote.py
# line 107): start the zygote in the state its own GTK-preload cleanliness
# check converges to. Under qemu-user /proc is pass-through, so a bare
# python3 already reports 2 threads in /proc/self/task (measured) and the
# check trips every time; its _restart then os.execve's sys.executable --
# an i386 ELF the host kernel cannot exec (ENOENT: the PT_INTERP loader
# /lib/ld-musl-i386.so.1 is absent from the host; no binfmt_misc i386
# entry; no sudo on smarty). NO_GTK=1 skips GTK preload and the check:
# the preload state is the same one the restart produces (same stdlib +
# sugar3.activity.activityinstance import, no GTK), so children import GTK
# themselves exactly as they did in the original 2026-12-16 proof (zygote
# 0.2, no GTK preload at all). The restart path itself is native-hardware
# only; the D100 VM rehearsal ran zygote 0.3 on a real i586 guest kernel.
echo "--- step 1 ($(ts)): start zygote v0.3 (preload sugar3 under qemu-i386, NO_GTK by hand)"
SUGAR_ZYGOTE_NO_GTK=1 $QEMU "$PY" "$ZYGO" --socket "$SOCK" --log "$EV/zygote.log" &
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
    echo "ZYGOTE-FAIL: never reached LISTENING"
    tail -30 "$EV/zygote.log" 2>/dev/null
    record ZYGOTE-START FAIL
    kill "$ZPID" 2>/dev/null
    echo "PROOF:$RESULTS"
    exit 1
fi
record ZYGOTE-START PASS
grep -E "^\[zygote\] (PRELOAD-COMPLETE|AUDIT|LISTENING)" "$EV/zygote.log" \
    | tee "$EV/zygote-audit.txt"
if grep -q "AUDIT-FAIL" "$EV/zygote.log"; then
    echo "HAZARD-FAIL: preload leaked an X connection — stopping (A-49 rule)"
    record AUDIT FAIL
    kill "$ZPID" 2>/dev/null
    echo "PROOF:$RESULTS"
    exit 2
fi
record AUDIT PASS
ZYGO_RSS_PRE=$(vmrss "$ZPID")
record ZYGOTE-RSS-PRE-KB "$ZYGO_RSS_PRE"
echo "zygote pid=$ZPID rss=${ZYGO_RSS_PRE}KB"

# ---------- 2. nine activities: launch -> window -> stop -> resume ----------
for ACT in $ACTS; do
    echo "--- activity $ACT ($(ts))"
    AID=$(mk_aid "d26$ACT")
    LOG="$EV/$ACT-launch.log"
    RLOG="$EV/$ACT-resume.log"
    : > "$LOG"; : > "$RLOG"

    win_ids > "$EV/win-$ACT-pre.ids"
    launch "$ACT" "$AID" "$LOG"
    CPID=$LAUNCH_PID

    # a) zygote hit + child pid (client marker in the launch log)
    hit=0
    for _ in $(seq 1 30); do
        if grep -q "zygote hit" "$LOG" 2>/dev/null; then hit=1; break; fi
        if grep -q "zygote miss" "$LOG" 2>/dev/null; then break; fi
        if ! kill -0 "$CPID" 2>/dev/null; then break; fi
        sleep 1
    done
    CHILD=$(pid_from_marker "$LOG")
    if [ "$hit" = 1 ] && [ -n "$CHILD" ]; then
        record "$ACT-HIT" PASS
        if child_of_zygote "$CHILD"; then
            record "$ACT-LINEAGE" PASS
        else
            record "$ACT-LINEAGE" FAIL
            ps -o pid,ppid,args -p "$CHILD" >> "$EV/$ACT-ps.txt" 2>/dev/null
        fi
    else
        record "$ACT-HIT" FAIL
        record "$ACT-LINEAGE" SKIP
        tail -20 "$LOG"
    fi

    # b) window opens
    if wait_new_window "$EV/win-$ACT-pre.ids" "$WINDOW_WAIT" "$ACT"; then
        record "$ACT-WINDOW" PASS
        record "$ACT-RSS-KB" "$(vmrss "$CHILD")"
        echo "$ACT child rss at window: $(vmrss "$CHILD") KB; zygote rss: $(vmrss "$ZPID") KB"
    else
        record "$ACT-WINDOW" FAIL
        record "$ACT-RSS-KB" "?"
        tail -30 "$LOG"
    fi

    # c) Stop: SIGTERM to the CLIENT pid (the shell's pattern); the client
    #    must die of the child's signal (rc 143 = 128+SIGTERM) and the
    #    windows must disappear.
    if stop_client "$CPID" 60; then
        if [ "$STOP_RC" = 143 ]; then
            record "$ACT-STOP" "PASS(rc=143)"
        else
            record "$ACT-STOP" "FAIL(rc=$STOP_RC)"
        fi
    else
        record "$ACT-STOP" "FAIL(timeout)"
        kill -9 "$CPID" 2>/dev/null
    fi
    if [ -n "$CHILD" ] && kill -0 "$CHILD" 2>/dev/null; then
        sleep 2
        kill -9 "$CHILD" 2>/dev/null   # belt-and-braces; SIGTERM should have got it
    fi
    if windows_gone "$ACT"; then
        record "$ACT-WGONE" PASS
    else
        record "$ACT-WGONE" FAIL
    fi

    # d) Resume: relaunch with the SAME activity id (the shell re-runs
    #    get_command() with the existing handle); window must open again.
    AID_R="$AID"
    win_ids > "$EV/win-$ACT-resume-pre.ids"
    launch "$ACT" "$AID_R" "$RLOG"
    RCPID=$LAUNCH_PID
    # Same bounded retry as the first-launch marker check: the client takes a
    # few seconds to start under qemu-i386, and an immediate grep raced the
    # marker write (D26 run 1 recorded nine false RESUME-HIT=no-marker FAILs
    # while the resume logs did carry the hit line).
    rhit=0
    for _ in $(seq 1 30); do
        if grep -q "zygote hit" "$RLOG" 2>/dev/null; then rhit=1; break; fi
        if grep -q "zygote miss" "$RLOG" 2>/dev/null; then break; fi
        if ! kill -0 "$RCPID" 2>/dev/null; then break; fi
        sleep 1
    done
    if [ "$rhit" = 1 ]; then
        record "$ACT-RESUME-HIT" PASS
    else
        record "$ACT-RESUME-HIT" "FAIL($(grep -m1 -o 'zygote miss[^)]*' "$RLOG" 2>/dev/null || echo no-marker))"
    fi
    if wait_new_window "$EV/win-$ACT-resume-pre.ids" "$WINDOW_WAIT" "$ACT-resume"; then
        record "$ACT-RESUME" PASS
    else
        record "$ACT-RESUME" FAIL
        tail -30 "$RLOG"
    fi
    # cleanup: stop the resumed instance too
    if stop_client "$RCPID" 60; then
        echo "$ACT resume stopped rc=$STOP_RC"
    else
        kill -9 "$RCPID" 2>/dev/null
        echo "$ACT resume stop TIMED OUT"
    fi
    sleep 2
done

ZYGO_RSS_POST=$(vmrss "$ZPID")
record ZYGOTE-RSS-POST-KB "$ZYGO_RSS_POST"
echo "zygote rss after nine activities: ${ZYGO_RSS_POST} KB (pre: ${ZYGO_RSS_PRE} KB)"

# ---------- 3. fallback: zygote killed -> client falls back in-process ----------
echo "--- step 3 ($(ts)): kill -9 zygote, launch Terminal via the client"
kill -9 "$ZPID" 2>/dev/null
wait "$ZPID" 2>/dev/null
sleep 1
AIDF=$(mk_aid d26fb)
win_ids > "$EV/win-fb-pre.ids"
# The C client misses (zygote dead) and execs the sugar-activity3.py wrapper
# next to itself; the wrapper's shebang python3 is reached through $SHIM (see
# d26-proof.sh — the host kernel cannot exec i386 binaries under qemu-user).
launch Terminal "$AIDF" "$EV/fallback-launch.log" "$SHIM"
FCPID=$LAUNCH_PID
fb=0
for _ in $(seq 1 30); do
    if grep -q "zygote miss" "$EV/fallback-launch.log" 2>/dev/null; then fb=1; break; fi
    if ! kill -0 "$FCPID" 2>/dev/null; then break; fi
    sleep 1
done
if [ "$fb" = 1 ]; then
    record FALLBACK PASS
    grep -m1 "zygote miss" "$EV/fallback-launch.log"
else
    record FALLBACK FAIL
    tail -20 "$EV/fallback-launch.log"
fi
if wait_new_window "$EV/win-fb-pre.ids" 300 "fb"; then
    record FALLBACK-WINDOW PASS
else
    record FALLBACK-WINDOW FAIL
    tail -30 "$EV/fallback-launch.log"
fi
stop_client "$FCPID" 60 || kill -9 "$FCPID" 2>/dev/null

# ---------- cleanup (explicit PIDs only) ----------
kill "$STUBPID" 2>/dev/null
sleep 1
kill -9 "$STUBPID" 2>/dev/null
ps -eo pid,ppid,etimes,args | grep -E "sugar-activity3|zygote" | grep -v grep \
    > "$EV/ps-final.txt" 2>/dev/null

echo "=== D26 inner proof end: $(ts)"
echo "PROOF:$RESULTS"
FAILS=$(printf '%s' "$RESULTS" | tr ' ' '\n' | grep -E '=(FAIL|SKIP)' | wc -l)
if [ "$FAILS" = 0 ]; then
    echo "VERDICT: ALL-PASS"
    exit 0
else
    echo "VERDICT: INCOMPLETE ($FAILS failing/skipped markers)"
    exit 1
fi