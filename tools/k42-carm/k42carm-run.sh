#!/bin/sh
# k42carm-run.sh -- N67/K42: the C client's arm on the real XO-1 (A-267)
# K42's launch matrix on 192.168.3.152, on zygote 0.3, with TWO arms:
#   py = the D26 Python client (sugar-activity3.py, fd44b90a...) -- what K42/K43 ran
#   c  = the C client (sugar-activity3, cc0ab344...) -- N67's binary, the 12-30 VM re-proof subject
# ONE zygote 0.3 process for the whole matrix (no restart between arms): the
# only difference between the arms is the bind-mounted client. Adapted from
# k43-run.sh (the A-268-accepted harness): same clock (tools/xlaunchtime.py,
# READY before t0, MAPPED on first real map, NO process between exec and
# MAPPED, CPU seconds read AFTER MAPPED), same gates (identity, tmpfs
# staging, sha-verified sources, PRELOAD-COMPLETE + clean audit, stop on 2
# consecutive failures, zygote-down stop), nothing persistent written to the
# card but the output dir -- the K42/K43 precedent (/root/k4X-out-<date>).
#
# Hit detection is the client's own line in the launch log: both clients
# print "zygote hit, child pid N ..."; a miss prints "zygote miss (...)".
# NOTE: on the v0.1.1 card the C client's fallback (execve
# sugar-activity3.py) has no target -- /usr/bin/sugar-activity3.py does not
# exist -- so a miss FAILS the launch visibly instead of falling back. That
# is the honest behaviour for this measurement; the fallback arm was proven
# in the 12-30 VM re-proof (d26-vm-reproof-c-client-2026-12-30.md).
#
# Runs as ROOT on .152. BusyBox-ash safe: no bash, no timeout, no stat, no
# comm. Phases: pre | smoke | matrix [act] | teardown | status.
#
# Out of scope (N67's row asks for the launch matrix only): the zygote's own
# start time (K43 measured it: 8.42 s for 0.3) and the memory/journal phases
# (K42's phases 2-3 measured zygote-vs-plain with the Python client; the
# client does not change them).

K42CARM_OUT=/root/k42carm-out-20261230
K42CARM_TOOLS=/tmp/k42carm-tools
K42CARM_ROOT_TOOLS=/root/k42carm-tools
K42_ROOT_TOOLS=/root/k42-tools
K43_ROOT_TOOLS=/root/k43-tools
SESSUSER=olpc
SESS_HOME=/home/olpc
SESENVOK=/tmp/.k42carm-session.env
SESS_ENV=$SESENVOK
ZYG_03=/tmp/k42carm-zygote-0.3.py
ZYG_CLIENT_PY=/tmp/k42carm-client-py
ZYG_CLIENT_C=/tmp/k42carm-client-c
ZYG_SOCKET=/tmp/sugar-zygote-1000.sock
ZYG_PIDFILE=/tmp/.k42carm-zygote.pid
ZYG_VERFILE=/tmp/.k42carm-zygote.ver
ZYG_TIMEOUT=240
XLT_TIMEOUT=60
SETTLE=5
ACTS="Calculate Write Paint TurtleBlocks"
MOUNTPT=/usr/bin/sugar-activity3
SHA_03=1c93f4c663bbee2c366d44e71c93b54a672398abb6ef029446f6f4d9eaaed651
SHA_PY=fd44b90a1b35bac5b616c308da97062d7e0765e5c6b047dc631286ddf2694c62
SHA_C=cc0ab34418c137e1b4c4e49e587464798645fbba1f476c7aa444bb33502b2501
CSVHDR="act,arm,note,seconds,hit,act_pid,cpu_s_at_mapped,delta_s,fail"

mkdir -p "$K42CARM_OUT"
CSV="$K42CARM_OUT/launches.csv"
LOG="$K42CARM_OUT/run.log"

log() { echo "$(date +%H:%M:%S) $*" >> "$LOG"; echo "$(date +%H:%M:%S) $*"; }

as_user() {
    su -s /bin/sh "$SESSUSER" -c "cd $SESS_HOME; set -a; [ -f $SESS_ENV ] && . $SESS_ENV; set +a; $1"
}

uptime_s() { awk '{printf "%.2f\n", $1}' /proc/uptime; }

win_count() {  # $1=bundle -> integer window count (needle = bundle id)
    as_user "python3 $K42CARM_TOOLS/win_count.py $1" 2>/dev/null | tail -n1 | tr -dc '0-9'
}

# find-and-stop any process of a bundle still running (no-window cleanup)
cleanup_bundle() {  # $1=bundle
    for _p in /proc/[0-9]*; do
        _pid=${_p#/proc/}
        [ "$(cat /proc/$_pid/comm 2>/dev/null)" = "python3" ] || continue
        tr '\0' ' ' < "$_p/cmdline" 2>/dev/null | grep -q -- "-b $1" || continue
        kill -TERM "$_pid" 2>/dev/null
    done
    _end=$(( $(date +%s) + 15 ))
    _w=1
    while [ "$(date +%s)" -lt "$_end" ]; do
        _w=$(win_count "$1" 2>/dev/null | tr -dc '0-9'); _w=${_w:-0}
        [ "$_w" -lt 1 ] && break
        sleep 1
    done
    for _p in /proc/[0-9]*; do
        _pid=${_p#/proc/}
        [ "$(cat /proc/$_pid/comm 2>/dev/null)" = "python3" ] || continue
        tr '\0' ' ' < "$_p/cmdline" 2>/dev/null | grep -q -- "-b $1" || continue
        kill -9 "$_pid" 2>/dev/null
    done
    sleep "$SETTLE"
}

# ------------------------------------------------------------- zygote ----
zyg_pid() {  # -> pid from the pidfile if alive, else ""
    [ -f "$ZYG_PIDFILE" ] || { echo ""; return; }
    _zp=$(cat "$ZYG_PIDFILE" 2>/dev/null)
    case "$_zp" in (*[!0-9]*|"") echo ""; return;; esac
    [ -d "/proc/$_zp" ] && echo "$_zp" || echo ""
}

zyg_alive() { [ -n "$(zyg_pid)" ]; }

zyg_ver() { [ -f "$ZYG_VERFILE" ] && cat "$ZYG_VERFILE" 2>/dev/null || echo ""; }

zyg_log() { echo /tmp/k42carm-zygote-0.3.log; }

start_zygote() {  # -> sets ZSTART_S; waits socket+LISTENING; reuses if 0.3 up
    if zyg_alive; then
        if [ "$(zyg_ver)" = "0.3" ]; then
            log "zygote 0.3 already up (pid $(zyg_pid)); reusing"
            ZSTART_S=reuse
            return 0
        fi
        stop_zygote || return 1
    fi
    [ -f "$ZYG_03" ] || { log "ABORT: zygote 0.3 script not staged"; return 1; }
    _log=$(zyg_log)
    rm -f "$_log"
    _zs=/tmp/.k42carm-zstart-$$.sh
    {
        echo "#!/bin/sh"
        echo "echo \$\$ > $ZYG_PIDFILE"
        echo "echo 0.3 > $ZYG_VERFILE"
        echo "exec /usr/bin/python3 $ZYG_03 --socket $ZYG_SOCKET --log $_log"
    } > "$_zs"
    chmod 755 "$_zs"
    _t0=$(uptime_s)
    if command -v setsid >/dev/null 2>&1; then
        as_user "setsid '$_zs' >> /tmp/.k42carm-zstart.out 2>&1 &" >/dev/null 2>&1
    else
        as_user "'$_zs' >> /tmp/.k42carm-zstart.out 2>&1 &" >/dev/null 2>&1
    fi
    _end=$(( $(date +%s) + ZYG_TIMEOUT ))
    while :; do
        if [ -S "$ZYG_SOCKET" ] && grep -q "LISTENING" "$_log" 2>/dev/null; then
            break
        fi
        if [ "$(date +%s)" -ge "$_end" ]; then
            log "ABORT: zygote 0.3 not serving after ${ZYG_TIMEOUT}s; log tail:"
            tail -5 "$_log" >> "$LOG" 2>&1
            return 1
        fi
        sleep 0.5
    done
    ZSTART_S=$(awk -v a="$(uptime_s)" -v b="$_t0" 'BEGIN{printf "%.2f", a-b}')
    log "zygote 0.3 serving $ZYG_SOCKET (pid $(zyg_pid)) start=${ZSTART_S}s"
    return 0
}

stop_zygote() {
    _zp=$(zyg_pid)
    [ -z "$_zp" ] && { log "zygote not running"; rm -f "$ZYG_PIDFILE" "$ZYG_VERFILE" 2>/dev/null; return 0; }
    log "stopping zygote pid $_zp ver=$(zyg_ver) (TERM)"
    kill -TERM "$_zp" 2>/dev/null
    _end=$(( $(date +%s) + 15 ))
    while [ -d "/proc/$_zp" ] && [ "$(date +%s)" -lt "$_end" ]; do sleep 1; done
    if [ -d "/proc/$_zp" ]; then
        log "zygote survived TERM; KILL $_zp"
        kill -9 "$_zp" 2>/dev/null
        sleep 1
    fi
    [ -S "$ZYG_SOCKET" ] && log "WARN: socket $ZYG_SOCKET still present" \
                        || log "zygote down, socket gone"
    rm -f "$ZYG_PIDFILE" "$ZYG_VERFILE" 2>/dev/null
    return 0
}

verify_zygote() {  # gates: PRELOAD-COMPLETE + clean audit + version line
    _log=$(zyg_log)
    grep -q "PRELOAD-COMPLETE" "$_log" 2>/dev/null || { log "ABORT: no PRELOAD-COMPLETE in $_log"; return 1; }
    grep -q "AUDIT-FAIL" "$_log" 2>/dev/null && { log "ABORT: AUDIT-FAIL in $_log"; grep -E "AUDIT" "$_log" | tail -3 >> "$LOG"; return 1; }
    grep -q "AUDIT: no X11 connections, no dbus connections" "$_log" 2>/dev/null \
        || { log "ABORT: audit not clean"; grep -E "AUDIT" "$_log" | tail -3 >> "$LOG"; return 1; }
    grep -q "LISTENING.*version=0.3" "$_log" 2>/dev/null \
        || { log "ABORT: LISTENING version line missing for 0.3"; grep "LISTENING" "$_log" | tail -2 >> "$LOG"; return 1; }
    if grep -q "restarting" "$_log" 2>/dev/null; then
        log "NOTE: zygote 0.3 RESTARTED during preload (GTK-preload fallback?) -- serving anyway; class=fallback"
        grep -E "restarting|GTK-PRELOAD" "$_log" | tail -3 >> "$LOG"
    fi
    log "zygote 0.3 log gate PASS (PRELOAD-COMPLETE + clean audit + version)"
    return 0
}

# --------------------------------------------------------------- arms ----
arm_mounted() { grep -q " $MOUNTPT " /proc/mounts 2>/dev/null; }

arm_set() {  # py|c -> idempotent; ensures the right client is mounted + zygote 0.3 up
    _arm=$1
    case "$_arm" in
    py)  _src="$ZYG_CLIENT_PY"; _sha="$SHA_PY" ;;
    c)   _src="$ZYG_CLIENT_C";  _sha="$SHA_C" ;;
    *) log "ABORT: unknown arm $_arm"; return 1 ;;
    esac
    [ -f "$_src" ] || { log "ABORT: arm $_arm: client not staged ($_src)"; return 1; }
    _ss=$(sha256sum "$_src" 2>/dev/null | awk '{print $1}')
    [ "$_ss" = "$_sha" ] || { log "ABORT: arm $_arm: staged client sha mismatch: $_ss"; return 1; }
    if arm_mounted; then
        _ms=$(sha256sum "$MOUNTPT" 2>/dev/null | awk '{print $1}')
        if [ "$_ms" = "$_sha" ]; then
            zyg_alive && [ "$(zyg_ver)" = "0.3" ] && return 0
            start_zygote || return 1
            return 0
        fi
        umount "$MOUNTPT" 2>/dev/null || { log "ABORT: umount $MOUNTPT failed"; return 1; }
        arm_mounted && { log "ABORT: umount did not take"; return 1; }
    fi
    mount --bind "$_src" "$MOUNTPT" || { log "ABORT: mount --bind $_src failed"; return 1; }
    case "$_arm" in
    py) head -2 "$MOUNTPT" 2>/dev/null | grep -q "zygote client" \
            || { log "ABORT: mounted file is not the D26 client"; return 1; } ;;
    c)  head -c 4 "$MOUNTPT" 2>/dev/null | grep -q "ELF" \
            || { log "ABORT: mounted file is not an ELF (C client)"; return 1; } ;;
    esac
    zyg_alive && [ "$(zyg_ver)" = "0.3" ] || start_zygote || return 1
    return 0
}

# ------------------------------------------------------------ activity --
act_info() {  # $1=act -> sets ACT_DIR BID XARGS (d67-proven "key = value" parse)
    _a=$1
    ACT_DIR="/usr/share/sugar/activities/$_a.activity"
    [ -d "$SESS_HOME/Activities/$_a.activity" ] && ACT_DIR="$SESS_HOME/Activities/$_a.activity"
    [ -d "$ACT_DIR" ] || { log "no bundle for $_a"; return 1; }
    _info="$ACT_DIR/activity/activity.info"
    [ -f "$_info" ] || { log "no activity.info for $_a"; return 1; }
    BID=$(sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' "$_info" | head -1)
    _exec=$(sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' "$_info" | head -1)
    XARGS=$(printf '%s' "$_exec" | sed 's/^sugar-activity3[[:space:]]*//')
    [ -n "$BID" ] || { log "bad activity.info for $_a (no bundle_id)"; return 1; }
    return 0
}

# ------------------------------------------------- the K42CARM launch ----
# launch_act $1=act $2=arm(py|c) -> sets LP_S LP_HIT LP_ACT LP_CLIENT
# LP_CPU LP_DLT LP_FAIL LP_DLP LP_BID; LEAVES THE ACTIVITY OPEN
# (caller stops it). rc: 0 ok | 1 fail | 3 zygote down.
launch_act() {
    _act=$1; _arm=$2
    LP_S=""; LP_HIT=""; LP_ACT=""; LP_CLIENT=""; LP_CPU="NA"; LP_DLT="NA"; LP_FAIL=""
    act_info "$_act" || { LP_FAIL=no-bundle; return 1; }
    LP_BID=$BID
    arm_set "$_arm" || { LP_FAIL=arm-fail; return 1; }
    if ! zyg_alive; then
        LP_FAIL=zygote-down
        log "launch $_act $_arm: ZYGOTE DOWN -- matrix must stop (A-261)"
        return 3
    fi
    _dllog="$K42CARM_OUT/launch-$_act-$$_$(date +%H%M%S).log"
    LP_DLP=$_dllog
    _args=""
    [ -n "$XARGS" ] && _args="$XARGS"
    # fresh dot-free aid per launch (D28 finding 5)
    _aid=$(printf '%s%s' "$(date +%s)" "$$" | sha1sum | cut -d' ' -f1)
    _home=$(as_user 'echo $HOME')
    if [ -z "$_home" ]; then
        LP_FAIL=no-session-home
        log "FAIL $_act $_arm: session HOME unresolvable"
        return 1
    fi
    _aroot="$_home/.sugar/default/$BID"
    as_user "mkdir -p '$_aroot/instance' '$_aroot/data' '$_aroot/tmp'" >/dev/null 2>&1
    _pidfile="/tmp/.k42carm-pid-$$"
    _xout="/tmp/.k42carm-xlt-$$.out"
    _xlterr="/tmp/.k42carm-xlt-$$.err"
    rm -f "$_xout" "$_xlterr" "$_pidfile"
    : > "$_xout" && chmod 666 "$_xout"
    # 1. start the timer BEFORE the launch (READY before t0, then blocks in
    #    select() until the window maps; prints MAPPED <boottime> <winid>).
    as_user "exec python3 $K42CARM_TOOLS/xlaunchtime.py $BID $XLT_TIMEOUT > '$_xout' 2>> '$_xlterr'" </dev/null >/dev/null 2>&1 &
    _xlp=$!
    # 2. wait for READY (BEFORE t0 -- outside the measurement).
    _rend=$(( $(date +%s) + 20 ))
    while ! grep -q '^READY' "$_xout" 2>/dev/null; do
        if [ "$(date +%s)" -ge "$_rend" ]; then
            LP_FAIL=timer-not-armed
            log "FAIL $_act $_arm: timer did not arm: $(tail -2 "$_xlterr" 2>/dev/null)"
            kill -9 "$_xlp" 2>/dev/null
            rm -f "$_xout" "$_xlterr" "$_pidfile"
            return 1
        fi
        sleep 0.2
    done
    # 3. t0, exec, then BLOCK on the timer's exit. No process runs between
    #    exec and MAPPED (wait is a shell builtin). The py arm runs the D26
    #    client under python3 (as K42/K43 did); the c arm execs the binary.
    _t0=$(uptime_s)
    case "$_arm" in
    py) as_user "cd '$ACT_DIR' && export SUGAR_BUNDLE_PATH='$ACT_DIR' SUGAR_BUNDLE_ID='$BID' SUGAR_ACTIVITY_ROOT='$_aroot' && export PATH='$ACT_DIR/bin:\$PATH' && echo \$\$ > '$_pidfile' && exec /usr/bin/python3 $MOUNTPT $_args -b '$BID' -a '$_aid'" </dev/null >> "$_dllog" 2>&1 & ;;
    c)  as_user "cd '$ACT_DIR' && export SUGAR_BUNDLE_PATH='$ACT_DIR' SUGAR_BUNDLE_ID='$BID' SUGAR_ACTIVITY_ROOT='$_aroot' && export PATH='$ACT_DIR/bin:\$PATH' && echo \$\$ > '$_pidfile' && exec $MOUNTPT $_args -b '$BID' -a '$_aid'" </dev/null >> "$_dllog" 2>&1 & ;;
    esac
    wait $_xlp 2>/dev/null
    _last=$(tail -1 "$_xout" 2>/dev/null)
    set -- $_last
    _mp=$1; _mp_u=$2; _mp_w=$3
    if [ "$_mp" != "MAPPED" ]; then
        LP_FAIL=no-window
        log "FAIL $_act $_arm: xlaunchtime said [$_last] (timeout ${XLT_TIMEOUT}s); err: $(tail -2 "$_xlterr" 2>/dev/null); launch log tail:"
        tail -5 "$_dllog" 2>/dev/null >> "$LOG"
        rm -f "$_xout" "$_xlterr" "$_pidfile"
        cleanup_bundle "$BID"
        return 2
    fi
    rm -f "$_xout" "$_xlterr"
    LP_S=$(awk -v a="$_mp_u" -v b="$_t0" 'BEGIN{printf "%.2f", a-b}')
    grep -q "zygote hit" "$_dllog" 2>/dev/null && LP_HIT=hit || LP_HIT=MISS
    # AFTER MAPPED only (the row's rule): find the activity process, read its
    # CPU seconds (utime+stime, /proc/PID/stat fields 14+15, ticks /100).
    # Hit -> the zygote child (the client's "zygote hit, child pid N" line);
    # miss -> the launched process itself (pidfile).
    _tries=0
    while [ "$_tries" -lt 10 ]; do
        if [ "$LP_HIT" = hit ]; then
            _c=$(grep -o 'child pid [0-9]*' "$_dllog" 2>/dev/null | awk '{print $3}' | head -1)
            [ -n "$_c" ] && [ -d "/proc/$_c" ] && { LP_ACT=$_c; break; }
        else
            _c=$(cat "$_pidfile" 2>/dev/null)
            case "$_c" in (*[!0-9]*|"") _c="" ;; esac
            [ -n "$_c" ] && [ -d "/proc/$_c" ] && { LP_ACT=$_c; break; }
        fi
        _tries=$((_tries+1)); sleep 0.5
    done
    LP_CLIENT=$(cat "$_pidfile" 2>/dev/null)
    case "$LP_CLIENT" in (*[!0-9]*|"") LP_CLIENT="" ;; esac
    if [ -n "$LP_ACT" ] && [ -d "/proc/$LP_ACT" ]; then
        LP_CPU=$(awk '{printf "%.2f", ($14+$15)/100}' "/proc/$LP_ACT/stat" 2>/dev/null)
        _now=$(uptime_s)
        LP_DLT=$(awk -v a="$_now" -v b="$_mp_u" 'BEGIN{printf "%.2f", a-b}')
    else
        log "WARN $_act $_arm: activity pid not found after MAPPED (hit=$LP_HIT)"
        LP_ACT=""
    fi
    rm -f "$_pidfile"
    log "launch $_act $_arm s=$LP_S hit=${LP_HIT:-n/a} actpid=${LP_ACT:-none} cpu@mapped=${LP_CPU}s dlt=${LP_DLT}s"
    return 0
}

stop_act() {  # $1=client pid $2=activity pid $3=bundle -> TERM chain, verify gone, settle
    _p=$1; _a=$2; _b=$3
    if [ -n "$_p" ]; then
        kill -TERM "$_p" 2>/dev/null
        _end=$(( $(date +%s) + 10 ))
        while [ -d "/proc/$_p" ] && [ "$(date +%s)" -lt "$_end" ]; do sleep 1; done
        if [ -d "/proc/$_p" ]; then kill -9 "$_p" 2>/dev/null; sleep 2; fi
    fi
    # on a hit the client forwards TERM to the child; give it a moment, then
    # stop the child directly if it lingered
    if [ -n "$_a" ] && [ "$_a" != "$_p" ] && [ -d "/proc/$_a" ]; then
        sleep 3
        if [ -d "/proc/$_a" ]; then
            log "stop: child $_a lingered after client stop; TERM it directly"
            kill -TERM "$_a" 2>/dev/null
            _end=$(( $(date +%s) + 10 ))
            while [ -d "/proc/$_a" ] && [ "$(date +%s)" -lt "$_end" ]; do sleep 1; done
            [ -d "/proc/$_a" ] && { kill -9 "$_a" 2>/dev/null; sleep 1; }
        fi
    fi
    if [ -n "$_p" ] && [ -d "/proc/$_p" ]; then log "WARN: client $_p survived KILL"; fi
    # window gone before the next launch
    _gend=$(( $(date +%s) + 20 ))
    _w2=0
    while [ "$(date +%s)" -lt "$_gend" ]; do
        _w2=$(win_count "$_b" 2>/dev/null | tr -dc '0-9'); _w2=${_w2:-0}
        [ "$_w2" -lt 1 ] && break
        sleep 1
    done
    if [ "$_w2" -ge 1 ]; then log "WARN $_b: window still up after stop+20s"; fi
    sleep "$SETTLE"
    return 0
}

# -------------------------------------------------------------- phases --
phase_pre() {
    log "=== pre: identity gate + stage /tmp + session env ==="
    # rule 8: identity check before any writing command on .152
    [ "$(uname -m)" = i586 ] || { log "ABORT: identity: not i586 ($(uname -m))"; return 1; }
    [ -x /usr/sbin/xo-kernel ] || { log "ABORT: identity: no /usr/sbin/xo-kernel"; return 1; }
    ip -4 -o addr 2>/dev/null | grep -q " 192\.168\.3\.152/" || { log "ABORT: identity: not on 192.168.3.152"; return 1; }
    log "identity gate PASS (i586, xo-kernel present, 192.168.3.152)"
    mkdir -p "$K42CARM_TOOLS" || { log "ABORT: cannot create $K42CARM_TOOLS"; return 1; }
    chmod 755 "$K42CARM_TOOLS"  # root umask 077: olpc must be able to TRAVERSE this
    for _f in session_env.py win_count.py xlaunchtime.py; do
        _src="$K42_ROOT_TOOLS/$_f"
        [ -f "$_src" ] || { log "ABORT: $_f not found in $K42_ROOT_TOOLS"; return 1; }
        cp "$_src" "$K42CARM_TOOLS/$_f" || { log "ABORT: cp $_f"; return 1; }
        chmod 644 "$K42CARM_TOOLS/$_f"
    done
    # zygote 0.3 from the K43 staging (same file K42/K43 ran)
    cp "$K43_ROOT_TOOLS/zygote-0.3.py" "$ZYG_03" || { log "ABORT: cp zygote 0.3"; return 1; }
    chmod 644 "$ZYG_03"
    _s03=$(sha256sum "$ZYG_03" | awk '{print $1}')
    [ "$_s03" = "$SHA_03" ] || { log "ABORT: zygote 0.3 sha mismatch: $_s03"; return 1; }
    # the two clients, sha-gated
    cp "$K42_ROOT_TOOLS/sugar-activity3" "$ZYG_CLIENT_PY" || { log "ABORT: cp py client"; return 1; }
    cp "$K42CARM_ROOT_TOOLS/sugar-activity3-c" "$ZYG_CLIENT_C" || { log "ABORT: cp c client"; return 1; }
    chmod 755 "$ZYG_CLIENT_PY" "$ZYG_CLIENT_C"
    _spy=$(sha256sum "$ZYG_CLIENT_PY" | awk '{print $1}')
    [ "$_spy" = "$SHA_PY" ] || { log "ABORT: py client sha mismatch: $_spy"; return 1; }
    _sc=$(sha256sum "$ZYG_CLIENT_C" | awk '{print $1}')
    [ "$_sc" = "$SHA_C" ] || { log "ABORT: c client sha mismatch: $_sc"; return 1; }
    head -2 "$ZYG_CLIENT_PY" | grep -q "zygote client" || { log "ABORT: py client is not the D26 client"; return 1; }
    head -c 4 "$ZYG_CLIENT_C" | grep -q "ELF" || { log "ABORT: c client is not an ELF"; return 1; }
    log "staged shas verified (zygote 0.3 $SHA_03 / py client $SHA_PY / c client $SHA_C)"
    rm -f /tmp/k42carm-zygote-0.3.log /tmp/.k42carm-zstart.out
    python3 "$K42CARM_TOOLS/session_env.py" "$SESS_ENV" >> "$LOG" 2>&1
    _rc=$?
    [ "$_rc" = 0 ] || { log "ABORT: session_env.py rc=$_rc (no session up?)"; return 1; }
    chmod 644 "$SESS_ENV" 2>/dev/null
    log "session env written to $SESS_ENV"
    # gate: the window counter must run as the SESSION USER (K8's first-run lesson)
    _wc=$(su -s /bin/sh "$SESSUSER" -c "cd $SESS_HOME; set -a; [ -f $SESS_ENV ] && . $SESS_ENV; set +a; python3 $K42CARM_TOOLS/win_count.py" 2>&1 | tail -1)
    case "$_wc" in
        COUNT*) log "win_count gate PASS as olpc: $_wc" ;;
        *) log "ABORT: win_count as olpc failed: $_wc"; return 1 ;;
    esac
    # clean slate: no mount; then zygote 0.3 up and gated
    arm_mounted && { umount "$MOUNTPT" 2>/dev/null || { log "ABORT: cannot umount $MOUNTPT"; return 1; }; }
    stop_zygote
    start_zygote || return 1
    verify_zygote || { stop_zygote; return 1; }
    log "PRE DONE"
    return 0
}

phase_smoke() {
    log "=== smoke: one timed launch per arm (py, c) ==="
    echo "$CSVHDR" > "$CSV"
    for _arm in py c; do
        launch_act Calculate "$_arm"
        _rc=$?
        echo "Calculate,$_arm,smoke,${LP_S:-NA},${LP_HIT:-},${LP_ACT:-NA},${LP_CPU:-NA},${LP_DLT:-NA},${LP_FAIL:-}" >> "$CSV"
        if [ "$_rc" != 0 ]; then log "smoke $_arm rc=$_rc fail=${LP_FAIL}"; return 1; fi
        stop_act "$LP_CLIENT" "$LP_ACT" "$LP_BID"
        log "smoke $_arm PASS (s=${LP_S}s hit=${LP_HIT:-n/a} cpu@mapped=${LP_CPU}s)"
    done
    log "SMOKE DONE"
    return 0
}

phase_matrix() {  # $1 = optional single activity
    _acts="$ACTS"
    [ -n "$1" ] && _acts="$1"
    log "=== matrix: $_acts -- 10 rounds x 2 arms (py/c), order rotated per round ==="
    [ -s "$CSV" ] || echo "$CSVHDR" > "$CSV"
    _fails=0
    for _act in $_acts; do
        _r=1
        while [ "$_r" -le 10 ]; do
            _o=$(( (_r - 1) % 2 ))
            case $_o in
            0) _arms="py c" ;;
            1) _arms="c py" ;;
            esac
            for _arm in $_arms; do
                launch_act "$_act" "$_arm"
                _rc=$?
                if [ "$_rc" = 3 ]; then log "STOP: zygote down mid-matrix (A-261)"; return 1; fi
                if [ "$_rc" != 0 ]; then
                    echo "$_act,$_arm,r$_r,NA,${LP_HIT:-},NA,NA,NA,$LP_FAIL" >> "$CSV"
                    _fails=$((_fails+1))
                    log "FAIL $_act $_arm round=$_r fail=$LP_FAIL (consecutive=$_fails)"
                    if [ "$_fails" -ge 2 ]; then log "STOP: 2 consecutive failures (rule)"; return 1; fi
                    continue
                fi
                echo "$_act,$_arm,r$_r,$LP_S,$LP_HIT,$LP_ACT,$LP_CPU,$LP_DLT,ok" >> "$CSV"
                _fails=0
                stop_act "$LP_CLIENT" "$LP_ACT" "$LP_BID"
            done
            _r=$((_r+1))
        done
        log "activity $_act done"
    done
    log "MATRIX DONE: $(grep -c ',ok$' "$CSV" 2>/dev/null) ok rows"
    return 0
}

phase_teardown() {
    log "=== teardown ==="
    arm_mounted && { umount "$MOUNTPT" 2>/dev/null || log "WARN: umount failed"; }
    stop_zygote
    if arm_mounted; then log "WARN: bind mount STILL present"; else log "bind mount gone"; fi
    if [ -S "$ZYG_SOCKET" ]; then log "WARN: socket still present"; else log "socket gone"; fi
    if head -2 "$MOUNTPT" 2>/dev/null | grep -q "zygote client"; then log "WARN: $MOUNTPT is still the D26 client"; else log "stock $MOUNTPT in place"; fi
    _sc=$(sha256sum "$MOUNTPT" 2>/dev/null | awk '{print $1}')
    if [ "$_sc" = "$SHA_PY" ] || [ "$_sc" = "$SHA_C" ]; then log "WARN: $MOUNTPT is still a test client"; else log "stock $MOUNTPT restored (sha $_sc)"; fi
    log "teardown done"
    return 0
}

phase_status() {
    echo "mounted: $(arm_mounted && echo yes || echo no)"
    _zp=$(zyg_pid)
    if [ -n "$_zp" ]; then echo "zygote: up pid $_zp ver=$(zyg_ver)"; else echo "zygote: down"; fi
    echo "socket: $([ -S "$ZYG_SOCKET" ] && echo up || echo none)"
    echo "csv rows: $(wc -l < "$CSV" 2>/dev/null)"
    tail -5 "$LOG" 2>/dev/null
}

case "$1" in
    pre)       phase_pre ;;
    smoke)     phase_smoke ;;
    matrix)    phase_matrix "$2" ;;
    teardown)  phase_teardown ;;
    status)    phase_status ;;
    *)         echo "usage: k42carm-run.sh pre|smoke|matrix [act]|teardown|status"; exit 2 ;;
esac