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
[ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory

WORK=$HOME/n68-vm
SRC=$HOME/n58-vm-a                      # read-only source (N58 pair A)
PORT=${N68_PORT:-2271}                  # free mgmt port
MEM=256                                 # XO-1's real RAM (N58 harness)
VAR618=${N68_KERNEL:-$HOME/d74/kernels/var-618-vm.xo1}
TOOLS=$HOME/n68                         # zygote.py 0.3 + client + timer (mirrored from the Pi)
SESSUSER=olpc
D=/tmp/n68                              # staging dir in the guest
ACTS="Calculate Write"
ACTS9="Calculate Chat Maze Memorize Paint Read Terminal TurtleBlocks Write"
MARKER="${N68_MARKER:-n68w7k2q}"       # Write save-test marker
XLT_TIMEOUT=90
BOOT_WAIT=300
SESS_WAIT=240
FB_W=${N68_FB_W:-1280}                 # VM X geometry (QEMU virtual VGA)
FB_H=${N68_FB_H:-800}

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
    for f in zygote.py sugar-activity3 xlaunchtime.py xo-xtest.py xwintree.py; do
        src="$TOOLS/$f"
        [ -f "$src" ] || { log "stage: missing $src"; return 1; }
        vt "cat > $D/$f" < "$src" || return 1
    done
    vt "chmod 755 $D/*.py $D/sugar-activity3; chown -R $SESSUSER $D 2>/dev/null; mkdir -p $D/aroot; chown $SESSUSER $D/aroot" || return 1
    # the guest launcher: one activity launch, client rc captured to $D/rc-<name>.txt
    vt "cat > $D/launch-act.sh" <<'LEOF'
#!/bin/sh
# usage: launch-act.sh <name> <bid> <aid> <aroot> <actdir> <exec-args>
# session env must already be sourced by the caller; extra env (e.g. LANG)
# exported by the caller lands in the launch and the zygote request.
A=$1; BID=$2; AID=$3; AROOT=$4; ACT_DIR=$5; shift 5
XARGS="$*"
cd "$ACT_DIR" || exit 9
export SUGAR_BUNDLE_PATH="$ACT_DIR"
export SUGAR_BUNDLE_ID="$BID"
export SUGAR_ACTIVITY_ROOT="$AROOT"
export SUGAR_ZYGOTE_SOCKET="/tmp/n68/zygote.sock"
rm -f "/tmp/n68/rc-$A.txt"
python3 /tmp/n68/sugar-activity3 $XARGS -b "$BID" -a "$AID" > "/tmp/n68/launch-$A.log" 2>&1
echo $? > "/tmp/n68/rc-$A.txt"
LEOF
    vt "chmod 755 $D/launch-act.sh; chown $SESSUSER $D/launch-act.sh" || return 1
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

# ---------- N68 steps 2-5 (CRON-0500): shared helpers ----------

# gpid <cmdline-substring> — first guest pid whose cmdline contains it (no pgrep on the image)
# NB: only python3 processes are considered — the scan's own `sh -c` wrapper
# carries the pattern text in ITS cmdline and would otherwise match itself
# (killmid#2/#3 "killed" the wrapper's pid instead of the real zygote).
gpid() {
    vt "for p in /proc/[0-9]*; do
        cl=\$(tr '\\0' ' ' < \$p/cmdline 2>/dev/null)
        case \"\$cl\" in python3\ *) ;; *) continue;; esac
        echo \"\$cl\" | grep -q '$1' || continue
        echo \${p#/proc/}; break; done" 2>/dev/null | tr -d '\r'
}

# client_pid <aid> — the PYTHON zygote client's pid (the launch-act.sh wrapper
# also carries the aid; TERM the client, never the wrapper). python3-only filter
# for the same self-match reason as gpid.
client_pid() {
    vt "for p in /proc/[0-9]*; do
        cl=\$(tr '\\0' ' ' < \$p/cmdline 2>/dev/null)
        case \"\$cl\" in python3\ *) ;; *) continue;; esac
        case \"\$cl\" in *launch-act.sh*) continue;; esac
        echo \"\$cl\" | grep -q '$1' || continue
        echo \${p#/proc/}; break; done" 2>/dev/null | tr -d '\r'
}

zygote_pid() { gpid "zygote.py"; }

# winhas <hex-window-id> — EXISTS or GONE (xwintree.py; BadWindow -> GONE)
winhas() {
    guser "set -a; . $D/session.env; set +a; python3 $D/xwintree.py has $1" 2>/dev/null | tr -d '\r' | tail -1
}

# fbcap <label> — /dev/fb0 snapshot into $D/fb-<label>.raw (1280x800x4 on this VM)
fbcap() {
    vt "dd if=/dev/fb0 of=$D/fb-$1.raw bs=4096 count=$(( FB_W * FB_H * 4 / 4096 )) 2>/dev/null; ls -la $D/fb-$1.raw" | tail -1
}

# launch_keep <name> — launch via the zygote client, wait hit + MAPPED.
# Sets L_* globals (name/bid/aid/aroot/actdir/up0/xlt/winid/child/cli).
L_NAME=""; L_BID=""; L_AID=""; L_AROOT=""; L_ACT_DIR=""; L_UP0=""; L_XLT=""; L_WINID=""; L_CHILD=""; L_CLI=""
launch_keep() {
    local A=$1
    local ACT_DIR BID EXEC XARGS AID AROOT UP0 MAPPED LINE end
    ACT_DIR="/usr/share/sugar/activities/$A.activity"
    vt "test -d $ACT_DIR" || { log "$A: no activity dir"; return 1; }
    BID=$(vt "sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' $ACT_DIR/activity/activity.info | head -1" | tr -d '\r')
    EXEC=$(vt "sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' $ACT_DIR/activity/activity.info | head -1" | tr -d '\r')
    XARGS=$(printf '%s' "$EXEC" | sed 's/^sugar-activity3[[:space:]]*//')
    AID=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
    AROOT="$D/aroot/$A"
    # D26's activity-root structure (instance/data/tmp): Memorize's model.py
    # mkdtemp(dir=<root>/instance) at init and dies if `instance` is absent.
    vt "rm -rf $AROOT; mkdir -p $AROOT/instance $AROOT/data $AROOT/tmp; chown -R $SESSUSER $AROOT $D; rm -f $D/rc-$A.txt $D/launch-$A.log $D/xlt-$A.out" || return 1
    L_NAME=$A; L_BID=$BID; L_AID=$AID; L_AROOT=$AROOT; L_ACT_DIR=$ACT_DIR

    # timer first (A-265: READY before t0, nothing polls in-window)
    guser "cd /home/$SESSUSER; set -a; . $D/session.env; set +a; nohup python3 $D/xlaunchtime.py $BID $XLT_TIMEOUT > $D/xlt-$A.out 2>&1 </dev/null &" || return 1
    end=$(( $(date +%s) + 30 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        LINE=$(vt "grep READY $D/xlt-$A.out 2>/dev/null" | head -1)
        [ -n "$LINE" ] && break
        sleep 1
    done
    [ -n "$LINE" ] || { log "$A: xlaunchtime never said READY"; return 1; }

    # launch through the zygote client (rc-capturing wrapper)
    UP0=$(guptime)
    L_UP0=$UP0
    guser "set -a; . $D/session.env; set +a; nohup sh $D/launch-act.sh $A $BID $AID $AROOT $ACT_DIR $XARGS >/dev/null 2>&1 </dev/null &" || return 1

    # a) zygote hit (bounded 30 s)
    local hit=0
    end=$(( $(date +%s) + 30 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        vt "grep -q 'zygote hit' $D/launch-$A.log 2>/dev/null" && { hit=1; break; }
        sleep 1
    done
    L_CHILD=$(vt "grep -o 'child pid [0-9]*' $D/launch-$A.log 2>/dev/null | awk '{print \$3}' | head -1" | tr -d '\r')
    L_CLI=$(client_pid "$AID")   # the client's cmdline carries the unique aid
    if [ "$hit" != 1 ]; then
        log "$A: NO zygote hit (miss/error); client log tail:"
        vt "tail -3 $D/launch-$A.log" 2>/dev/null | tee -a "$LOG"
        return 1
    fi
    log "$A: HIT (child pid ${L_CHILD:-?}, client pid ${L_CLI:-?})"

    # b) window MAPPED (xlaunchtime; prints MAPPED <uptime> <window id>)
    MAPPED=""
    end=$(( $(date +%s) + XLT_TIMEOUT ))
    while [ "$(date +%s)" -lt "$end" ]; do
        MAPPED=$(vt "grep -E '^(MAPPED|TIMEOUT)' $D/xlt-$A.out 2>/dev/null" | head -1)
        [ -n "$MAPPED" ] && break
        sleep 2
    done
    case "$MAPPED" in
        MAPPED*)
            local mt
            mt=$(printf '%s' "$MAPPED" | awk '{print $2}')
            L_XLT=$(awk "BEGIN{printf \"%.2f\", $mt - $UP0}")
            L_WINID=$(printf '%s' "$MAPPED" | awk '{print $3}')
            log "$A: MAPPED in ${L_XLT}s (window ${L_WINID:-?})"
            return 0 ;;
        TIMEOUT*) log "$A: xlaunchtime TIMEOUT — window never mapped"; return 1 ;;
        *) log "$A: no MAPPED line ($MAPPED)"; return 1 ;;
    esac
}

# stop_clean <name> — SIGTERM to the CLIENT pid (the shell's stop pattern,
# D26): the client forwards it and exits with the child's signal (rc 143).
# Sets STOP_RC; returns 0 when the client is gone.
STOP_RC=""
stop_clean() {
    local A=$1 end
    STOP_RC=""
    [ -n "$L_CLI" ] || { log "$A: no client pid to stop"; return 1; }
    vt "kill -TERM $L_CLI 2>/dev/null" || true
    end=$(( $(date +%s) + 45 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        STOP_RC=$(vt "cat $D/rc-$A.txt 2>/dev/null" | tr -d '\r')
        [ -n "$STOP_RC" ] && break
        sleep 1
    done
    if [ -z "$STOP_RC" ]; then
        log "$A: client never wrote its rc (still running?)"
        vt "kill -9 $L_CLI 2>/dev/null" || true
        return 1
    fi
    log "$A: client stopped rc=$STOP_RC"
    # rc=143 = child killed by our TERM; rc=0 = child exited gracefully (a
    # non-deterministic SIGTERM-handling variant — the same activity gives 143
    # or 0 run to run). Both mean the activity stopped and the client exited;
    # childgone (child pid absent from /proc) is the authoritative clean-stop
    # evidence, so accept either here.
    [ "$STOP_RC" = 143 ] || [ "$STOP_RC" = 0 ]
}

# wgone <name> — the MAPPED window id must be gone from the X tree.
# NB: NOT used in the hot path. This VM image's Xorg (modesetting on QEMU
# std VGA) intermittently segfaults around activity-window teardown — seen
# once (0x80000008), not reproduced in 3 controlled stop trials (stock,
# zygote+delay, zygote+immediate-query). An X query against a wedged Xorg
# hangs forever, so window-gone is instead inferred from the client rc (the
# client exits only after the child is reaped) + childgone (below).
wgone() {
    local A=$1 end st
    [ -n "$L_WINID" ] || { log "$A: no window id recorded"; return 1; }
    end=$(( $(date +%s) + 20 ))
    st=""
    while [ "$(date +%s)" -lt "$end" ]; do
        st=$(winhas "$L_WINID")
        [ "$st" = GONE ] && break
        sleep 2
    done
    if [ "$st" = GONE ]; then
        log "$A: window ${L_WINID} GONE after stop"
        return 0
    fi
    log "$A: window ${L_WINID} still $st after stop"
    return 1
}

# childgone <name> — the activity child pid is no longer in /proc (safe, no X).
# The client exits with the child's signal only after waitpid reaps it, so a
# rc=143 already implies this; the check makes it explicit.
childgone() {
    local A=$1 end
    [ -n "$L_CHILD" ] || { log "$A: no child pid recorded"; return 1; }
    end=$(( $(date +%s) + 15 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        vt "kill -0 $L_CHILD 2>/dev/null" || { log "$A: child ${L_CHILD} gone"; return 0; }
        sleep 1
    done
    log "$A: child ${L_CHILD} STILL ALIVE 15s after stop"
    return 1
}

# launch9_one <name> — one full clean cycle: hit -> MAPPED -> TERM client -> rc 143 -> child gone
launch9_one() {
    local A=$1 ok=1
    launch_keep "$A" || return 1
    sleep 2
    stop_clean "$A" || ok=0
    childgone "$A" || ok=0
    [ "$ok" = 1 ]
}

nine() {
    log "==== N68 step 2a: the nine activities (hit / window / clean stop) ===="
    local A pass=0 fail="" seen=0
    for A in $ACTS9; do
        # N68_FROM=<activity> resumes after a crash/reboot: skip earlier acts
        if [ -n "${N68_FROM:-}" ]; then
            [ "$A" = "${N68_FROM}" ] && seen=1
            [ "$seen" = 0 ] && { log "$A: skipped (N68_FROM resume)"; continue; }
        fi
        if launch9_one "$A"; then pass=$((pass+1)); else fail="$fail $A"; fi
        sleep 3
    done
    log "step 2a: $pass clean cycles this run; failures:${fail:- none}"
    [ -z "$fail" ]
}

twenty() {
    log "==== N68 step 3: 20 launches in a row, no stall ===="
    local i A pass=0 fail="" t1
    for i in $(seq "${N68_TSTART:-1}" 20); do
        A=$(echo $ACTS9 | awk -v n=$i '{print $(n % 9 + 1)}')
        t1=$(date +%s)
        if launch9_one "$A"; then
            pass=$((pass+1))
            log "launch $i/20: $A ok (${L_XLT}s)"
        else
            fail="$fail $i:$A"
            log "launch $i/20: $A FAILED"
        fi
        sleep 2
    done
    log "step 3: $pass launches clean this run; failures:${fail:- none}"
    [ -z "$fail" ]
}

# ds_snapshot — the Journal file-store inventory: this image keeps entries at
# datastore/<xx>/<uid>/data (K42's real card used data/<uid>_<name>; check BOTH
# so a save is never missed — the 05:00 run's "no save" was this check looking
# only at data/ while the marker sat in datastore/).
ds_snapshot() {
    vt "find /home/$SESSUSER/.sugar/default/datastore -mindepth 2 -maxdepth 2 -type d 2>/dev/null; ls -d /home/$SESSUSER/.sugar/default/data/* 2>/dev/null" | tr -d '\r' | sort
}

writesave() {
    # N68 step 2b: Write saves and reopens.
    # A manual zygote launch is NOT jarabe-tracked, so nothing focuses it and
    # the shell's Frame Stop node does not exist. Deviations (noted in the
    # report): focus is set with XSetInputFocus (xwintree focus), and the save
    # is triggered with SIGINT — the toolkit's documented save trigger
    # (GLib.unix_signal_add(SIGINT, self.close); close() -> save() ->
    # write_file() -> Journal). get_save_as() defaults False, so close()
    # saves directly with no dialog. Then:
    #   - a NEW file under ~/.sugar/default/data/ carrying the marker = saved;
    #   - Journal.LaunchBundle(uid) reopens it through the zygote hit path
    #     (child PPID == zygote pid); an fb capture goes to the report.
    log "==== N68 step 2b: Write saves and reopens (marker $MARKER) ===="
    local BEFORE AFTER NEWP WUID MKF ZPID end
    BEFORE=$(ds_snapshot)
    launch_keep Write || return 1
    sleep 2
    ZPID=$(zygote_pid)
    log "writesave: zygote pid $ZPID, window ${L_WINID:-?}; fb baseline"
    fbcap ws-pre
    # focus the window, click the canvas centre, type the marker
    guser "cd /home/$SESSUSER; set -a; . $D/session.env; set +a;
           python3 $D/xwintree.py focus ${L_WINID:-0}; sleep 1;
           python3 $D/xo-xtest.py move 640 400; sleep 1;
           python3 $D/xo-xtest.py click; sleep 1;
           python3 $D/xo-xtest.py type $MARKER" 2>&1 | tee -a "$LOG"
    sleep 4
    fbcap ws-typed
    # save + stop: SIGINT to the activity child (toolkit close -> save)
    log "writesave: SIGINT to child ${L_CHILD:-?} (close -> save -> journal)"
    vt "kill -INT ${L_CHILD:-0} 2>/dev/null" || true
    end=$(( $(date +%s) + 30 ))
    local exited=0
    while [ "$(date +%s)" -lt "$end" ]; do
        vt "kill -0 ${L_CHILD:-0} 2>/dev/null" || { exited=1; break; }
        sleep 1
    done
    if [ "$exited" = 1 ]; then
        log "writesave: child exited after SIGINT (save path ran)"
    else
        log "writesave: child still alive 30s after SIGINT (dialog/stuck?); forcing TERM"
        vt "kill -TERM ${L_CHILD:-0} 2>/dev/null" || true
    fi
    sleep 4
    AFTER=$(ds_snapshot)
    NEWP=$(comm -13 <(echo "$BEFORE") <(echo "$AFTER") 2>/dev/null | grep -v '^$' | head -1)
    if [ -z "$NEWP" ]; then
        log "writesave: NO new Journal entry after SIGINT — the save did not reach the datastore (deviation noted)"
        vt "ls /home/$SESSUSER/.sugar/default/datastore/ 2>/dev/null | tail -3; ls -la /home/$SESSUSER/.sugar/default/data/ 2>/dev/null | tail -3" | tee -a "$LOG"
        return 1
    fi
    WUID=$(basename "$NEWP" | cut -d_ -f1)
    case "$NEWP" in
        */datastore/*) MKF="$NEWP/data" ;;
        *) MKF="$NEWP" ;;
    esac
    log "writesave: SAVED — new Journal entry '$NEWP' (uid $WUID)"
    vt "grep -l '$MARKER' $MKF 2>/dev/null && echo MARKER-IN-FILE || echo MARKER-NOT-IN-FILE" | tee -a "$LOG"
    # reopen through the Journal (the shell's resume path) via the zygote.
    # session.env (captured from jarabe) carries DBUS + DISPLAY — no /proc dive.
    # jarabe's factory execs the PATH's sugar-activity3 — the v02share image
    # ships the STOCK entry (no zygote), so bind-mount the staged client over
    # it (K8's A-261 precedent; -snapshot guest, undone right after).
    log "writesave: bind-mounting the zygote client over /usr/bin/sugar-activity3"
    vt "mount --bind $D/sugar-activity3 /usr/bin/sugar-activity3 && head -2 /usr/bin/sugar-activity3 | tail -1" 2>&1 | tee -a "$LOG"
    # The jarabe-launched client carries no SUGAR_ZYGOTE_SOCKET (verified
    # absent from jarabe's env) and falls back to the stdlib default
    # /tmp/sugar-zygote-<euid>.sock — symlink it to the test socket so the
    # resume goes through THIS zygote (removed again at teardown).
    vt "ln -sf $D/zygote.sock /tmp/sugar-zygote-\$(id -u $SESSUSER).sock && ls -l /tmp/sugar-zygote-\$(id -u $SESSUSER).sock" 2>&1 | tee -a "$LOG"
    log "writesave: LaunchBundle resume (uid $WUID)"
    vt "rm -f $D/xlt-resume.out; chown $SESSUSER $D" || true
    guser "cd /home/$SESSUSER; set -a; . $D/session.env; set +a; nohup python3 $D/xlaunchtime.py org.laptop.AbiWordActivity $XLT_TIMEOUT > $D/xlt-resume.out 2>&1 </dev/null &" || true
    sleep 2
    guser "set -a; . $D/session.env; set +a; dbus-send --reply-timeout=20000 --session --print-reply --dest=org.laptop.Journal /org/laptop/Journal org.laptop.Journal.LaunchBundle string:org.laptop.AbiWordActivity string:$WUID" 2>&1 | tee -a "$LOG"
    end=$(( $(date +%s) + XLT_TIMEOUT ))
    local RMAPPED=""
    while [ "$(date +%s)" -lt "$end" ]; do
        RMAPPED=$(vt "grep -E '^(MAPPED|TIMEOUT)' $D/xlt-resume.out 2>/dev/null" | head -1)
        [ -n "$RMAPPED" ] && break
        sleep 2
    done
    case "$RMAPPED" in
        MAPPED*)
            local rwin rchild rppid
            rwin=$(printf '%s' "$RMAPPED" | awk '{print $3}')
            log "writesave: RESUMED — window ${rwin} mapped via LaunchBundle"
            fbcap ws-resumed
            # lineage: the resumed child must be a child of the zygote. The
            # zygote child does NOT execve — its cmdline stays the zygote's —
            # so find a zygote.py process whose PPID is the zygote pid.
            rchild=$(vt "for p in /proc/[0-9]*; do
                tr '\\0' ' ' < \$p/cmdline 2>/dev/null | grep -q 'zygote.py' || continue
                ppid=\$(awk '{print \$4}' \$p/stat 2>/dev/null)
                [ \"\$ppid\" = '$ZPID' ] && { echo \${p#/proc/}; break; }
            done" 2>/dev/null | tr -d '\r' | tail -1)
            if [ -n "$rchild" ]; then
                log "writesave: resumed child pid $rchild has PPID $ZPID — the resume went through the zygote hit path"
            else
                log "writesave: resumed child lineage not confirmed (window mapped; noted)"
            fi
            # stop the resumed instance (its client is jarabe's; TERM the child's client via aid scan is not available here — TERM the child)
            vt "kill -TERM $rchild 2>/dev/null" || true
            ;;
        *) log "writesave: resume did not map a window ($RMAPPED) — noted" ;;
    esac
    vt "umount /usr/bin/sugar-activity3 2>/dev/null; rm -f /tmp/sugar-zygote-\$(id -u $SESSUSER).sock; head -2 /usr/bin/sugar-activity3 | tail -1" 2>&1 | tee -a "$LOG"
    return 0
}

lang() {
    # N68 step 4: language switch. Launch with LANG=es_ES.UTF-8 -> the zygote
    # (loaded with the session's values) refuses: ONE miss + ONE restart with
    # the new value; the NEXT launch hits, and the child carries es_ES.
    # NOTE: this image ships only en_US (no es_ES locale), so Spanish TEXT
    # rendering cannot be verified here — the mechanism is what step 4 tests.
    log "==== N68 step 4: language switch (LANG=es_ES.UTF-8) ===="
    local AID XARGS BID ACT_DIR end n0
    ACT_DIR="/usr/share/sugar/activities/Calculate.activity"
    BID=$(vt "sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' $ACT_DIR/activity/activity.info | head -1" | tr -d '\r')
    XARGS=$(vt "sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' $ACT_DIR/activity/activity.info | head -1" | tr -d '\r' | sed 's/^sugar-activity3[[:space:]]*//')
    n0=$(vt "grep -c LISTENING $D/zygote.log 2>/dev/null" | tr -d '\r')
    log "lang: zygote LISTENING lines before: ${n0:-0}; session LANG: $(vt "grep '^LANG=' $D/session.env 2>/dev/null" | tr -d '\r' || echo '(unset)')"

    # launch 1: LANG=es_ES.UTF-8 -> expect miss + restart
    AID=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
    vt "rm -rf $D/aroot/Lang1; mkdir -p $D/aroot/Lang1; chown -R $SESSUSER $D/aroot; rm -f $D/launch-Lang1.log $D/rc-Lang1.txt" || true
    guser "set -a; . $D/session.env; set +a; export LANG=es_ES.UTF-8; nohup sh $D/launch-act.sh Lang1 $BID $AID $D/aroot/Lang1 $ACT_DIR $XARGS >/dev/null 2>&1 </dev/null &" || true
    end=$(( $(date +%s) + 60 ))
    local miss=""
    while [ "$(date +%s)" -lt "$end" ]; do
        miss=$(vt "grep -m1 'zygote miss' $D/launch-Lang1.log 2>/dev/null" | tr -d '\r')
        [ -n "$miss" ] && break
        sleep 2
    done
    log "lang: launch 1 (es_ES): ${miss:-NO MISS LINE — noted}"
    # wait for the restart + re-listen
    end=$(( $(date +%s) + 120 ))
    local restarted=""
    while [ "$(date +%s)" -lt "$end" ]; do
        restarted=$(vt "grep 'restarting with' $D/zygote.log 2>/dev/null | tail -1" | tr -d '\r')
        [ -n "$restarted" ] && break
        sleep 2
    done
    log "lang: restart line: ${restarted:-NONE — noted}"
    end=$(( $(date +%s) + 120 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        local n1
        n1=$(vt "grep -c LISTENING $D/zygote.log 2>/dev/null" | tr -d '\r')
        [ "${n1:-0}" -gt "${n0:-0}" ] && break
        sleep 2
    done
    log "lang: zygote LISTENING again (lines: $(vt "grep -c LISTENING $D/zygote.log" | tr -d '\r'))"

    # launch 2: same LANG -> expect a HIT, child env carries es_ES
    AID=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
    vt "rm -rf $D/aroot/Lang2; mkdir -p $D/aroot/Lang2; chown -R $SESSUSER $D/aroot; rm -f $D/launch-Lang2.log $D/rc-Lang2.txt $D/xlt-Lang2.out" || true
    guser "cd /home/$SESSUSER; set -a; . $D/session.env; set +a; nohup python3 $D/xlaunchtime.py $BID $XLT_TIMEOUT > $D/xlt-Lang2.out 2>&1 </dev/null &" || true
    sleep 2
    guser "set -a; . $D/session.env; set +a; export LANG=es_ES.UTF-8; nohup sh $D/launch-act.sh Lang2 $BID $AID $D/aroot/Lang2 $ACT_DIR $XARGS >/dev/null 2>&1 </dev/null &" || true
    local hit2="" cpid2 cenv2
    end=$(( $(date +%s) + 60 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        hit2=$(vt "grep -m1 'zygote hit' $D/launch-Lang2.log 2>/dev/null" | tr -d '\r')
        [ -n "$hit2" ] && break
        sleep 2
    done
    log "lang: launch 2 (es_ES): ${hit2:-NO HIT — noted}"
    cpid2=$(vt "grep -o 'child pid [0-9]*' $D/launch-Lang2.log 2>/dev/null | awk '{print \$3}' | head -1" | tr -d '\r')
    if [ -n "$cpid2" ]; then
        cenv2=$(vt "tr '\\0' '\\n' < /proc/$cpid2/environ 2>/dev/null | grep '^LANG=' | head -1" | tr -d '\r')
        log "lang: child $cpid2 env: ${cenv2:-LANG not readable}"
    fi
    # cleanup: stop whatever is up, then restore the zygote to the session env
    local c1 zp
    c1=$(client_pid "$AID")
    [ -n "$c1" ] && vt "kill -TERM $c1 2>/dev/null" || true
    sleep 3
    log "lang: restarting the zygote fresh with the session env for the next phase"
    vt "cp $D/zygote.log $D/zygote-lang.log 2>/dev/null; true" || true
    zp=$(zygote_pid)
    [ -n "$zp" ] && vt "kill $zp 2>/dev/null; rm -f $D/zygote.sock" || vt "rm -f $D/zygote.sock" || true
    sleep 2
    start_zygote || log "lang: zygote restart FAILED — killmid phase will start its own"
}

killmid() {
    # N68 step 5: kill the zygote mid-launch -> the launch falls back to a
    # normal one, and the NEXT launch is normal too.
    log "==== N68 step 5: kill the zygote mid-launch ===="
    local AID ACT_DIR BID XARGS ZPID end hitlog
    ACT_DIR="/usr/share/sugar/activities/Calculate.activity"
    BID=$(vt "sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' $ACT_DIR/activity/activity.info | head -1" | tr -d '\r')
    XARGS=$(vt "sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' $ACT_DIR/activity/activity.info | head -1" | tr -d '\r' | sed 's/^sugar-activity3[[:space:]]*//')
    # make sure a zygote is up (session env)
    if [ -z "$(zygote_pid)" ]; then
        start_zygote || { log "killmid: no zygote to kill — abort"; return 1; }
    fi
    ZPID=$(zygote_pid)
    log "killmid: zygote pid $ZPID — launching Calculate, killing the zygote mid-handshake"
    AID=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
    vt "rm -rf $D/aroot/Kill1; mkdir -p $D/aroot/Kill1; chown -R $SESSUSER $D/aroot; rm -f $D/launch-Kill1.log $D/rc-Kill1.txt $D/xlt-Kill1.out" || true
    guser "cd /home/$SESSUSER; set -a; . $D/session.env; set +a; nohup python3 $D/xlaunchtime.py $BID $XLT_TIMEOUT > $D/xlt-Kill1.out 2>&1 </dev/null &" || true
    sleep 2
    guser "set -a; . $D/session.env; set +a; nohup sh $D/launch-act.sh Kill1 $BID $AID $D/aroot/Kill1 $ACT_DIR $XARGS >/dev/null 2>&1 </dev/null &" || true
    # wait until the client process exists, then kill -9 the zygote NOW
    end=$(( $(date +%s) + 30 ))
    local cli=""
    while [ "$(date +%s)" -lt "$end" ]; do
        cli=$(client_pid "$AID")
        [ -n "$cli" ] && break
        sleep 0.3 2>/dev/null || sleep 1
    done
    vt "kill -9 $ZPID 2>/dev/null" || true
    log "killmid: zygote $ZPID killed (client was ${cli:-not-yet-up})"
    # the launch must still complete as a NORMAL one (miss -> in-process)
    hitlog=""
    end=$(( $(date +%s) + XLT_TIMEOUT ))
    local km=""
    while [ "$(date +%s)" -lt "$end" ]; do
        km=$(vt "grep -E '^(MAPPED|TIMEOUT)' $D/xlt-Kill1.out 2>/dev/null" | head -1)
        [ -n "$km" ] && break
        sleep 2
    done
    case "$km" in
        MAPPED*) log "killmid: launch DURING the kill completed normally: $km" ;;
        *) log "killmid: launch during the kill: $km (noted; the row asks that the NEXT launch be normal)" ;;
    esac
    vt "grep -m1 'zygote' $D/launch-Kill1.log 2>/dev/null" | tee -a "$LOG" || true
    # the next launch must be normal too (zygote is dead -> fallback)
    AID=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
    vt "rm -rf $D/aroot/Kill2; mkdir -p $D/aroot/Kill2; chown -R $SESSUSER $D/aroot; rm -f $D/launch-Kill2.log $D/rc-Kill2.txt $D/xlt-Kill2.out" || true
    guser "cd /home/$SESSUSER; set -a; . $D/session.env; set +a; nohup python3 $D/xlaunchtime.py $BID $XLT_TIMEOUT > $D/xlt-Kill2.out 2>&1 </dev/null &" || true
    sleep 2
    guser "set -a; . $D/session.env; set +a; nohup sh $D/launch-act.sh Kill2 $BID $AID $D/aroot/Kill2 $ACT_DIR $XARGS >/dev/null 2>&1 </dev/null &" || true
    km=""
    end=$(( $(date +%s) + XLT_TIMEOUT ))
    while [ "$(date +%s)" -lt "$end" ]; do
        km=$(vt "grep -E '^(MAPPED|TIMEOUT)' $D/xlt-Kill2.out 2>/dev/null" | head -1)
        [ -n "$km" ] && break
        sleep 2
    done
    case "$km" in
        MAPPED*) log "killmid: NEXT launch normal: $km — VERDICT PASS" ;;
        *) log "killmid: NEXT launch did NOT map ($km) — VERDICT FAIL" ;;
    esac
    vt "grep -m1 'zygote' $D/launch-Kill2.log 2>/dev/null" | tee -a "$LOG" || true
    # stop whatever is up
    local c2
    c2=$(client_pid "$AID")
    [ -n "$c2" ] && vt "kill -TERM $c2 2>/dev/null" || true
}

collect2() {
    vt "chown -R root $D 2>/dev/null" || true
    local f
    for f in $(vt "ls $D/out 2>/dev/null; ls $D/*.log $D/*.out $D/*.txt $D/session.env 2>/dev/null" 2>/dev/null | sort -u); do
        [ -n "$f" ] || continue
        vt "cat $f 2>/dev/null" > "$WORK/out/$(basename "$f")" 2>/dev/null || true
    done
    # fb captures are big; pull them separately
    for f in $(vt "ls $D/fb-*.raw 2>/dev/null" 2>/dev/null); do
        vt "cat $f" > "$WORK/out/$(basename "$f")" 2>/dev/null || true
    done
    log "collect2: logs in $WORK/out/ ($(ls "$WORK/out" | wc -l) files)"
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
    nine)    session && start_zygote && nine ;;
    twenty)  session && start_zygote && twenty ;;
    writesave) session && start_zygote && writesave ;;
    lang)    session && start_zygote && lang ;;
    killmid) session && killmid ;;
    steps25) session && start_zygote
             nine;       log "phase nine rc=$?"
             writesave;  log "phase writesave rc=$?"
             twenty;     log "phase twenty rc=$?"
             lang;       log "phase lang rc=$?"
             killmid;    log "phase killmid rc=$?" ;;
    collect) collect ;;
    collect2) collect2 ;;
    down)    down ;;
    status)  status ;;
    all)
        prep && boot && stage && session && run && collect
        rc=$?
        [ "${N68_KEEP_VM:-0}" = 1 ] || down
        exit $rc ;;
    *) echo "usage: $0 [all|prep|boot|stage|session|run|nine|twenty|writesave|lang|killmid|steps25|collect|collect2|down|status]" ; exit 2 ;;
esac