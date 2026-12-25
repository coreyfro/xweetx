#!/bin/sh
# k43-run.sh -- K43: what does zygote 0.3 save on the real XO-1? (A-268)
# Runs as ROOT on 192.168.3.152. BusyBox-ash safe: no bash, no timeout, no
# stat, no comm. Phases: pre | smoke | zstart | matrix [act] | memab |
# teardown | status.
#
# Adapted from k42-run.sh (sha256 57e69456..., the A-267-accepted harness)
# with THREE arms instead of two:
#   plain = stock client, NO zygote process, no socket (gate asserts absence)
#   z02   = bind-mount D26 client + zygote 0.2-d26 up (43aed665...)
#   z03   = bind-mount D26 client + zygote 0.3-a268 up (1c93f4c6...)
# One zygote version at a time; the arm switch restarts it. 0.3's GTK-preload
# fallback (re-exec with SUGAR_ZYGOTE_NO_GTK=1) is classified, not hidden:
# the row measures what the image actually does.
#
# Matrix: 4 activities x 10 rounds; each round = the three arms in an order
# rotated by round (drift cancellation), so every activity gets 10 launches
# per arm, interleaved. Timer = tools/xlaunchtime.py (event-driven, ms
# resolution): READY before t0 (outside the window), MAPPED on first real
# map; NO process runs between exec and MAPPED. CPU seconds read AFTER MAPPED.
#
# zstart: the zygote's OWN start time (exec -> socket+LISTENING), 3 samples
# per version -- the row asks for it explicitly.
#
# memab: B1 Z2a Z3a Z3b Z2b B2 -- Calculate+Write open; MemAvailable against
# the no-zygote arm (B); zygote PSS idle (pre) and with two open (main);
# drop_caches + zram swapoff/swapon before every scenario (K42's rule).
#
# Keep rule (A-268, judged in the report, not here): 0.3 at least 5% faster
# than 0.2 on every activity's median, and >= 90 MB available with Calculate
# and Write open.
#
# Same gates as K42: tmpfs staging (root umask 077 -> 755/644), bind-mount
# arm, PRELOAD-COMPLETE + clean-audit gate, 2-consecutive-failure stop, and
# nothing persistent written to the card (bind mount removed at teardown).

K43_OUT=/root/k43-out-20261225
K43_TOOLS=/tmp/k43-tools
K43_ROOT_TOOLS=/root/k43-tools
K42_ROOT_TOOLS=/root/k42-tools
SESSUSER=olpc
SESS_HOME=/home/olpc
SESENVOK=/tmp/.k43-session.env
SESS_ENV=$SESENVOK
ZYG_02=/tmp/k43-zygote-0.2.py
ZYG_03=/tmp/k43-zygote-0.3.py
ZYG_CLIENT=/tmp/sugar-activity3
ZYG_SOCKET=/tmp/sugar-zygote-1000.sock
ZYG_PIDFILE=/tmp/.k43-zygote.pid
ZYG_VERFILE=/tmp/.k43-zygote.ver
ZYG_TIMEOUT=240
XLT_TIMEOUT=60
WIN_TIMEOUT=120
SETTLE=5
ACTS="Calculate Write Paint TurtleBlocks"
MEM_ACT1=Calculate
MEM_ACT2=Write
MOUNTPT=/usr/bin/sugar-activity3
SHA_02=43aed665f11c20aad057e3b5a5d23acd64ba93f1861d8b02ff6c184652dea471
SHA_03=1c93f4c663bbee2c366d44e71c93b54a672398abb6ef029446f6f4d9eaaed651
CSVHDR="act,arm,note,seconds,hit,act_pid,cpu_s_at_mapped,delta_s,fail"

mkdir -p "$K43_OUT"
CSV="$K43_OUT/launches.csv"
MEMCSV="$K43_OUT/memory.csv"
ZCSV="$K43_OUT/zstart.csv"
LOG="$K43_OUT/run.log"

log() { echo "$(date +%H:%M:%S) $*" >> "$LOG"; echo "$(date +%H:%M:%S) $*"; }

as_user() {
    su -s /bin/sh "$SESSUSER" -c "cd $SESS_HOME; set -a; [ -f $SESS_ENV ] && . $SESS_ENV; set +a; $1"
}

uptime_s() { awk '{printf "%.2f\n", $1}' /proc/uptime; }

win_count() {  # $1=bundle -> integer window count (needle = bundle id)
    as_user "python3 $K43_TOOLS/win_count.py $1" 2>/dev/null | tail -n1 | tr -dc '0-9'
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

zyg_script() { case "$1" in 0.2) echo "$ZYG_02";; 0.3) echo "$ZYG_03";; *) echo "";; esac; }

zyg_log() { case "$1" in 0.2) echo /tmp/k43-zygote-0.2.log;; 0.3) echo /tmp/k43-zygote-0.3.log;; *) echo "";; esac; }

zyg_proc_absent() {  # plain-arm gate: NO zygote process anywhere, no socket
    zyg_alive && return 1
    [ -S "$ZYG_SOCKET" ] && return 1
    for _p in /proc/[0-9]*; do
        tr '\0' ' ' < "$_p/cmdline" 2>/dev/null | grep -q "zygote" && return 1
    done
    return 0
}

ZSTART_S=""

start_zygote() {  # $1=version(0.2|0.3) -> sets ZSTART_S; waits socket+LISTENING
    _v=$1
    if zyg_alive; then
        if [ "$(zyg_ver)" = "$_v" ]; then
            log "zygote $_v already up (pid $(zyg_pid)); reusing"
            ZSTART_S=reuse
            return 0
        fi
        stop_zygote || return 1
    fi
    _script=$(zyg_script "$_v")
    _log=$(zyg_log "$_v")
    [ -n "$_script" ] && [ -f "$_script" ] || { log "ABORT: zygote $_v script not staged"; return 1; }
    rm -f "$_log"
    _zs=/tmp/.k43-zstart-$$.sh
    {
        echo "#!/bin/sh"
        echo "echo \$\$ > $ZYG_PIDFILE"
        echo "echo $_v > $ZYG_VERFILE"
        echo "exec /usr/bin/python3 $_script --socket $ZYG_SOCKET --log $_log"
    } > "$_zs"
    chmod 755 "$_zs"
    _t0=$(uptime_s)
    if command -v setsid >/dev/null 2>&1; then
        as_user "setsid '$_zs' >> /tmp/.k43-zstart.out 2>&1 &" >/dev/null 2>&1
    else
        as_user "'$_zs' >> /tmp/.k43-zstart.out 2>&1 &" >/dev/null 2>&1
    fi
    _end=$(( $(date +%s) + ZYG_TIMEOUT ))
    while :; do
        if [ -S "$ZYG_SOCKET" ] && grep -q "LISTENING" "$_log" 2>/dev/null; then
            break
        fi
        if [ "$(date +%s)" -ge "$_end" ]; then
            log "ABORT: zygote $_v not serving after ${ZYG_TIMEOUT}s; log tail:"
            tail -5 "$_log" >> "$LOG" 2>&1
            return 1
        fi
        sleep 0.5
    done
    ZSTART_S=$(awk -v a="$(uptime_s)" -v b="$_t0" 'BEGIN{printf "%.2f", a-b}')
    log "zygote $_v serving $ZYG_SOCKET (pid $(zyg_pid)) start=${ZSTART_S}s"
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

verify_zygote() {  # $1=version -> gates: PRELOAD-COMPLETE + clean audit + version line
    _v=$1
    _log=$(zyg_log "$_v")
    grep -q "PRELOAD-COMPLETE" "$_log" 2>/dev/null || { log "ABORT: no PRELOAD-COMPLETE in $_log"; return 1; }
    grep -q "AUDIT-FAIL" "$_log" 2>/dev/null && { log "ABORT: AUDIT-FAIL in $_log"; grep -E "AUDIT" "$_log" | tail -3 >> "$LOG"; return 1; }
    grep -q "AUDIT: no X11 connections, no dbus connections" "$_log" 2>/dev/null \
        || { log "ABORT: audit not clean"; grep -E "AUDIT" "$_log" | tail -3 >> "$LOG"; return 1; }
    grep -q "LISTENING.*version=${_v}" "$_log" 2>/dev/null \
        || { log "ABORT: LISTENING version line missing for $_v"; grep "LISTENING" "$_log" | tail -2 >> "$LOG"; return 1; }
    if grep -q "restarting" "$_log" 2>/dev/null; then
        log "NOTE: zygote $_v RESTARTED during preload (GTK-preload fallback?) -- serving anyway; class=fallback"
        grep -E "restarting|GTK-PRELOAD" "$_log" | tail -3 >> "$LOG"
    fi
    log "zygote $_v log gate PASS (PRELOAD-COMPLETE + clean audit + version)"
    return 0
}

# --------------------------------------------------------------- arms ----
arm_mounted() { grep -q " $MOUNTPT " /proc/mounts 2>/dev/null; }

arm_set() {  # plain|z02|z03 -> idempotent; ensures zygote state + mount + gates
    _arm=$1
    case "$_arm" in
    plain)
        if arm_mounted; then
            umount "$MOUNTPT" 2>/dev/null
            if arm_mounted; then log "ABORT: umount failed"; return 1; fi
        fi
        stop_zygote || return 1
        if zyg_proc_absent; then
            log "plain-arm gate: NO zygote process, no socket -- PASS"
        else
            log "ABORT: plain arm: a zygote process is still present"; return 1
        fi
        ;;
    z02|z03)
        case "$_arm" in
        z02) _v=0.2 ;;
        z03) _v=0.3 ;;
        esac
        if ! arm_mounted; then
            mount --bind "$ZYG_CLIENT" "$MOUNTPT" || { log "ABORT: mount --bind failed"; return 1; }
        fi
        head -2 "$MOUNTPT" 2>/dev/null | grep -q "zygote client" || { log "ABORT: mounted file is not the D26 client"; return 1; }
        start_zygote "$_v" || return 1
        verify_zygote "$_v" || return 1
        ;;
    *)
        log "ABORT: unknown arm $_arm"; return 1;;
    esac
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

# ---------------------------------------------------- the K43 launch ----
# launch_act_k43 $1=act $2=arm(plain|z02|z03) -> sets LP_S LP_HIT LP_ACT
# LP_CLIENT LP_CPU LP_DLT LP_FAIL LP_DLP LP_BID; LEAVES THE ACTIVITY OPEN
# (caller stops it or keeps it open). rc: 0 ok | 1 fail | 3 zygote down.
launch_act_k43() {
    _act=$1; _arm=$2
    LP_S=""; LP_HIT=""; LP_ACT=""; LP_CLIENT=""; LP_CPU="NA"; LP_DLT="NA"; LP_FAIL=""
    act_info "$_act" || { LP_FAIL=no-bundle; return 1; }
    LP_BID=$BID
    arm_set "$_arm" || { LP_FAIL=arm-fail; return 1; }
    case "$_arm" in
    z02|z03)
        if ! zyg_alive; then
            LP_FAIL=zygote-down
            log "launch $_act $_arm: ZYGOTE DOWN -- matrix must stop (A-261)"
            return 3
        fi
        ;;
    esac
    _dllog="$K43_OUT/launch-$_act-$$_$(date +%H%M%S).log"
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
    _pidfile="/tmp/.k43-pid-$$"
    _xout="/tmp/.k43-xlt-$$.out"
    _xlterr="/tmp/.k43-xlt-$$.err"
    rm -f "$_xout" "$_xlterr" "$_pidfile"
    : > "$_xout" && chmod 666 "$_xout"
    # 1. start the timer BEFORE the launch (READY before t0, then blocks in
    #    select() until the window maps; prints MAPPED <boottime> <winid>).
    as_user "exec python3 $K43_TOOLS/xlaunchtime.py $BID $XLT_TIMEOUT > '$_xout' 2>> '$_xlterr'" </dev/null >/dev/null 2>&1 &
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
    #    exec and MAPPED (wait is a shell builtin).
    _t0=$(uptime_s)
    as_user "cd '$ACT_DIR' && export SUGAR_BUNDLE_PATH='$ACT_DIR' SUGAR_BUNDLE_ID='$BID' SUGAR_ACTIVITY_ROOT='$_aroot' && export PATH='$ACT_DIR/bin:\$PATH' && echo \$\$ > '$_pidfile' && exec /usr/bin/python3 $MOUNTPT $_args -b '$BID' -a '$_aid'" </dev/null >> "$_dllog" 2>&1 &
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
    case "$_arm" in
    z02|z03)
        grep -q "zygote hit" "$_dllog" 2>/dev/null && LP_HIT=hit || LP_HIT=MISS
        ;;
    esac
    # AFTER MAPPED only (the row's rule): find the activity process, read its
    # CPU seconds (utime+stime, /proc/PID/stat fields 14+15, ticks /100).
    # Hit -> the zygote child (the client's "zygote hit, child pid N" line);
    # plain/miss -> the launched process itself (pidfile).
    _tries=0
    while [ "$_tries" -lt 10 ]; do
        case "$_arm" in
        z02|z03)
            if [ "$LP_HIT" = hit ]; then
                _c=$(grep -o 'child pid [0-9]*' "$_dllog" 2>/dev/null | awk '{print $3}' | head -1)
                [ -n "$_c" ] && [ -d "/proc/$_c" ] && { LP_ACT=$_c; break; }
            else
                _c=$(cat "$_pidfile" 2>/dev/null)
                case "$_c" in (*[!0-9]*|"") _c="" ;; esac
                [ -n "$_c" ] && [ -d "/proc/$_c" ] && { LP_ACT=$_c; break; }
            fi
            ;;
        plain)
            _c=$(cat "$_pidfile" 2>/dev/null)
            case "$_c" in (*[!0-9]*|"") _c="" ;; esac
            [ -n "$_c" ] && [ -d "/proc/$_c" ] && { LP_ACT=$_c; break; }
            ;;
        esac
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

stop_k43() {  # $1=client pid $2=activity pid $3=bundle -> TERM chain, verify gone, settle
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
    mkdir -p "$K43_TOOLS" || { log "ABORT: cannot create $K43_TOOLS"; return 1; }
    chmod 755 "$K43_TOOLS"  # root umask 077: olpc must be able to TRAVERSE this
    for _f in session_env.py win_count.py xo-xtest.py find_node.py click_xy.py journal_confirm.py journal_open.py sl_stop.py xlaunchtime.py zscan.py; do
        _src="$K42_ROOT_TOOLS/$_f"
        [ -f "$_src" ] || _src="/tmp/k8-tools/$_f"
        [ -f "$_src" ] || _src="/root/k8-tools/$_f"
        [ -f "$_src" ] || { log "ABORT: $_f not found (checked $K42_ROOT_TOOLS, /tmp/k8-tools, /root/k8-tools)"; return 1; }
        cp "$_src" "$K43_TOOLS/$_f" || { log "ABORT: cp $_f"; return 1; }
        chmod 644 "$K43_TOOLS/$_f"
    done
    cp "$K43_ROOT_TOOLS/zygote-0.2.py" "$ZYG_02" || { log "ABORT: cp zygote 0.2"; return 1; }
    cp "$K43_ROOT_TOOLS/zygote-0.3.py" "$ZYG_03" || { log "ABORT: cp zygote 0.3"; return 1; }
    chmod 644 "$ZYG_02" "$ZYG_03"
    _s02=$(sha256sum "$ZYG_02" | awk '{print $1}')
    [ "$_s02" = "$SHA_02" ] || { log "ABORT: zygote 0.2 sha mismatch: $_s02"; return 1; }
    _s03=$(sha256sum "$ZYG_03" | awk '{print $1}')
    [ "$_s03" = "$SHA_03" ] || { log "ABORT: zygote 0.3 sha mismatch: $_s03"; return 1; }
    log "staged zygote shas verified (0.2 $SHA_02 / 0.3 $SHA_03)"
    cp "$K42_ROOT_TOOLS/sugar-activity3" "$ZYG_CLIENT" 2>/dev/null || cp "/tmp/sugar-activity3" "$ZYG_CLIENT" || { log "ABORT: cp client"; return 1; }
    chmod 755 "$ZYG_CLIENT"
    head -2 "$ZYG_CLIENT" | grep -q "zygote client" || { log "ABORT: staged client is not the D26 client"; return 1; }
    log "/tmp staging done (zygote scripts 644, client 755, tools 644)"
    rm -f /tmp/k43-zygote-0.2.log /tmp/k43-zygote-0.3.log /tmp/.k43-zstart.out
    python3 "$K43_TOOLS/session_env.py" "$SESS_ENV" >> "$LOG" 2>&1
    _rc=$?
    [ "$_rc" = 0 ] || { log "ABORT: session_env.py rc=$_rc (no session up?)"; return 1; }
    chmod 644 "$SESS_ENV" 2>/dev/null
    log "session env written to $SESS_ENV"
    # gate: the window counter must run as the SESSION USER (K8's first-run lesson)
    _wc=$(su -s /bin/sh "$SESSUSER" -c "cd $SESS_HOME; set -a; [ -f $SESS_ENV ] && . $SESS_ENV; set +a; python3 $K43_TOOLS/win_count.py" 2>&1 | tail -1)
    case "$_wc" in
        COUNT*) log "win_count gate PASS as olpc: $_wc" ;;
        *) log "ABORT: win_count as olpc failed: $_wc"; return 1 ;;
    esac
    # clean slate: no zygote, no mount
    stop_zygote
    arm_set plain || return 1
    log "PRE DONE"
    return 0
}

phase_smoke() {
    log "=== smoke: one timed launch per arm (plain, z02, z03) ==="
    echo "$CSVHDR" > "$CSV"
    for _arm in plain z02 z03; do
        launch_act_k43 Calculate "$_arm"
        _rc=$?
        echo "Calculate,$_arm,smoke,${LP_S:-NA},${LP_HIT:-},${LP_ACT:-NA},${LP_CPU:-NA},${LP_DLT:-NA},${LP_FAIL:-}" >> "$CSV"
        if [ "$_rc" != 0 ]; then log "smoke $_arm rc=$_rc fail=${LP_FAIL}"; return 1; fi
        stop_k43 "$LP_CLIENT" "$LP_ACT" "$LP_BID"
        log "smoke $_arm PASS (s=${LP_S}s hit=${LP_HIT:-n/a} cpu@mapped=${LP_CPU}s)"
    done
    log "SMOKE DONE"
    return 0
}

phase_zstart() {
    log "=== zstart: the zygote's own start time, 3 samples per version ==="
    echo "version,sample,start_s,preload_modules,class" > "$ZCSV"
    for _v in 0.2 0.3; do
        for _s in 1 2 3; do
            stop_zygote
            sleep 2
            start_zygote "$_v" || { log "ABORT: zstart $_v start failed"; return 1; }
            verify_zygote "$_v" || { stop_zygote; log "ABORT: zstart $_v verify failed"; return 1; }
            _log=$(zyg_log "$_v")
            _mods=$(grep -o "PRELOAD-COMPLETE modules=[0-9]*" "$_log" 2>/dev/null | tail -1 | grep -o "[0-9]*$")
            _class=preload
            grep -q "restarting" "$_log" 2>/dev/null && _class=fallback
            echo "$_v,$_s,$ZSTART_S,${_mods:-NA},$_class" >> "$ZCSV"
            log "zstart $_v sample $_s: start=${ZSTART_S}s modules=${_mods:-NA} class=$_class"
            stop_zygote
            sleep 2
        done
    done
    log "ZSTART DONE"
    return 0
}

phase_matrix() {  # $1 = optional single activity
    _acts="$ACTS"
    [ -n "$1" ] && _acts="$1"
    log "=== matrix: $_acts -- 10 rounds x 3 arms (plain/z02/z03), order rotated per round ==="
    [ -s "$CSV" ] || echo "$CSVHDR" > "$CSV"
    _fails=0
    for _act in $_acts; do
        _r=1
        while [ "$_r" -le 10 ]; do
            _o=$(( (_r - 1) % 3 ))
            case $_o in
            0) _arms="plain z02 z03";;
            1) _arms="z02 z03 plain";;
            2) _arms="z03 plain z02";;
            esac
            for _arm in $_arms; do
                launch_act_k43 "$_act" "$_arm"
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
                stop_k43 "$LP_CLIENT" "$LP_ACT" "$LP_BID"
            done
            _r=$((_r+1))
        done
        log "activity $_act done"
    done
    log "MATRIX DONE: $(grep -c ',ok$' "$CSV" 2>/dev/null) ok rows"
    return 0
}

mem_reset() {  # drop caches + reset zram before a scenario (the row's rule)
    sync
    if echo 3 > /proc/sys/vm/drop_caches 2>/dev/null; then log "mem_reset: drop_caches done"; else log "WARN: drop_caches failed"; fi
    if swapoff /dev/zram0 2>/dev/null; then
        if swapon /dev/zram0 2>/dev/null; then
            log "mem_reset: zram swapped off+on (counters reset)"
        else
            log "ABORT: swapon failed after swapoff"; return 1
        fi
    else
        log "WARN: swapoff /dev/zram0 failed (continuing; counters NOT reset)"
    fi
    sleep 3
    return 0
}

mem_snap() {  # $1=label $2=arm -> one CSV row
    _ma=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)
    _mf=$(awk '/^MemFree:/{print $2}' /proc/meminfo)
    _st=$(awk '/^SwapTotal:/{print $2}' /proc/meminfo)
    _sf=$(awk '/^SwapFree:/{print $2}' /proc/meminfo)
    _mm=$(awk '{print $1","$2","$3}' /sys/block/zram0/mm_stat 2>/dev/null)
    _si=$(awk '/^pswpin /{print $2}' /proc/vmstat)
    _so=$(awk '/^pswpout /{print $2}' /proc/vmstat)
    _ld=$(awk '{print $1}' /proc/loadavg)
    _zp=$(zyg_pid)
    _zps=NA
    if [ -n "$_zp" ]; then
        _zps=$(awk '/^Pss:/{print $2}' "/proc/$_zp/smaps_rollup" 2>/dev/null)
        [ -n "$_zps" ] || _zps=NA
    fi
    echo "$1,$2,$_ma,$_mf,$_st,$_sf,$_mm,$_si,$_so,$_ld,$_zps" >> "$MEMCSV"
    log "mem $1 ($2): MemAvailable=${_ma}kB SwapFree=${_sf}kB zram(orig,compr,max)=${_mm} pswpout=${_so} zygPSS=${_zps}kB load=${_ld}"
}

mem_scenario() {  # $1=label $2=arm(plain|z02|z03) -> snapshots with both open, then closes
    _label=$1; _arm=$2
    log "--- memory scenario $_label (arm $_arm) ---"
    arm_set "$_arm" || return 1
    mem_reset || return 1
    mem_snap "$_label-pre" "$_arm"
    launch_act_k43 "$MEM_ACT1" "$_arm" || { log "mem $_label: act1 launch failed (${LP_FAIL})"; return 1; }
    _c1=$LP_CLIENT; _a1=$LP_ACT; _b1=$LP_BID
    launch_act_k43 "$MEM_ACT2" "$_arm" || { stop_k43 "$_c1" "$_a1" "$_b1"; log "mem $_label: act2 launch failed (${LP_FAIL})"; return 1; }
    _c2=$LP_CLIENT; _a2=$LP_ACT; _b2=$LP_BID; _h2=$LP_HIT
    case "$_arm" in
    z02|z03)
        if [ "$LP_HIT" != hit ] || [ "$_h2" != hit ]; then
            log "ABORT: $_arm-arm launch not a HIT (act1=$LP_HIT act2=$_h2)"
            stop_k43 "$_c1" "$_a1" "$_b1"; stop_k43 "$_c2" "$_a2" "$_b2"
            return 1
        fi
        log "mem $_label: both launches HIT through zygote $_arm"
        ;;
    esac
    sleep 10  # let memory settle with both open
    mem_snap "$_label" "$_arm"
    stop_k43 "$_c2" "$_a2" "$_b2"
    stop_k43 "$_c1" "$_a1" "$_b1"
    log "mem $_label: done"
    return 0
}

phase_memab() {
    log "=== memab: B1 Z2a Z3a Z3b Z2b B2, Calculate+Write open (B=no zygote at all) ==="
    echo "label,arm,MemAvailable_kB,MemFree_kB,SwapTotal_kB,SwapFree_kB,zram_orig,zram_compr,zram_max_kB,pswpin,pswpout,load1,zygotePSS_kB" > "$MEMCSV"
    mem_scenario B1 plain || return 1
    mem_scenario Z2a z02 || return 1
    mem_scenario Z3a z03 || return 1
    mem_scenario Z3b z03 || return 1
    mem_scenario Z2b z02 || return 1
    mem_scenario B2 plain || return 1
    log "MEMAB DONE"
    return 0
}

phase_teardown() {
    log "=== teardown ==="
    arm_set plain
    _mrc=$?
    if arm_mounted; then log "WARN: bind mount STILL present"; else log "bind mount gone"; fi
    if [ -S "$ZYG_SOCKET" ]; then log "WARN: socket still present"; else log "socket gone"; fi
    if head -2 "$MOUNTPT" 2>/dev/null | grep -q "zygote client"; then log "WARN: $MOUNTPT is still the D26 client"; else log "stock $MOUNTPT in place"; fi
    if [ "$_mrc" = 0 ]; then log "card left as found: stock $MOUNTPT, no zygote"; else log "WARN: teardown gates did not all pass"; fi
    return 0
}

phase_status() {
    echo "mounted: $(arm_mounted && echo yes || echo no)"
    _zp=$(zyg_pid)
    if [ -n "$_zp" ]; then echo "zygote: up pid $_zp ver=$(zyg_ver)"; else echo "zygote: down"; fi
    echo "socket: $([ -S "$ZYG_SOCKET" ] && echo up || echo none)"
    echo "csv rows: $(wc -l < "$CSV" 2>/dev/null)"
    echo "mem rows: $(wc -l < "$MEMCSV" 2>/dev/null)"
    echo "zstart rows: $(wc -l < "$ZCSV" 2>/dev/null)"
    tail -5 "$LOG" 2>/dev/null
}

case "$1" in
    pre)       phase_pre ;;
    smoke)     phase_smoke ;;
    zstart)    phase_zstart ;;
    matrix)    phase_matrix "$2" ;;
    memab)     phase_memab ;;
    teardown)  phase_teardown ;;
    status)    phase_status ;;
    *)         echo "usage: k43-run.sh pre|smoke|zstart|matrix [act]|memab|teardown|status"; exit 2 ;;
esac