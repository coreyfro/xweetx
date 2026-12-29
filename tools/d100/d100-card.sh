#!/bin/sh
# d100-card.sh -- D100: the phase table on the real XO-1 (.152), A-267 §6.
# Runs as ROOT on the card. BusyBox-ash safe: no bash, no timeout, no stat.
#
# Minimal, tmpfs-only (nothing persistent written to the card):
#   identity gate (rule 8) -> lock -> session env -> probe zygote + gate ->
#   ONE Calculate + ONE Write through it (xlaunchtime bracket, K42 row shape) ->
#   collect [D100] phase log + MAPPED + child CPU -> teardown -> unlock.
#
# A deadlocked/timed-out child is logged, killed, and the run moves on once
# (rule 7). The phase table is built from the collected [D100] logs off-card.
set -u
OUT=/tmp/d100-out
TOOLS=/tmp/d100-tools
SESSUSER=olpc
SESS_HOME=/home/olpc
SESS_ENV=/tmp/.d100-session.env
ZYG_SOCKET=/tmp/d100-zygote.sock
ZYG_LOG=/tmp/d100-zygote.log
LOCK_WHY="${D100_LOCK_WHY:-cron-0300 D100 phase table A-267}"
LOG=$OUT/run.log
mkdir -p "$OUT"
chown "$SESSUSER" "$OUT" 2>/dev/null   # root umask 077: olpc must write xlt-*.out / launch-*.log here
chmod 777 "$OUT" 2>/dev/null
log() { echo "$(date +%H:%M:%S) $*" | tee -a "$LOG"; }
unlock() { xo-lock release systems >/dev/null 2>&1; }
fail() { log "FATAL: $*"; unlock; exit 1; }

# 0. identity (rule 8) -- before any writing command
[ "$(uname -m)" = i586 ] || fail "not i586"
[ -x /usr/sbin/xo-kernel ] || fail "no /usr/sbin/xo-kernel"
ip -4 -o addr 2>/dev/null | grep -q '192\.168\.3\.152/' || fail "IP mismatch"
log "identity ok (i586, xo-kernel, 192.168.3.152)"

# 1. lock (this session holds it; TTL is the safety net if we are killed)
xo-lock show 2>&1 | head -1 | tee -a "$LOG"
xo-lock take systems "$LOCK_WHY" --ttl 90 >/dev/null 2>&1 || fail "lock take failed (held by someone else?)"
log "lock taken (systems, ttl 90)"

# 2. tools staged from the Pi?
for f in d100probe.py zygote-d100.py zygote.py sugar-activity3 xlaunchtime.py; do
    [ -f "$TOOLS/$f" ] || fail "missing $TOOLS/$f (stage from the Pi first)"
done
chmod 755 "$TOOLS" 2>/dev/null          # root umask is 077: the dir itself needs it
chmod 755 "$TOOLS"/* 2>/dev/null
log "tools present"

# 3. session env from the running jarabe (the card's X needs no xauth here)
JPID=$(ps 2>/dev/null | awk '/jarabe\.main/ && !/awk/ {print $1; exit}')
[ -n "$JPID" ] || fail "no jarabe session running"
tr '\0' '\n' < "/proc/$JPID/environ" 2>/dev/null \
  | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|HOME|USER|LOGNAME|PATH|SUGAR_PROFILE|SHELL)=' > "$SESS_ENV"
chown "$SESSUSER" "$SESS_ENV" 2>/dev/null
chmod 644 "$SESS_ENV" 2>/dev/null
log "session env from jarabe $JPID ($(grep -c = "$SESS_ENV") vars)"

# 4. probe zygote + gate (PRELOAD-COMPLETE + D100-PROBE-INSTALLED)
rm -f "$ZYG_SOCKET" "$ZYG_LOG"
su -s /bin/sh "$SESSUSER" -c "cd $SESS_HOME; set -a; . $SESS_ENV; set +a; nohup python3 $TOOLS/zygote-d100.py --socket $ZYG_SOCKET --log $ZYG_LOG </dev/null >/dev/null 2>&1 &"
g=0
while [ $g -lt 90 ]; do
    grep -q D100-PROBE-INSTALLED "$ZYG_LOG" 2>/dev/null && break
    sleep 3; g=$((g+3))
done
if ! grep -q D100-PROBE-INSTALLED "$ZYG_LOG" 2>/dev/null; then
    log "zygote gate FAILED; log tail:"; tail -5 "$ZYG_LOG" 2>/dev/null | tee -a "$LOG"
    unlock; exit 1
fi
grep -E 'PRELOAD-COMPLETE|D100-PROBE|probe installed' "$ZYG_LOG" | tee -a "$LOG"
log "zygote up, probe installed (gate passed after ${g}s)"

# 5. one launch through the zygote, bracketed by xlaunchtime (K42 row shape)
do_launch() {
    act=$1; bid=$2; class=$3
    aroot=/tmp/d100-aroot-$act
    rm -rf "$aroot"; mkdir -p "$aroot"; chown -R "$SESSUSER" "$aroot" 2>/dev/null
    aid=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
    actdir=/usr/share/sugar/activities/$act.activity
    [ -d "$actdir" ] || { log "$act: no bundle dir $actdir"; return 1; }
    # timer first; wait for its READY line
    su -s /bin/sh "$SESSUSER" -c "cd $SESS_HOME; set -a; . $SESS_ENV; set +a; nohup python3 $TOOLS/xlaunchtime.py $bid 110 > $OUT/xlt-$act.out 2>&1 </dev/null &"
    r=0
    while [ $r -lt 30 ]; do grep -q READY "$OUT/xlt-$act.out" 2>/dev/null && break; sleep 1; r=$((r+1)); done
    grep -q READY "$OUT/xlt-$act.out" 2>/dev/null || { log "$act: timer never READY"; return 1; }
    eu=$(cut -d' ' -f1 /proc/uptime)
    # launch the client; the child's [D100] lines land in the launch log
    su -s /bin/sh "$SESSUSER" -c "cd $actdir; set -a; . $SESS_ENV; set +a; export SUGAR_BUNDLE_PATH=$actdir SUGAR_BUNDLE_ID=$bid SUGAR_ACTIVITY_ROOT=$aroot SUGAR_ZYGOTE_SOCKET=$ZYG_SOCKET; nohup python3 $TOOLS/sugar-activity3 $class -b $bid -a $aid > $OUT/launch-$act.log 2>&1 </dev/null &"
    # block on the timer (no polling of the launch itself between exec and MAPPED)
    m=""; w=0
    while [ $w -lt 120 ]; do
        m=$(grep -E '^(MAPPED|TIMEOUT)' "$OUT/xlt-$act.out" 2>/dev/null | head -1)
        [ -n "$m" ] && break
        sleep 3; w=$((w+3))
    done
    mu=$(echo "$m" | awk '{print $2}')
    cpid=$(sed -n 's/.*child pid \([0-9]*\).*/\1/p' "$OUT/launch-$act.log" 2>/dev/null | head -1)
    dlines=$(grep -c '^\[D100\]' "$OUT/launch-$act.log" 2>/dev/null)
    if [ -n "$mu" ]; then
        delta=$(awk "BEGIN{printf \"%.3f\", $mu - $eu}")
    else
        delta=NA
    fi
    log "$act: result=${m:-<none>} exec_uptime=$eu mapped_uptime=${mu:-NA} launch_s=$delta child=${cpid:-?} d100_lines=$dlines"
    if [ -n "$cpid" ] && [ -r "/proc/$cpid/stat" ]; then
        cpu=$(awk '{print ($14+$15)/100}' "/proc/$cpid/stat" 2>/dev/null)
        log "$act: child cpu_s=${cpu:-NA}"
    fi
    [ -n "$cpid" ] && kill -TERM "$cpid" 2>/dev/null
    sleep 2
    return 0
}

do_launch Calculate org.laptop.Calculate calculate.Calculate
do_launch Write org.laptop.AbiWordActivity AbiWordActivity.AbiWordActivity

# 6. teardown + unlock
zp=$(ps 2>/dev/null | awk '/zygote-d100/ && !/awk/ {print $1; exit}')
[ -n "$zp" ] && kill -TERM "$zp" 2>/dev/null
log "zygote stopped"
unlock
log "DONE -- outputs in $OUT (run.log, launch-*.log, xlt-*.out, zygote.log)"
