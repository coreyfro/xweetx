#!/bin/sh
# k45-run.sh -- K45: how many activities the XO-1 holds, and does it leak (A-273, A-411)
# On 192.168.3.152 (bench XO-1, BEETX v0.1.1 card). TWO arms:
#   plain = the card's stock /usr/bin/sugar-activity3, no zygote, no mount
#   c     = zygote 0.3 + the C client bind-mounted on /usr/bin/sugar-activity3
#           (what v0.2 ships; N67's files, the K42CARM staging)
# Adapted from k42carm-run.sh (A-267 accepted harness): same clock
# (tools/xlaunchtime.py, READY before t0, MAPPED on first real map, NO process
# between exec and MAPPED, CPU seconds read AFTER MAPPED), same gates
# (identity, tmpfs staging, sha-verified sources, PRELOAD-COMPLETE + clean
# audit for the zygote, stop on 2 consecutive failures, zygote-down stop),
# nothing persistent written to the card's system but the output dir and the
# harness itself in /root/k45-tools (the K42/K43/K42CARM precedent:
# /root/k4X-out-<date> and /root/k4X-tools).
#
# Phases: pre <arm> | capacity <arm> | leak | teardown | status
#
# capacity: open Calculate Write Paint TurtleBlocks Read Memorize one after
#   another, LEAVE THEM OPEN; after each: MemAvailable, Shmem, SUnreclaim,
#   pswpout, zygote PSS (c arm), OOM lines in dmesg, whether Calculate's
#   window is still up. Stop at the first OOM line or a launch over 60 s.
# leak: plain arm only; open and close Calculate 40 times; at 0/10/20/30/40,
#   after `sync` + drop_caches: the same memory numbers plus PSS of jarabe,
#   Xorg, dbus and the datastore, and du of /tmp and /run.
#
# A-411 §4 is recorded in pre: boot->session seconds (the session process's
# start time), the zygote's own start (c arm), Xorg's CPU time at pre end.
#
# Runs as ROOT on .152. BusyBox-ash safe: no bash, no timeout, no stat, no
# pgrep. Restarts of .152 are done from agent, never by this script.

K45_OUT=/root/k45-out-20261230
K45_TOOLS=/root/k45-tools
RUNTOOLS=/tmp/k45-tools
SESSUSER=olpc
SESS_HOME=/home/olpc
SESENVOK=/tmp/.k45-session.env
SESS_ENV=$SESENVOK
ZYG_03=/tmp/k45-zygote-0.3.py
ZYG_CLIENT_C=/tmp/k45-client-c
ZYG_SOCKET=/tmp/sugar-zygote-1000.sock
ZYG_PIDFILE=/tmp/.k45-zygote.pid
ZYG_VERFILE=/tmp/.k45-zygote.ver
ZYG_TIMEOUT=240
XLT_TIMEOUT=60
SETTLE=5
ACTS6="Calculate Write Paint TurtleBlocks Read Memorize"
MOUNTPT=/usr/bin/sugar-activity3
STOCK_SHA=6d61af6333903e345120990259e17c7a79ac68da85c6951b0817fffc66b1c021
SHA_03=${SHA_03:-1c93f4c663bbee2c366d44e71c93b54a672398abb6ef029446f6f4d9eaaed651}   # K45's zygote; another one: SHA_03=... in the environment
SHA_C=cc0ab34418c137e1b4c4e49e587464798645fbba1f476c7aa444bb33502b2501
CAPHDR="act,arm,launch_s,hit,act_pid,cpu_s_at_mapped,memavail_kb,shmem_kb,sunreclaim_kb,pswpout,zyg_pss_kb,oom_lines,calc_win,note"
LEAKHDR="cycle,memavail_kb,shmem_kb,sunreclaim_kb,pswpout,jarabe_pss_kb,xorg_pss_kb,dbus_pss_kb,datastore_pss_kb,tmp_kb,run_kb,oom_lines"

mkdir -p "$K45_OUT"
LOG="$K45_OUT/run.log"

log() { echo "$(date +%H:%M:%S) $*" >> "$LOG"; echo "$(date +%H:%M:%S) $*"; }

as_user() {
    su -s /bin/sh "$SESSUSER" -c "cd $SESS_HOME; set -a; [ -f $SESS_ENV ] && . $SESS_ENV; set +a; $1"
}

uptime_s() { awk '{printf "%.2f\n", $1}' /proc/uptime; }

win_count() {  # $1=bundle -> integer window count (needle = bundle id)
    as_user "python3 $RUNTOOLS/win_count.py $1" 2>/dev/null | tail -n1 | tr -dc '0-9'
}

oom_count() { dmesg 2>/dev/null | grep -ciE "out of memory|oom-kill|oom_reaper|killed process"; }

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

zyg_log() { echo /tmp/k45-zygote-0.3.log; }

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
    _zs=/tmp/.k45-zstart-$$.sh
    {
        echo "#!/bin/sh"
        echo "echo \$\$ > $ZYG_PIDFILE"
        echo "echo 0.3 > $ZYG_VERFILE"
        echo "exec /usr/bin/python3 $ZYG_03 --socket $ZYG_SOCKET --log $_log"
    } > "$_zs"
    chmod 755 "$_zs"
    _t0=$(uptime_s)
    if command -v setsid >/dev/null 2>&1; then
        as_user "setsid '$_zs' >> /tmp/.k45-zstart.out 2>&1 &" >/dev/null 2>&1
    else
        as_user "'$_zs' >> /tmp/.k45-zstart.out 2>&1 &" >/dev/null 2>&1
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

arm_set() {  # plain|c -> idempotent; ensures the right state for the arm
    case "$1" in
    plain)
        if arm_mounted; then
            umount "$MOUNTPT" 2>/dev/null || { log "ABORT: umount $MOUNTPT failed"; return 1; }
            arm_mounted && { log "ABORT: umount did not take"; return 1; }
        fi
        zyg_alive && { log "NOTE: plain arm but zygote up -- stopping it"; stop_zygote || return 1; }
        _ss=$(sha256sum "$MOUNTPT" 2>/dev/null | awk '{print $1}')
        [ "$_ss" = "$STOCK_SHA" ] || { log "ABORT: plain arm: $MOUNTPT is not the stock client (sha $_ss)"; return 1; }
        return 0 ;;
    c)
        _src="$ZYG_CLIENT_C"; _sha="$SHA_C"
        [ -f "$_src" ] || { log "ABORT: c arm: client not staged ($_src)"; return 1; }
        _ss=$(sha256sum "$_src" 2>/dev/null | awk '{print $1}')
        [ "$_ss" = "$_sha" ] || { log "ABORT: c arm: staged client sha mismatch: $_ss"; return 1; }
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
        head -c 4 "$MOUNTPT" 2>/dev/null | grep -q "ELF" \
            || { log "ABORT: mounted file is not an ELF (C client)"; return 1; }
        zyg_alive && [ "$(zyg_ver)" = "0.3" ] || start_zygote || return 1
        return 0 ;;
    *) log "ABORT: unknown arm $1"; return 1 ;;
    esac
}

# ---------------------------------------------------------- activity info --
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

# ------------------------------------------------------------ measures ----
# measure -> MV_MEMAVAIL MV_SHMEM MV_SUNRECL MV_PSWPOUT MV_ZPSS MV_OOM MV_CALCW
measure() {
    eval "$(awk '/^MemAvailable:/{print "MV_MEMAVAIL="$2} /^Shmem:/{print "MV_SHMEM="$2} /^SUnreclaim:/{print "MV_SUNRECL="$2}' /proc/meminfo)"
    MV_PSWPOUT=$(awk '/^pswpout /{print $2}' /proc/vmstat)
    if zyg_alive; then
        MV_ZPSS=$(awk '/^Pss:/{s+=$2} END{print s+0}' "/proc/$(zyg_pid)/smaps_rollup" 2>/dev/null)
        [ -n "$MV_ZPSS" ] || MV_ZPSS=NA
    else
        MV_ZPSS=NA
    fi
    MV_OOM=$(oom_count)
    MV_CALCW=$(win_count Calculate 2>/dev/null | tr -dc '0-9'); MV_CALCW=${MV_CALCW:-0}
}

# pss_of <cmdline-pattern> -> Pss kB of the first matching process (or NA)
pss_of() {
    _pid=""
    for _p in /proc/[0-9]*; do
        tr '\0' ' ' < "$_p/cmdline" 2>/dev/null | grep -q -- "$1" || continue
        _pid=${_p#/proc/}; break
    done
    if [ -n "$_pid" ]; then
        awk '/^Pss:/{s+=$2} END{print s+0}' "/proc/$_pid/smaps_rollup" 2>/dev/null || echo NA
    else
        echo NA
    fi
}

# ------------------------------------------------- the K45 launch ----
# launch_act $1=act $2=arm(plain|c) -> sets LP_S LP_HIT LP_ACT LP_CLIENT
# LP_CPU LP_FAIL LP_BID; LEAVES THE ACTIVITY OPEN (capacity) or the caller
# stops it (leak). rc: 0 ok | 1 fail | 2 no-window (over 60 s or crash) | 3 zygote down.
launch_act() {
    _act=$1; _arm=$2
    LP_S=""; LP_HIT=""; LP_ACT=""; LP_CLIENT=""; LP_CPU="NA"; LP_FAIL=""
    act_info "$_act" || { LP_FAIL=no-bundle; return 1; }
    LP_BID=$BID
    arm_set "$_arm" || { LP_FAIL=arm-fail; return 1; }
    if [ "$_arm" = c ] && ! zyg_alive; then
        LP_FAIL=zygote-down
        log "launch $_act $_arm: ZYGOTE DOWN -- must stop (A-261)"
        return 3
    fi
    _dllog="$K45_OUT/launch-$_act-$$_$(date +%H%M%S).log"
    LP_DLP=$_dllog
    _args=""
    [ -n "$XARGS" ] && _args="$XARGS"
    _aid=$(printf '%s%s' "$(date +%s)" "$$" | sha1sum | cut -d' ' -f1)
    _home=$(as_user 'echo $HOME')
    if [ -z "$_home" ]; then
        LP_FAIL=no-session-home
        log "FAIL $_act $_arm: session HOME unresolvable"
        return 1
    fi
    _aroot="$_home/.sugar/default/$BID"
    as_user "mkdir -p '$_aroot/instance' '$_aroot/data' '$_aroot/tmp'" >/dev/null 2>&1
    _pidfile="/tmp/.k45-pid-$$"
    _xout="/tmp/.k45-xlt-$$.out"
    _xlterr="/tmp/.k45-xlt-$$.err"
    rm -f "$_xout" "$_xlterr" "$_pidfile"
    : > "$_xout" && chmod 666 "$_xout"
    # 1. timer BEFORE the launch (READY before t0; blocks in select() until map)
    as_user "exec python3 $RUNTOOLS/xlaunchtime.py $BID $XLT_TIMEOUT > '$_xout' 2>> '$_xlterr'" </dev/null >/dev/null 2>&1 &
    _xlp=$!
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
    # 2. t0, exec, then BLOCK on the timer's exit (no process between).
    _t0=$(uptime_s)
    case "$_arm" in
    plain) _client="/usr/bin/sugar-activity3" ;;
    c)     _client="$MOUNTPT" ;;
    esac
    as_user "cd '$ACT_DIR' && export SUGAR_BUNDLE_PATH='$ACT_DIR' SUGAR_BUNDLE_ID='$BID' SUGAR_ACTIVITY_ROOT='$_aroot' && export PATH=\"$ACT_DIR/bin:\$PATH\" && echo \$\$ > '$_pidfile' && exec $_client $_args -b '$BID' -a '$_aid'" </dev/null >> "$_dllog" 2>&1 &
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
    if [ "$_arm" = c ]; then
        grep -q "zygote hit" "$_dllog" 2>/dev/null && LP_HIT=hit || LP_HIT=MISS
    else
        LP_HIT=plain
    fi
    # AFTER MAPPED only: find the activity process, read CPU seconds.
    _tries=0
    while [ "$_tries" -lt 10 ]; do
        if [ "$LP_HIT" = hit ]; then
            _c=$(grep -o 'child pid [0-9]*' "$_dllog" 2>/dev/null | awk '{print $3}' | head -1)
            [ -n "$_c" ] && [ -d "/proc/$_c" ] && { LP_ACT=$_c; break; }
        else
            _c=$(cat "$_pidfile" 2>/dev/null)
            case "$_c" in (*[!0-9]*|"") _c="";; esac
            [ -n "$_c" ] && [ -d "/proc/$_c" ] && { LP_ACT=$_c; break; }
        fi
        _tries=$((_tries+1)); sleep 0.5
    done
    LP_CLIENT=$(cat "$_pidfile" 2>/dev/null)
    case "$LP_CLIENT" in (*[!0-9]*|"") LP_CLIENT="";; esac
    if [ -n "$LP_ACT" ] && [ -d "/proc/$LP_ACT" ]; then
        LP_CPU=$(awk '{printf "%.2f", ($14+$15)/100}' "/proc/$LP_ACT/stat" 2>/dev/null)
    else
        log "WARN $_act $_arm: activity pid not found after MAPPED (hit=$LP_HIT)"
        LP_ACT=""
    fi
    rm -f "$_pidfile"
    log "launch $_act $_arm s=$LP_S hit=${LP_HIT:-n/a} actpid=${LP_ACT:-none} cpu@mapped=${LP_CPU}s"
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
phase_pre() {  # $1 = plain|c
    _arm=$1
    [ "$_arm" = plain ] || [ "$_arm" = c ] || { echo "usage: k45-run.sh pre <plain|c>"; return 2; }
    log "=== pre ($_arm): identity gate + stage /tmp + session env ==="
    # rule 8: identity check before any writing command on .152
    [ "$(uname -m)" = i586 ] || { log "ABORT: identity: not i586 ($(uname -m))"; return 1; }
    [ -x /usr/sbin/xo-kernel ] || { log "ABORT: identity: no /usr/sbin/xo-kernel"; return 1; }
    ip -4 -o addr 2>/dev/null | grep -q " 192\.168\.3\.152/" || { log "ABORT: identity: not on 192.168.3.152"; return 1; }
    log "identity gate PASS (i586, xo-kernel present, 192.168.3.152)"
    _bid=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)
    echo "$_bid" > "$K45_OUT/bootid-$_arm.txt"
    log "bootid ($_arm): $_bid"
    mkdir -p "$RUNTOOLS" || { log "ABORT: cannot create $RUNTOOLS"; return 1; }
    chmod 755 "$RUNTOOLS"  # root umask 077: olpc must be able to TRAVERSE this
    for _f in session_env.py win_count.py xlaunchtime.py; do
        _src="/root/k42-tools/$_f"
        [ -f "$_src" ] || { log "ABORT: $_f not found in /root/k42-tools"; return 1; }
        cp "$_src" "$RUNTOOLS/$_f" || { log "ABORT: cp $_f"; return 1; }
        chmod 644 "$RUNTOOLS/$_f"
    done
    # zygote 0.3 and the C client, sha-gated (staged for both arms; plain never uses them)
    cp "/root/k43-tools/zygote-0.3.py" "$ZYG_03" || { log "ABORT: cp zygote 0.3"; return 1; }
    chmod 644 "$ZYG_03"
    _s03=$(sha256sum "$ZYG_03" | awk '{print $1}')
    [ "$_s03" = "$SHA_03" ] || { log "ABORT: zygote 0.3 sha mismatch: $_s03"; return 1; }
    cp "/root/k42carm-tools/sugar-activity3-c" "$ZYG_CLIENT_C" || { log "ABORT: cp c client"; return 1; }
    chmod 755 "$ZYG_CLIENT_C"
    _sc=$(sha256sum "$ZYG_CLIENT_C" | awk '{print $1}')
    [ "$_sc" = "$SHA_C" ] || { log "ABORT: c client sha mismatch: $_sc"; return 1; }
    head -c 4 "$ZYG_CLIENT_C" | grep -q "ELF" || { log "ABORT: c client is not an ELF"; return 1; }
    log "staged shas verified (zygote 0.3 $SHA_03 / c client $SHA_C)"
    rm -f /tmp/k45-zygote-0.3.log /tmp/.k45-zstart.out
    python3 "$RUNTOOLS/session_env.py" "$SESS_ENV" >> "$LOG" 2>&1
    _rc=$?
    [ "$_rc" = 0 ] || { log "ABORT: session_env.py rc=$_rc (no session up?)"; return 1; }
    chmod 644 "$SESS_ENV" 2>/dev/null
    log "session env written to $SESS_ENV"
    # gate: the window counter must run as the SESSION USER (K8's first-run lesson)
    _wc=$(su -s /bin/sh "$SESSUSER" -c "cd $SESS_HOME; set -a; [ -f $SESS_ENV ] && . $SESS_ENV; set +a; python3 $RUNTOOLS/win_count.py" 2>&1 | tail -1)
    case "$_wc" in
        COUNT*) log "win_count gate PASS as olpc: $_wc" ;;
        *) log "ABORT: win_count as olpc failed: $_wc"; return 1 ;;
    esac
    # A-411 §4: boot->session seconds and Xorg CPU (read-only)
    _jpid=""
    for _p in /proc/[0-9]*; do
        tr '\0' ' ' < "$_p/cmdline" 2>/dev/null | grep -q "jarabe.main" || continue
        _jpid=${_p#/proc/}; break
    done
    if [ -n "$_jpid" ]; then
        _st=$(awk '{print $22}' "/proc/$_jpid/stat" 2>/dev/null)
        _hz=$(getconf CLK_TCK 2>/dev/null || echo 100)
        log "A-411 §4: session (jarabe.main pid $_jpid) started ${_st:+$(awk -v a="$_st" -v h="$_hz" 'BEGIN{printf "%.1f", a/h}')}s after boot"
    fi
    arm_set "$_arm" || return 1
    if [ "$_arm" = c ]; then
        verify_zygote || { stop_zygote; return 1; }
        _xpid=""
        for _p in /proc/[0-9]*; do
            tr '\0' ' ' < "$_p/cmdline" 2>/dev/null | grep -q "Xorg :0" || continue
            _xpid=${_p#/proc/}; break
        done
        [ -n "$_xpid" ] && log "A-411 §4: Xorg pid $_xpid CPU at zygote-LISTENING: $(awk '{printf "%.2f", ($14+$15)/100}' "/proc/$_xpid/stat" 2>/dev/null)s; zygote start=${ZSTART_S}s"
    fi
    _xpid=""
    for _p in /proc/[0-9]*; do
        tr '\0' ' ' < "$_p/cmdline" 2>/dev/null | grep -q "Xorg :0" || continue
        _xpid=${_p#/proc/}; break
    done
    [ -n "$_xpid" ] && log "A-411 §4: Xorg pid $_xpid CPU at pre end: $(awk '{printf "%.2f", ($14+$15)/100}' "/proc/$_xpid/stat" 2>/dev/null)s"
    log "PRE DONE ($_arm)"
    return 0
}

phase_capacity() {  # $1 = plain|c
    _arm=$1
    [ "$_arm" = plain ] || [ "$_arm" = c ] || { echo "usage: k45-run.sh capacity <plain|c>"; return 2; }
    log "=== capacity ($_arm): open 6, leave open, measure after each ==="
    local_csv="$K45_OUT/cap-$_arm.csv"
    echo "$CAPHDR" > "$local_csv"
    arm_set "$_arm" || return 1
    _oom_base=$(oom_count)
    log "capacity ($_arm): OOM baseline lines=$_oom_base"
    _fails=0
    for _act in $ACTS6; do
        launch_act "$_act" "$_arm"
        _rc=$?
        measure
        _note=""
        if [ "$_rc" = 3 ]; then
            echo "$_act,$_arm,NA,NA,NA,NA,$MV_MEMAVAIL,$MV_SHMEM,$MV_SUNRECL,$MV_PSWPOUT,$MV_ZPSS,$MV_OOM,$MV_CALCW,zygote-down" >> "$local_csv"
            log "STOP: zygote down mid-capacity (A-261)"
            return 1
        fi
        if [ "$_rc" = 2 ]; then
            # no window within 60 s: either the launch is over 60 s or the
            # activity died on the way up -- either way the arm stops (task
            # stop condition: first OOM or a launch over 60 s)
            echo "$_act,$_arm,NA,$LP_HIT,NA,NA,$MV_MEMAVAIL,$MV_SHMEM,$MV_SUNRECL,$MV_PSWPOUT,$MV_ZPSS,$MV_OOM,$MV_CALCW,no-window" >> "$local_csv"
            log "STOP: $_act $_arm: no MAPPED within ${XLT_TIMEOUT}s (over 60 s or crash)"
            return 1
        fi
        if [ "$_rc" != 0 ]; then
            _fails=$((_fails+1))
            echo "$_act,$_arm,NA,$LP_HIT,NA,NA,$MV_MEMAVAIL,$MV_SHMEM,$MV_SUNRECL,$MV_PSWPOUT,$MV_ZPSS,$MV_OOM,$MV_CALCW,$LP_FAIL" >> "$local_csv"
            log "FAIL $_act $_arm: $LP_FAIL (consecutive=$_fails)"
            if [ "$_fails" -ge 2 ]; then log "STOP: 2 consecutive failures (rule)"; return 1; fi
            continue
        fi
        _fails=0
        echo "$_act,$_arm,$LP_S,$LP_HIT,$LP_ACT,$LP_CPU,$MV_MEMAVAIL,$MV_SHMEM,$MV_SUNRECL,$MV_PSWPOUT,$MV_ZPSS,$MV_OOM,$MV_CALCW,ok" >> "$local_csv"
        log "capacity $_act: s=$LP_S hit=$LP_HIT memavail=${MV_MEMAVAIL}kB shmem=${MV_SHMEM}kB unrecl=${MV_SUNRECL}kB pswpout=${MV_PSWPOUT} zypss=${MV_ZPSS} oom=$_oom_base->$MV_OOM calcwin=$MV_CALCW"
        if [ "$MV_OOM" -gt "$_oom_base" ]; then
            log "STOP: OOM line appeared after $_act (dmesg)"
            return 1
        fi
    done
    log "capacity ($_arm) DONE: all ${ACTS6} launched; Calculate window=$(win_count Calculate)"
    return 0
}

phase_leak() {
    log "=== leak: plain arm, Calculate open/close x40 ==="
    local_csv="$K45_OUT/leak-plain.csv"
    echo "$LEAKHDR" > "$local_csv"
    arm_set plain || return 1
    _oom_base=$(oom_count)
    leak_measure_row() {  # $1=cycle -> appends a row (after sync+drop_caches)
        sync
        echo 3 > /proc/sys/vm/drop_caches 2>/dev/null || log "WARN: drop_caches failed"
        sleep 2
        measure
        _jar=$(pss_of "jarabe.main")
        _xor=$(pss_of "Xorg :0")
        _dbu=$(pss_of "dbus-daemon --syslog --fork")
        _dat=$(pss_of "datastore-service")
        _tmp=$(du -s /tmp 2>/dev/null | awk '{print $1}')
        _run=$(du -s /run 2>/dev/null | awk '{print $1}')
        echo "$1,$MV_MEMAVAIL,$MV_SHMEM,$MV_SUNRECL,$MV_PSWPOUT,$_jar,$_xor,$_dbu,$_dat,$_tmp,$_run,$MV_OOM" >> "$local_csv"
        log "leak cycle $1: memavail=${MV_MEMAVAIL}kB shmem=${MV_SHMEM}kB unrecl=${MV_SUNRECL}kB pswpout=${MV_PSWPOUT} jarabe=${_jar}kB xorg=${_xor}kB dbus=${_dbu}kB datastore=${_dat}kB tmp=${_tmp}kB run=${_run}kB oom=$MV_OOM"
    }
    leak_measure_row 0
    _cycle=0
    while [ "$_cycle" -lt 40 ]; do
        launch_act Calculate plain
        _rc=$?
        if [ "$_rc" != 0 ]; then
            log "leak: FAIL cycle $((_cycle+1)): rc=$_rc fail=$LP_FAIL -- stopping"
            echo "$((_cycle+1)),FAIL,,,,,,,,,,,$LP_FAIL" >> "$local_csv"
            return 1
        fi
        stop_act "$LP_CLIENT" "$LP_ACT" "$LP_BID"
        _cycle=$((_cycle+1))
        if [ $((_cycle % 10)) -eq 0 ]; then
            leak_measure_row "$_cycle"
        fi
    done
    log "leak DONE: 40 cycles; OOM baseline=$_oom_base now=$(oom_count)"
    return 0
}

phase_teardown() {
    log "=== teardown ==="
    arm_mounted && { umount "$MOUNTPT" 2>/dev/null || log "WARN: umount failed"; }
    stop_zygote
    if arm_mounted; then log "WARN: bind mount STILL present"; else log "bind mount gone"; fi
    if [ -S "$ZYG_SOCKET" ]; then log "WARN: socket still present"; else log "socket gone"; fi
    _sc=$(sha256sum "$MOUNTPT" 2>/dev/null | awk '{print $1}')
    if [ "$_sc" = "$SHA_C" ]; then log "WARN: $MOUNTPT is still the C client"; else log "stock $MOUNTPT in place (sha $_sc)"; fi
    _bid=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)
    log "teardown bootid: $_bid"
    log "teardown done"
    return 0
}

phase_status() {
    echo "mounted: $(arm_mounted && echo yes || echo no)"
    _zp=$(zyg_pid)
    if [ -n "$_zp" ]; then echo "zygote: up pid $_zp ver=$(zyg_ver)"; else echo "zygote: down"; fi
    echo "socket: $([ -S "$ZYG_SOCKET" ] && echo up || echo none)"
    for _c in "$K45_OUT"/cap-*.csv "$K45_OUT"/leak-*.csv; do
        [ -f "$_c" ] && echo "$(basename "$_c"): $(wc -l < "$_c") lines"
    done
    tail -5 "$LOG" 2>/dev/null
}

case "$1" in
    pre)       phase_pre "$2" ;;
    capacity)  phase_capacity "$2" ;;
    leak)      phase_leak ;;
    teardown)  phase_teardown ;;
    status)    phase_status ;;
    *)         echo "usage: k45-run.sh pre <plain|c>|capacity <plain|c>|leak|teardown|status"; exit 2 ;;
esac
