#!/bin/sh
# k25-io.sh -- K25: where boot and a launch wait on the real card (.152).
# /proc/diskstats mmcblk0 + /proc/stat around (a) reboot->Home, (b) Calculate,
# (c) Paint launches. BusyBox-ash safe (no bash/timeout/stat on the card).
# Launch shape = K12/d67 instrument (k31-act-run.sh proven): direct launch as
# the session user with the live session env, window census by bundle id.
# usage: k25-io.sh snap TAG | wait-home | launch ACT [N]
set -u
OUT=/root/k25
TOOLS=/home/olpc/k31-tools
SESSUSER=olpc
CSV=$OUT/io.csv
# session.env lives in /tmp, NOT under /root: /root is 700 on this card, so
# olpc cannot traverse it to source the file (K25 attempt 1+2 finding).
# /tmp is TMPFS here -- regenerated fresh at every launch, so that is fine.
SESSION_ENV=/tmp/k25-session.env
mkdir -p "$OUT" 2>/dev/null
# olpc must traverse this dir to source session.env (K25 attempt 1: 700 root
# dir -> "Permission denied" on source; K31 kept session.env under /home/olpc).
chmod 755 "$OUT" 2>/dev/null

if [ ! -f "$CSV" ]; then
    printf 'tag\tuptime_s\tutc\treads\trsectors\trms\twrites\twsectors\twms\tdoing_io_ms\tcpu_user\tcpu_sys\tcpu_idle\tcpu_iowait\tcpu_irq\tcpu_sirq\tcpu_steal\n' > "$CSV"
fi

up() { awk '{print $1}' /proc/uptime; }
as_user() { su -s /bin/sh "$SESSUSER" -c "set -a; . '$SESSION_ENV'; set +a; $1"; }
win_count() { as_user "python3 $TOOLS/win_count.py $1" 2>/dev/null | awk '/^COUNT/{print $2}'; }
log() { echo "[k25 $(up)] $*" >> "$OUT/run.log"; echo "[k25 $(up)] $*"; }

snap() {
    TAG=${1:?tag required}
    DS=$(awk '$3=="mmcblk0"' /proc/diskstats)
    echo "[snap $TAG raw diskstats] $DS" >> "$OUT/run.log"
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$TAG" "$(up)" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
        "$(printf '%s\n' "$DS" | awk '{print $4}')" \
        "$(printf '%s\n' "$DS" | awk '{print $6}')" \
        "$(printf '%s\n' "$DS" | awk '{print $7}')" \
        "$(printf '%s\n' "$DS" | awk '{print $8}')" \
        "$(printf '%s\n' "$DS" | awk '{print $10}')" \
        "$(printf '%s\n' "$DS" | awk '{print $11}')" \
        "$(printf '%s\n' "$DS" | awk '{print $13}')" \
        "$(awk '/^cpu /{print $2"\t"$4"\t"$5"\t"$6"\t"$7"\t"$8"\t"$9}' /proc/stat)" \
        >> "$CSV"
}

wait_home() {
    # Session up = the proven session_env.py scan finds sugar-session/jarabe.
    W=0
    while [ $W -lt 100 ]; do
        if python3 "$TOOLS/session_env.py" "$SESSION_ENV" >/dev/null 2>&1; then
            break
        fi
        sleep 3
        W=$((W+1))
    done
    chmod 644 "$SESSION_ENV" 2>/dev/null
    snap SESSION-UP
    # IO quiescence: two samples 6 s apart with equal sectors-read AND equal
    # ms-doing-IO (Home painted; nothing else loading).
    Q=0
    while [ $Q -lt 20 ]; do
        A=$(awk '$3=="mmcblk0"{print $6" "$13}' /proc/diskstats)
        sleep 6
        B=$(awk '$3=="mmcblk0"{print $6" "$13}' /proc/diskstats)
        [ "$A" = "$B" ] && break
        Q=$((Q+1))
    done
    snap HOME-STABLE
    dd if=/dev/fb0 of="$OUT/home.raw" bs=4320000 count=1 2>/dev/null
    log "wait-home done: session-up loop ${W}, quiescence loops ${Q}"
}

launch() {
    ACT=${1:?Calculate|Paint}
    N=${2:-1}
    BUNDLE=/usr/share/sugar/activities/$ACT.activity
    INFO=$BUNDLE/activity/activity.info
    BID=$(sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' "$INFO" | head -1)
    EXEC=$(sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' "$INFO" | head -1)
    ARGS=$(printf '%s' "$EXEC" | sed 's/^sugar-activity3[[:space:]]*//')
    AID=$(sed -n 's/^activity_id[[:space:]]*=[[:space:]]*//p' "$INFO" | head -1)
    case "$AID" in
        ''|*[!0-9A-Za-z]*) AID=$(printf '%s%s' "$(date +%s)" "$$" | sha1sum | cut -d' ' -f1) ;;
    esac
    # Regenerate the session env fresh at every launch (K31 lesson: a stale
    # session.env carried a dead dbus socket); verify it is usable by olpc.
    python3 "$TOOLS/session_env.py" "$SESSION_ENV" >/dev/null 2>&1 \
        || { log "FAIL: session_env.py found no live session"; return 4; }
    chmod 644 "$SESSION_ENV" 2>/dev/null
    if ! as_user 'true' >/dev/null 2>&1; then
        log "FAIL: session env not usable by $SESSUSER (check dir/file modes)"
        return 4
    fi
    HOME_=$(as_user 'echo $HOME')
    AROOT="$HOME_/.sugar/default/$BID"
    as_user "mkdir -p '$AROOT/instance' '$AROOT/data' '$AROOT/tmp'" >/dev/null 2>&1

    snap "PRE-$ACT-$N"
    T_LAUNCH=$(up)
    as_user "cd '$BUNDLE' && export SUGAR_BUNDLE_PATH='$BUNDLE' SUGAR_BUNDLE_ID='$BID' SUGAR_ACTIVITY_ROOT='$AROOT' && export PATH='$BUNDLE/bin:\$PATH' && exec /usr/bin/python3 /usr/bin/sugar-activity3 $ARGS -b '$BID' -a '$AID'" >> "$OUT/$ACT-launch-$N.log" 2>&1 &
    CPID=""
    W=0
    while [ $W -lt 15 ]; do
        for P in /proc/[0-9]*; do
            PID=${P#/proc/}
            [ "$(cat /proc/$PID/comm 2>/dev/null)" = "python3" ] || continue
            tr '\0' ' ' < /proc/$PID/cmdline 2>/dev/null | grep -q -- " -b $BID" || continue
            CPID=$PID
            break
        done
        [ -n "$CPID" ] && break
        sleep 1
        W=$((W+1))
    done
    log "launched act=$ACT bid=$BID cpid=${CPID:-unfound} t=$T_LAUNCH"

    W=0
    NN=0
    while [ $W -lt 60 ]; do
        NN=$(win_count "$BID")
        [ "${NN:-0}" -ge 1 ] 2>/dev/null && break
        sleep 2
        W=$((W+1))
    done
    T_WINDOW=$(up)
    snap "WIN-$ACT-$N"
    WALL=$(awk -v a="$T_LAUNCH" -v b="$T_WINDOW" 'BEGIN{printf "%.2f", b-a}')
    log "window-up act=$ACT wall=${WALL}s attempts=$W count=${NN:-0}"
    if [ "${NN:-0}" -lt 1 ] 2>/dev/null; then
        log "TIMEOUT waiting for window act=$ACT"
        [ -n "$CPID" ] && kill $CPID 2>/dev/null
        return 3
    fi

    if [ -n "$CPID" ]; then
        kill $CPID 2>/dev/null
        W=0
        while [ $W -lt 10 ] && [ -d /proc/$CPID ]; do sleep 1; W=$((W+1)); done
        [ -d /proc/$CPID ] && { kill -9 $CPID 2>/dev/null; sleep 2; }
    fi
    sleep 5
    snap "POST-$ACT-$N"
    log "DONE act=$ACT run$N wall=${WALL}s"
}

case "${1:-}" in
    snap) snap "${2:?}" ;;
    wait-home) wait_home ;;
    launch) launch "${2:?}" "${3:-1}" ;;
    *) echo "usage: k25-io.sh snap TAG | wait-home | launch ACT [N]"; exit 2 ;;
esac