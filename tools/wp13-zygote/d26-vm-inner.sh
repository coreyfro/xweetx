#!/bin/sh
# d26-vm-inner.sh -- D26 nine-activity proof body, INSIDE the guest (A-367 §2).
# Runs as the session user (olpc) on a REAL i586 guest kernel with the
# captured Sugar session env: the client under test is the compiled C binary
# injected by the outer harness (sha recorded + enforced), the server is the
# frozen zygote.py 0.3 (sha recorded, untouched), the activities are the
# image's own. The D26 contract (d26-zygote-proof-2026-12-16.md), venue-corrected:
#
#   - the zygote preloads (GTK included), audits itself X-connection-free and
#     LISTENs -- on a real kernel the 0.3 audit passes (D100 rehearsal:
#     threads=1, no deadlock); no SUGAR_ZYGOTE_NO_GTK, this is the shipping
#     configuration;
#   - for ALL NINE activities: launch client -> zygote (HIT + child pid),
#     child lineage PPID == zygote pid, a window opens (WINDOW), child RSS
#     recorded at window time;
#   - Stop: SIGTERM to the CLIENT pid; the client dies with the child's
#     signal (rc=143 every time, what _child_watch_cb expects); windows gone
#     (WGONE);
#   - Resume: the same activity id relaunches through the zygote
#     (RESUME-HIT + RESUME), then stops;
#   - Fallback: zygote killed with -9 -> the client logs "zygote miss" and
#     execve's the sugar-activity3.py wrapper next to itself (native
#     binfmt_script -- the image's own path, no shim); the activity launches
#     in-process (FALLBACK + FALLBACK-WINDOW).
#
# WINDOW/WGONE diff the window-id tree snapshots (d26-wincheck.py ids)
# before/after each launch, the same contract the 2026-12-16 proof used with
# xwininfo; full tree dumps with the Sugar window properties go to the
# evidence beside each (the _SUGAR_ACTIVITY_ID reads are evidence, not the
# marker source). No desk stub: the running jarabe session owns DataStore.
#
# Env expected: D26_DIR (staging, def /tmp/d26), D26_EV (evidence dir),
#   D26_SESS_ENV (session.env path), D26_CLIENT (binary path),
#   D26_ACTS (activity list), D26_WINDOW_WAIT (seconds, def 120).
# Output: stdout = the proof log (MARKER/PROOF/VERDICT lines). POSIX sh only
# (the guest's /bin/sh may be dash or busybox ash).
set -u

D="${D26_DIR:-/tmp/d26}"
EV="${D26_EV:-$D/ev}"
SESS_ENV="${D26_SESS_ENV:-$D/session.env}"
CLIENT="${D26_CLIENT:-$D/sugar-activity3}"
ACTS="${D26_ACTS:-Calculate Chat Maze Memorize Paint Read Terminal TurtleBlocks Write}"
WINDOW_WAIT="${D26_WINDOW_WAIT:-120}"
ZYGO="$D/zygote.py"
WINCHECK="$D/d26-wincheck.py"
SOCK="$D/zygote.sock"
PY=python3

mkdir -p "$EV"
echo "=== D26 VM inner proof start: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"

# --- session env ----------------------------------------------------------
if [ ! -f "$SESS_ENV" ]; then
    echo "FATAL: no $SESS_ENV"; exit 4
fi
# shellcheck disable=SC1090
set -a; . "$SESS_ENV"; set +a
[ -n "${DISPLAY:-}" ] || { echo "FATAL: session env has no DISPLAY"; exit 4; }
echo "DISPLAY=$DISPLAY dbus=${DBUS_SESSION_BUS_ADDRESS:-ABSENT} user=$(id -un)"
export SUGAR_ZYGOTE_SOCKET="$SOCK"
unset SUGAR_ZYGOTE_DISABLE 2>/dev/null || true

# --- preconditions --------------------------------------------------------
[ -x "$CLIENT" ] || { echo "FATAL: client not executable: $CLIENT"; exit 3; }
[ -f "$ZYGO" ]   || { echo "FATAL: no $ZYGO"; exit 3; }
[ -f "$WINCHECK" ] || { echo "FATAL: no $WINCHECK"; exit 3; }
[ -f "$D/sugar-activity3.py" ] || { echo "FATAL: no wrapper $D/sugar-activity3.py"; exit 3; }
command -v "$PY" >/dev/null 2>&1 || { echo "FATAL: no python3 in guest"; exit 3; }

MISSING=""
for A in $ACTS; do
    [ -d "/usr/share/sugar/activities/$A.activity" ] || MISSING="$MISSING $A"
done
[ -z "$MISSING" ] || echo "NOTE: activity dirs missing in this image:$MISSING"

# --- helpers --------------------------------------------------------------
RESULTS=""
record() { RESULTS="$RESULTS $1=$2"; echo "MARKER: $1=$2"; }
ts() { date -u '+%Y-%m-%dT%H:%M:%SZ'; }
vmrss() { awk '/^VmRSS:/{print $2}' "/proc/$1/status" 2>/dev/null || echo "?"; }
ppid_of() { sed 's/.*)//' "/proc/$1/stat" 2>/dev/null | awk '{print $2}'; }
mk_aid() { head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n' | cut -c1-12; }
alive() { [ -d "/proc/$1" ]; }
win_ids() { "$PY" "$WINCHECK" ids 2>/dev/null | sort -u; }
win_tree() { "$PY" "$WINCHECK" tree > "$EV/win-$1-tree.txt" 2>/dev/null || true; }

# wait_new_window <before_ids_file> <timeout_s> <label>
#   0 when a window id appears that was not in the baseline (the 2026-12-16
#   contract), 1 on timeout. Tree dumps go to the evidence every poll.
wait_new_window() {
    before=$1; timeout=$2; label=$3
    end=$(( $(date +%s) + timeout ))
    while :; do
        win_tree "$label"
        win_ids > "$EV/win-$label.ids"
        if [ -s "$before" ]; then
            grep -v -x -F -f "$before" "$EV/win-$label.ids" > "$EV/win-$label.new" 2>/dev/null || true
        else
            cat "$EV/win-$label.ids" > "$EV/win-$label.new"
        fi
        if [ -s "$EV/win-$label.new" ]; then
            echo "$label window ids: $(tr '\n' ' ' < "$EV/win-$label.new")"
            return 0
        fi
        [ "$(date +%s)" -lt "$end" ] || return 1
        sleep 2
    done
}

# windows_gone <label> -- 0 when every id recorded in win-<label>.new is gone
windows_gone() {
    label=$1; gone=1
    [ -f "$EV/win-$label.new" ] || return 1
    win_tree "$label-after"
    win_ids > "$EV/win-$label-after.ids"
    for id in $(cat "$EV/win-$label.new"); do
        if grep -q -x -- "$id" "$EV/win-$label-after.ids" 2>/dev/null; then
            gone=0
        fi
    done
    return $(( 1 - gone ))
}

LAUNCH_PID=""
# launch <activity> <aid> <logfile> -- the factory's Popen parameters, verbatim
# (cwd = bundle dir, argv = exec line from activity.info + -b + -a, stdin
# /dev/null, stdout/stderr = the launch log; per-launch env as in
# activityfactory.get_environment()).
launch() {
    name=$1; aid=$2; logpath=$3
    bundle="/usr/share/sugar/activities/$name.activity"
    info="$bundle/activity/activity.info"
    bid=$(sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' "$info" | head -1 | tr -d '\r')
    exec_line=$(sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' "$info" | head -1 | tr -d '\r')
    args=$(printf '%s' "$exec_line" | sed 's/^sugar-activity3[[:space:]]*//')
    aroot="$D/aroot/$name"
    mkdir -p "$aroot/instance" "$aroot/data" "$aroot/tmp"
    (
        cd "$bundle" || exit 9
        SUGAR_BUNDLE_PATH="$bundle"
        SUGAR_BUNDLE_ID="$bid"
        SUGAR_ACTIVITY_ROOT="$aroot"
        PATH="$bundle/bin:$PATH"
        export SUGAR_BUNDLE_PATH SUGAR_BUNDLE_ID SUGAR_ACTIVITY_ROOT PATH
        exec "$CLIENT" $args -b "$bid" -a "$aid"
    ) < /dev/null >> "$logpath" 2>&1 &
    LAUNCH_PID=$!
}

# stop_client <pid> <timeout_s> -- SIGTERM like jarabe's stop (palettes.py:
# os.kill(pid, SIGTERM)); a watchdog kills -9 if the client never dies.
# Sets STOP_RC to the client's wait status (143 = died of SIGTERM).
STOP_RC=""
stop_client() {
    pid=$1; timeout=${2:-60}
    STOP_RC=""
    ( sleep "$timeout"; kill -9 "$pid" 2>/dev/null ) &
    wd=$!
    kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    STOP_RC=$?
    kill "$wd" 2>/dev/null
    wait "$wd" 2>/dev/null
}

# wait_hit <logfile> <client_pid> <timeout_s> -- 0 on "zygote hit" (+CHILD),
# 1 on "zygote miss" or client death. CHILD set on hit.
CHILD=""
wait_hit() {
    logpath=$1; cpid=$2; timeout=$3
    CHILD=""
    end=$(( $(date +%s) + timeout ))
    while :; do
        if grep -q "zygote hit" "$logpath" 2>/dev/null; then
            CHILD=$(sed -n 's/.*zygote hit, child pid \([0-9][0-9]*\).*/\1/p' "$logpath" | head -1)
            [ -n "$CHILD" ] && return 0
            return 1
        fi
        grep -q "zygote miss" "$logpath" 2>/dev/null && return 1
        alive "$cpid" || return 1
        [ "$(date +%s)" -lt "$end" ] || return 1
        sleep 1
    done
}

# --- step 1: the zygote (frozen 0.3, full preload, self-audit) ------------
echo "--- step 1 ($(ts)): start zygote 0.3 (real kernel, GTK preload, audit)"
rm -f "$SOCK" "$EV/zygote.log"
nohup "$PY" "$ZYGO" --socket "$SOCK" --log "$EV/zygote.log" </dev/null >/dev/null 2>&1 &
ZPID=$!
ready=0
i=0
while [ $i -lt 180 ]; do
    if grep -q LISTENING "$EV/zygote.log" 2>/dev/null && [ -S "$SOCK" ]; then
        ready=1; break
    fi
    alive "$ZPID" || break
    i=$(( i + 1 )); sleep 1
done
if [ "$ready" != 1 ]; then
    echo "FATAL: zygote never reached LISTENING"
    tail -20 "$EV/zygote.log" 2>/dev/null
    record ZYGOTE-START FAIL
    echo "PROOF:$RESULTS"
    echo "VERDICT: INCOMPLETE (zygote start)"
    exit 1
fi
grep -q "AUDIT-FAIL" "$EV/zygote.log" && {
    echo "FATAL: zygote audit failed (A-49 hazard) -- refusing to continue"
    grep "AUDIT" "$EV/zygote.log" | tail -5
    record ZYGOTE-START FAIL; record AUDIT FAIL
    echo "PROOF:$RESULTS"
    echo "VERDICT: INCOMPLETE (zygote audit)"
    kill -9 "$ZPID" 2>/dev/null
    exit 1
}
ZVER=$(grep -m1 -o 'version=[^ ]*' "$EV/zygote.log" 2>/dev/null | head -1)
record ZYGOTE-START PASS
record AUDIT PASS
record ZYGOTE-RSS-PRE-KB "$(vmrss "$ZPID")"
echo "zygote pid=$ZPID $ZVER rss=$(vmrss "$ZPID") KB"

# --- step 2: the nine activities ------------------------------------------
echo "--- step 2 ($(ts)): nine activities, client -> zygote -> child"
for ACT in $ACTS; do
    echo "--- activity $ACT ($(ts))"
    AID=$(mk_aid)
    LOG="$EV/$ACT-launch.log"
    RLOG="$EV/$ACT-resume.log"
    : > "$LOG"; : > "$RLOG"
    bundle="/usr/share/sugar/activities/$ACT.activity"
    if [ ! -d "$bundle" ]; then
        record "$ACT-HIT" SKIP; record "$ACT-LINEAGE" SKIP
        record "$ACT-WINDOW" SKIP; record "$ACT-STOP" SKIP
        record "$ACT-WGONE" SKIP; record "$ACT-RESUME-HIT" SKIP
        record "$ACT-RESUME" SKIP
        continue
    fi

    win_ids > "$EV/win-$ACT-pre.ids"
    win_tree "$ACT-pre"
    launch "$ACT" "$AID" "$LOG"
    CPID=$LAUNCH_PID

    if wait_hit "$LOG" "$CPID" 30; then
        record "$ACT-HIT" PASS
        P=$(ppid_of "$CHILD")
        if [ "$P" = "$ZPID" ]; then
            record "$ACT-LINEAGE" PASS
        else
            record "$ACT-LINEAGE" "FAIL(ppid=$P zygote=$ZPID)"
        fi
    else
        record "$ACT-HIT" "FAIL($(grep -m1 -o 'zygote miss[^)]*' "$LOG" 2>/dev/null || echo no-marker))"
        record "$ACT-LINEAGE" SKIP
        tail -20 "$LOG"
    fi

    if wait_new_window "$EV/win-$ACT-pre.ids" "$WINDOW_WAIT" "$ACT"; then
        record "$ACT-WINDOW" PASS
        record "$ACT-RSS-KB" "$(vmrss "$CHILD")"
        echo "$ACT child pid=$CHILD rss=$(vmrss "$CHILD") KB at window; zygote rss=$(vmrss "$ZPID") KB"
    else
        record "$ACT-WINDOW" FAIL
        record "$ACT-RSS-KB" "?"
        tail -30 "$LOG"
    fi

    stop_client "$CPID" 60
    if [ "$STOP_RC" = 143 ]; then
        record "$ACT-STOP" "PASS(rc=143)"
    else
        record "$ACT-STOP" "FAIL(rc=$STOP_RC)"
    fi
    # belt-and-braces: a child the relay missed must not outlive its window
    if [ -n "$CHILD" ] && alive "$CHILD"; then
        sleep 2
        kill -9 "$CHILD" 2>/dev/null
    fi

    gone=0; i=0
    while [ $i -lt 15 ]; do
        if windows_gone "$ACT"; then gone=1; break; fi
        i=$(( i + 1 )); sleep 1
    done
    if [ "$gone" = 1 ]; then record "$ACT-WGONE" PASS; else record "$ACT-WGONE" FAIL; fi

    # resume: the SAME activity id, relaunched through the zygote
    win_ids > "$EV/win-$ACT-resume-pre.ids"
    win_tree "$ACT-resume-pre"
    launch "$ACT" "$AID" "$RLOG"
    RCPID=$LAUNCH_PID
    if wait_hit "$RLOG" "$RCPID" 30; then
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
    stop_client "$RCPID" 60
    echo "$ACT resume stopped rc=$STOP_RC"
    sleep 2
done

record ZYGOTE-RSS-POST-KB "$(vmrss "$ZPID")"
echo "zygote rss after nine activities: $(vmrss "$ZPID") KB (pre: see ZYGOTE-RSS-PRE-KB)"

# --- step 3: the fallback arm (zygote dead -> in-process launch) ----------
echo "--- step 3 ($(ts)): kill -9 zygote, launch Terminal via the client"
kill -9 "$ZPID" 2>/dev/null
wait "$ZPID" 2>/dev/null
sleep 1
AIDF=$(mk_aid)
win_ids > "$EV/win-fb-pre.ids"
win_tree fb-pre
launch Terminal "$AIDF" "$EV/fallback-launch.log"
FCPID=$LAUNCH_PID
fb=0; i=0
while [ $i -lt 30 ]; do
    if grep -q "zygote miss" "$EV/fallback-launch.log" 2>/dev/null; then fb=1; break; fi
    alive "$FCPID" || break
    i=$(( i + 1 )); sleep 1
done
if [ "$fb" = 1 ]; then
    record FALLBACK PASS
    grep -m1 "zygote miss" "$EV/fallback-launch.log"
else
    record FALLBACK FAIL
    tail -20 "$EV/fallback-launch.log"
fi
if wait_new_window "$EV/win-fb-pre.ids" 300 fb; then
    record FALLBACK-WINDOW PASS
else
    record FALLBACK-WINDOW FAIL
    tail -30 "$EV/fallback-launch.log"
fi
stop_client "$FCPID" 60 || true
echo "fallback stopped rc=$STOP_RC"

# --- leftover check + verdict ---------------------------------------------
"$PY" - "$EV/ps-final.txt" <<'EOF' 2>/dev/null || true
import os, sys
out = open(sys.argv[1], "w")
for p in sorted(os.listdir("/proc"), key=lambda x: int(x) if x.isdigit() else 0):
    if not p.isdigit():
        continue
    try:
        cmd = open("/proc/%s/cmdline" % p, "rb").read().replace(b"\0", b" ").decode("utf-8", "replace")
        if "sugar-activity3" in cmd or "zygote" in cmd:
            out.write("%s %s\n" % (p, cmd))
    except OSError:
        pass
out.close()
EOF
echo "leftover processes:"; cat "$EV/ps-final.txt" 2>/dev/null || echo "(ps-final unreadable)"

echo "=== D26 VM inner proof end: $(ts)"
echo "PROOF:$RESULTS"
FAILS=$(printf '%s' "$RESULTS" | tr ' ' '\n' | grep -E '=(FAIL|SKIP)' | wc -l)
if [ "$FAILS" = 0 ]; then
    echo "VERDICT: ALL-PASS"
    exit 0
fi
echo "VERDICT: INCOMPLETE ($FAILS failing/skipped markers)"
exit 1