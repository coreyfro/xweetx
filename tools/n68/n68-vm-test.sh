#!/bin/bash
# n68-vm-test.sh — N68: zygote 0.3 on a VM, preload GTK too (A-268). Runs on SMARTY.
#
# Boots a THROWAWAY COPY of the N58-A v02share disks with -snapshot (the N58
# work dir — kept for N49 per A-264 §4 — is never modified), stages PLAIN
# zygote.py 0.3 + the sugar-activity3 client + xlaunchtime.py into the guest,
# starts the zygote with jarabe's environment (including LOAD_TIME_ENV so the
# first launch is a hit, per A-268/N65), then:
#   (1) verifies the preload audit — PRELOAD-COMPLETE module count, AUDIT
#       socket_fds/named_sockets/threads, and NO restarting/GTK-PRELOAD line
#       (if the image's newer Pango starts a thread it falls back by itself:
#       we name that and stop, per A-268 §1 / N68 step 1);
#   (2) launches Calculate and Write ONCE each through it with xlaunchtime.py
#       to confirm the fork-with-threads hang (D100) is gone (MAPPED).
# Stops the VM. Read-only w.r.t. every committed artifact and the N58 pair.
#
# Usage: n68-vm-test.sh [all|prep|boot|stage|session|run|collect|down|status]
# Phases run in order when you say "all"; individual phases for debugging.
# State lives in $WORK (smarty ~/n68-vm); logs in $WORK/out/.
set -u

WORK=$HOME/n68-vm
SRC=$HOME/n58-vm-a                      # read-only source (N58 pair A)
PORT=${N68_PORT:-2271}                  # free mgmt port
MEM=256                                 # XO-1's real RAM (N58 harness)
VAR618=${N68_KERNEL:-$HOME/d74/kernels/var-618-vm.xo1}
TOOLS=$HOME/n68                         # zygote.py 0.3 + client + timer (mirrored from the Pi)
SESSUSER=olpc
D=/tmp/n68                              # staging dir in the guest
ACTS="Calculate Write"
XLT_TIMEOUT=90
BOOT_WAIT=300
SESS_WAIT=240

mkdir -p "$WORK/out"
LOG="$WORK/run.log"
log() { echo "$(date +%H:%M:%S) $*" | tee -a "$LOG"; }

vt() { ssh -o BatchMode=yes -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile="$WORK/known_hosts" -o ConnectTimeout=8 \
        -p "$PORT" root@127.0.0.1 "$@"; }
guser() { vt "su -s /bin/sh $SESSUSER -c \"$1\""; }   # run as session user

qemu_running() { [ -f "$WORK/qemu.pid" ] && kill -0 "$(cat "$WORK/qemu.pid")" 2>/dev/null; }
guptime() { vt "awk '{printf \"%.2f\", \$1}' /proc/uptime"; }

prep() {
    [ -d "$SRC" ] || { log "prep: $SRC missing"; return 1; }
    [ -f "$VAR618" ] || { log "prep: kernel $VAR618 missing"; return 1; }
    for f in rootfs.img boot.img home.img; do
        [ -f "$SRC/$f" ] || { log "prep: $SRC/$f missing"; return 1; }
        [ -f "$WORK/$f" ] || { log "prep: copying $f"; cp -a "$SRC/$f" "$WORK/$f" || return 1; }
    done
    # known_hosts fresh for this port
    rm -f "$WORK/known_hosts"
    log "prep: ok (disks copied, $WORK)"
}

boot() {
    qemu_running && { log "boot: already up (pid $(cat "$WORK/qemu.pid"))"; return 0; }
    log "boot: qemu up on :$PORT (-snapshot; disks unmodified)"
    nohup qemu-system-i386 -M pc -cpu pentium2 -m "$MEM" -smp 1 \
        -kernel "$VAR618" \
        -append "console=ttyS0,115200 root=/dev/vda rw rootwait loglevel=4" \
        -snapshot \
        -drive file="$WORK/rootfs.img",format=raw,if=virtio \
        -drive file="$WORK/boot.img",format=raw,if=virtio \
        -drive file="$WORK/home.img",format=raw,if=virtio \
        -netdev "user,id=nMgmt,hostfwd=tcp:127.0.0.1:$PORT-:22" \
        -device "virtio-net-pci,netdev=nMgmt,mac=52:54:00:68:00:01" \
        -display none -serial "file:$WORK/console.log" \
        -pidfile "$WORK/qemu.pid" \
        > "$WORK/qemu-out.log" 2>&1 &
    echo $! > "$WORK/qemu.pid"
    local end=$(( $(date +%s) + BOOT_WAIT )) up=0
    while [ "$(date +%s)" -lt "$end" ]; do
        if vt true >/dev/null 2>&1; then up=1; break; fi
        sleep 5
    done
    [ "$up" = 1 ] || { log "boot: guest SSH never came up (console: $WORK/console.log)"; return 1; }
    ssh-keyscan -p "$PORT" 127.0.0.1 >> "$WORK/known_hosts" 2>/dev/null || true
    log "boot: SSH up. Guest: $(vt uname -r 2>/dev/null)"
}

stage() {
    vt "mkdir -p $D" || return 1
    local f src
    for f in zygote.py sugar-activity3 xlaunchtime.py; do
        src="$TOOLS/$f"
        [ -f "$src" ] || { log "stage: missing $src"; return 1; }
        vt "cat > $D/$f" < "$src" || return 1
    done
    vt "chmod 755 $D/*.py $D/sugar-activity3; chown -R $SESSUSER $D 2>/dev/null; mkdir -p $D/aroot; chown $SESSUSER $D/aroot" || return 1
    log "stage: tools in guest $D ($(vt "grep -m1 'ZYGOTE_VERSION =' $D/zygote.py" 2>/dev/null | tr -d '\r'))"
}

session() {
    # wait for the Sugar session (jarabe) to be up, then capture its env.
    # LOAD_TIME_ENV vars are included so the zygote starts with Sugar's own
    # language/scaling and the first launch is a hit (A-268 / N65).
    log "session: waiting for jarabe (<= ${SESS_WAIT}s)"
    local end=$(( $(date +%s) + SESS_WAIT )) jpid=""
    while [ "$(date +%s)" -lt "$end" ]; do
        jpid=$(vt 'for p in /proc/[0-9]*; do
            [ "$(cat $p/comm 2>/dev/null)" = "python3" ] || continue
            tr "\0" " " < $p/cmdline 2>/dev/null | grep -q "jarabe.main" || continue
            echo ${p#/proc/}; break; done' 2>/dev/null | tail -1)
        [ -n "$jpid" ] && break
        sleep 5
    done
    [ -n "$jpid" ] || { log "session: jarabe never appeared (console: $WORK/console.log)"; return 1; }
    log "session: jarabe pid $jpid — capturing env"
    vt "tr '\0' '\n' < /proc/$jpid/environ > $D/session.env.raw;
        grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|HOME|USER|LOGNAME|PATH|SUGAR_PROFILE|SUGAR_LOCALEDIR|SHELL|SUGAR_SCALING|LANG|LANGUAGE|LC_ALL|LC_MESSAGES|GSETTINGS_BACKEND|XDG_DATA_DIRS|XDG_CONFIG_HOME)=' $D/session.env.raw > $D/session.env;
        chown $SESSUSER $D/session.env*" || return 1
    local ndisp
    ndisp=$(vt "grep -c DISPLAY $D/session.env" 2>/dev/null)
    [ "${ndisp:-0}" -ge 1 ] || { log "session: no DISPLAY captured — abort"; return 1; }
    log "session: env captured (DISPLAY present)"
}

start_zygote() {
    vt "rm -f $D/zygote.sock $D/zygote.log" || return 1
    guser "cd $D; set -a; . $D/session.env; set +a; nohup python3 $D/zygote.py --socket $D/zygote.sock --log $D/zygote.log </dev/null >/dev/null 2>&1 &" || return 1
    local end=$(( $(date +%s) + 120 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        if vt "grep -q LISTENING $D/zygote.log 2>/dev/null"; then
            log "zygote: $(vt "grep -E 'PRELOAD-COMPLETE|AUDIT|LISTENING|restarting|GTK-PRELOAD' $D/zygote.log | tr '\n' ' '" 2>/dev/null)"
            return 0
        fi
        # A refused-to-serve preload (audit fail) also ends the attempt.
        if vt "grep -q 'refusing to serve' $D/zygote.log 2>/dev/null"; then
            log "zygote: preload AUDIT FAILED — refusing to serve; log:"
            vt "cat $D/zygote.log" 2>/dev/null | tee -a "$LOG"
            return 1
        fi
        sleep 3
    done
    log "zygote: never became ready; log tail:"; vt "tail -8 $D/zygote.log" 2>/dev/null | tee -a "$LOG"
    return 1
}

verify_preload() {
    # N68 step 1: the audit line, the module count, and the absence of a restart.
    log "verify: ---- zygote 0.3 preload audit (N68 step 1) ----"
    local ver mods audit restarts gtkfail
    ver=$(vt "grep -m1 'LISTENING' $D/zygote.log" 2>/dev/null | tr -d '\r')
    mods=$(vt "grep 'PRELOAD-COMPLETE' $D/zygote.log" 2>/dev/null | tr -d '\r')
    audit=$(vt "grep '^.*AUDIT:' $D/zygote.log" 2>/dev/null | tr -d '\r')
    restarts=$(vt "grep -c 'restarting' $D/zygote.log" 2>/dev/null | tr -d '\r')
    gtkfail=$(vt "grep -E 'GTK-PRELOAD (failed|left)' $D/zygote.log" 2>/dev/null | tr -d '\r')
    log "verify: version   : $ver"
    log "verify: preload   : $mods"
    log "verify: audit     : $audit"
    log "verify: restarts  : ${restarts:-0}"
    if [ -n "$gtkfail" ]; then
        log "verify: GTK-PRELOAD fell back (image thread/socket) — the import that did it:"
        log "verify: $gtkfail"
        log "verify: VERDICT: FALLBACK — zygote 0.3 restarted WITHOUT the GTK preload on this image."
    elif [ "${restarts:-0}" = 0 ]; then
        log "verify: VERDICT: PASS — GTK preloaded, one thread, no socket, no restart."
    else
        log "verify: VERDICT: RESTARTED — see the restarting line above."
    fi
}

launch_one() {  # $1=activity name
    local A=$1
    local ACT_DIR BID EXEC XARGS AID AROOT UP0 MAPPED LINE
    ACT_DIR="/usr/share/sugar/activities/$A.activity"
    if ! vt "test -d $ACT_DIR"; then
        ACT_DIR="/home/$SESSUSER/Activities/$A.activity"
        vt "test -d $ACT_DIR" || { log "$A: no activity dir found"; return 1; }
    fi
    BID=$(vt "sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' $ACT_DIR/activity/activity.info 2>/dev/null | head -1" | tr -d '\r')
    EXEC=$(vt "sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' $ACT_DIR/activity/activity.info 2>/dev/null | head -1" | tr -d '\r')
    if [ -z "$BID" ] || [ -z "$EXEC" ]; then
        log "$A: bad activity.info (BID='$BID' EXEC='$EXEC'); first lines:"
        vt "head -6 $ACT_DIR/activity/activity.info 2>/dev/null" | tee -a "$LOG"
        return 1
    fi
    XARGS=$(printf '%s' "$EXEC" | sed 's/^sugar-activity3[[:space:]]*//')
    AID=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
    AROOT="$D/aroot/$A"
    vt "rm -rf $AROOT; mkdir -p $AROOT; chown -R $SESSUSER $AROOT $D" || return 1
    log "$A: BID=$BID exec-args='$XARGS' AID=$AID"

    # 1. timer first (row/K42 rule: READY before t0, nothing polls in-window)
    vt "rm -f $D/xlt-$A.out" || return 1
    guser "cd /home/$SESSUSER; set -a; . $D/session.env; set +a; nohup python3 $D/xlaunchtime.py $BID $XLT_TIMEOUT > $D/xlt-$A.out 2>&1 </dev/null &" || return 1
    local end=$(( $(date +%s) + 30 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        LINE=$(vt "grep READY $D/xlt-$A.out 2>/dev/null" | head -1)
        [ -n "$LINE" ] && break
        sleep 1
    done
    [ -n "$LINE" ] || { log "$A: xlaunchtime never said READY"; return 1; }

    # 2. note uptime at exec, then launch through the zygote client
    UP0=$(guptime)
    guser "cd $ACT_DIR; set -a; . $D/session.env; set +a;
           export SUGAR_BUNDLE_PATH=$ACT_DIR SUGAR_BUNDLE_ID=$BID SUGAR_ACTIVITY_ROOT=$AROOT
           export SUGAR_ZYGOTE_SOCKET=$D/zygote.sock
           nohup python3 $D/sugar-activity3 $XARGS -b $BID -a $AID > $D/launch-$A.log 2>&1 </dev/null &" || return 1

    # 3. wait for MAPPED
    end=$(( $(date +%s) + XLT_TIMEOUT ))
    MAPPED=""
    while [ "$(date +%s)" -lt "$end" ]; do
        MAPPED=$(vt "grep -E '^(MAPPED|TIMEOUT)' $D/xlt-$A.out 2>/dev/null" | head -1)
        [ -n "$MAPPED" ] && break
        sleep 2
    done
    case "$MAPPED" in
        MAPPED*)
            local mt
            mt=$(printf '%s' "$MAPPED" | awk '{print $2}')
            log "$A: READY->MAPPED = $(awk "BEGIN{printf \"%.2f\", $mt - $UP0}") s (uptime at exec $UP0)"
            log "$A: RESULT: MAPPED — the zygote child reached its window (no fork-with-threads hang)." ;;
        TIMEOUT*) log "$A: RESULT: xlaunchtime TIMEOUT — launch failed or window never mapped" ;;
        *) log "$A: RESULT: no MAPPED line ($MAPPED)" ;;
    esac

    # 4. settle, then stop the activity (child pid from the client's hit line)
    sleep 3
    local cpid hit
    hit=$(vt "grep -c 'zygote hit' $D/launch-$A.log 2>/dev/null" | tr -d '\r')
    log "$A: zygote hit lines: ${hit:-0}"
    cpid=$(vt "grep -o 'child pid [0-9]*' $D/launch-$A.log 2>/dev/null | awk '{print \$3}' | head -1")
    if [ -n "$cpid" ]; then
        vt "kill -TERM $cpid 2>/dev/null" || true
        log "$A: stopped (child pid $cpid)"
    else
        log "$A: no child pid line; client log tail:"
        vt "tail -3 $D/launch-$A.log" 2>/dev/null | tee -a "$LOG"
    fi
    sleep 5
}

run() {
    start_zygote || return 1
    verify_preload
    local A
    for A in $ACTS; do launch_one "$A"; done
}

collect() {
    vt "chown -R root $D 2>/dev/null" || true
    local f
    for f in zygote.log launch-Calculate.log launch-Write.log xlt-Calculate.out xlt-Write.out session.env; do
        vt "cat $D/$f 2>/dev/null" > "$WORK/out/$f" 2>/dev/null || true
    done
    log "collect: logs in $WORK/out/ ($(ls -la "$WORK/out" | tail -n +4 | wc -l) files)"
}

down() {
    if qemu_running; then
        kill "$(cat "$WORK/qemu.pid")" 2>/dev/null || true
        sleep 2
        qemu_running && kill -9 "$(cat "$WORK/qemu.pid")" 2>/dev/null || true
        log "down: VM stopped (work dir kept: $WORK; -snapshot => disks unmodified)"
    else
        log "down: VM not running"
    fi
}

status() {
    if qemu_running; then
        echo "VM up: pid $(cat "$WORK/qemu.pid"), port $PORT"
        vt 'echo "guest: $(uname -r), up $(awk "{printf \"%.0f\", \$1}" /proc/uptime)s"' 2>/dev/null || echo "(guest SSH not answering)"
    else
        echo "VM not running (work dir: $WORK)"
    fi
    tail -5 "$LOG" 2>/dev/null
}

case "${1:-all}" in
    prep)    prep ;;
    boot)    prep && boot ;;
    stage)   stage ;;
    session) session ;;
    run)     session && start_zygote && run ;;
    collect) collect ;;
    down)    down ;;
    status)  status ;;
    all)
        prep && boot && stage && session && run && collect
        rc=$?
        [ "${N68_KEEP_VM:-0}" = 1 ] || down
        exit $rc ;;
    *) echo "usage: $0 [all|prep|boot|stage|session|run|collect|down|status]"; exit 2 ;;
esac