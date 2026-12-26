#!/bin/bash
# d100-diag.sh — WHY does the zygote child stall in the VM? (A-267 D100)
# Runs on SMARTY. One VM boot, two arms:
#   CONTROL: launch Chat DIRECTLY with the image's real /usr/bin/sugar-activity3
#            (the way N46/N58 did — proven to work in these VMs), bracketed by
#            xlaunchtime. If MAPPED comes, X + the VM are healthy.
#   ZYGOTE:  launch Write through zygote-d100. If it stalls (no MAPPED in 120 s),
#            dump the stuck child's kernel-level state BEFORE killing it:
#            /proc/PID/syscall (which syscall), wchan, stack, fds + unix sockets.
#            The syscall number says exactly what it waits for.
# Read-only w.r.t. committed artifacts; -snapshot disks; N58 dir untouched.
set -u
[ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory

WORK=$HOME/d100-vm
PORT=2270
REPO=$HOME/Build/Personal/xweetx
SESSUSER=olpc
D=/tmp/d100
LOG="$WORK/diag.log"
log() { echo "$(date +%H:%M:%S) $*" | tee -a "$LOG"; }

vt() { ssh -o BatchMode=yes -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile="$WORK/known_hosts" -o ConnectTimeout=8 \
        -p "$PORT" root@127.0.0.1 "$@"; }
guser() { vt "su -s /bin/sh $SESSUSER -c \"$1\""; }
qemu_running() { [ -f "$WORK/qemu.pid" ] && kill -0 "$(cat "$WORK/qemu.pid")" 2>/dev/null; }

boot() {
    [ -f "$WORK/rootfs.img" ] || { log "boot: run prep first (rehearsal prep)"; return 1; }
    qemu_running && { log "boot: already up"; return 0; }
    local VAR618=${D100_KERNEL:-$HOME/d74/kernels/var-618-vm.xo1}
    nohup qemu-system-i386 -M pc -cpu pentium2 -m 256 -smp 1 \
        -kernel "$VAR618" \
        -append "console=ttyS0,115200 root=/dev/vda rw rootwait loglevel=4" \
        -snapshot \
        -drive file="$WORK/rootfs.img",format=raw,if=virtio \
        -drive file="$WORK/boot.img",format=raw,if=virtio \
        -drive file="$WORK/home.img",format=raw,if=virtio \
        -netdev "user,id=nMgmt,hostfwd=tcp:127.0.0.1:$PORT-:22" \
        -device "virtio-net-pci,netdev=nMgmt,mac=52:54:00:d1:00:01" \
        -display none -serial "file:$WORK/console.log" \
        -pidfile "$WORK/qemu.pid" > "$WORK/qemu-out.log" 2>&1 &
    echo $! > "$WORK/qemu.pid"
    local end=$(( $(date +%s) + 300 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        vt true >/dev/null 2>&1 && { log "boot: SSH up"; return 0; }
        sleep 5
    done
    log "boot: TIMEOUT"; return 1
}

session() {
    vt "mkdir -p $D; rm -f $D/*.log $D/*.out" || return 1
    # restage tools (fresh boot)
    for f in d100probe.py zygote-d100.py sugar-activity3 xlaunchtime.py; do
        case "$f" in
            sugar-activity3) src="$REPO/tools/wp13-zygote/$f" ;;
            xlaunchtime.py)  src="$REPO/tools/$f" ;;
            *)               src="$REPO/tools/d100/$f" ;;
        esac
        vt "cat > $D/$f" < "$src" || return 1
    done
    vt "cat > $D/zygote.py" < "$REPO/tools/wp13-zygote/zygote.py" || return 1
    vt "chmod 755 $D/*; chown -R $SESSUSER $D" || return 1
    local end=$(( $(date +%s) + 240 )) jpid=""
    while [ "$(date +%s)" -lt "$end" ]; do
        jpid=$(vt 'for p in /proc/[0-9]*; do
            [ "$(cat $p/comm 2>/dev/null)" = "python3" ] || continue
            tr "\0" " " < $p/cmdline 2>/dev/null | grep -q "jarabe.main" || continue
            echo ${p#/proc/}; break; done' 2>/dev/null | tail -1)
        [ -n "$jpid" ] && break
        sleep 5
    done
    [ -n "$jpid" ] || { log "session: jarabe never appeared"; return 1; }
    vt "tr '\0' '\n' < /proc/$jpid/environ > $D/session.env.raw;
        grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|HOME|USER|LOGNAME|PATH|SUGAR_PROFILE|SHELL)=' $D/session.env.raw > $D/session.env;
        chown $SESSUSER $D/session.env*" || return 1
    log "session: jarabe $jpid, env captured"
}

control_chat() {
    log "CONTROL: direct Chat launch (real /usr/bin/sugar-activity3)"
    local ACT=/usr/share/sugar/activities/Chat.activity
    vt "test -d $ACT" || { log "CONTROL: no Chat bundle"; return 1; }
    guser "cd $ACT; set -a; . $D/session.env; set +a; nohup python3 $D/xlaunchtime.py org.laptop.Chat 90 > $D/xlt-Chat.out 2>&1 </dev/null &" || return 1
    local end=$(( $(date +%s) + 30 )) LINE=""
    while [ "$(date +%s)" -lt "$end" ]; do
        LINE=$(vt "grep READY $D/xlt-Chat.out 2>/dev/null" | head -1)
        [ -n "$LINE" ] && break
        sleep 1
    done
    [ -n "$LINE" ] || { log "CONTROL: xlaunchtime never READY"; return 1; }
    guser "cd $ACT; set -a; . $D/session.env; set +a;
           export SUGAR_BUNDLE_PATH=$ACT SUGAR_BUNDLE_ID=org.laptop.Chat SUGAR_ACTIVITY_ROOT=$D/aroot-chat
           nohup /usr/bin/sugar-activity3 -b org.laptop.Chat -a diagcontrol > $D/launch-Chat-direct.log 2>&1 </dev/null &" || return 1
    end=$(( $(date +%s) + 120 ))
    local M=""
    while [ "$(date +%s)" -lt "$end" ]; do
        M=$(vt "grep -E '^(MAPPED|TIMEOUT)' $D/xlt-Chat.out 2>/dev/null" | head -1)
        [ -n "$M" ] && break
        sleep 2
    done
    log "CONTROL: Chat direct -> ${M:-<no line>}"
    # stop it again
    local cpid
    cpid=$(vt 'for p in /proc/[0-9]*; do tr "\0" " " < $p/cmdline 2>/dev/null | grep -q "diagcontrol" && { echo ${p#/proc/}; break; }; done' 2>/dev/null | tail -1)
    [ -n "$cpid" ] && vt "kill -TERM $cpid 2>/dev/null" || true
    sleep 3
}

zygote_write() {
    log "ZYGOTE: Write via zygote-d100"
    vt "rm -f $D/zygote.sock $D/zygote.log" || return 1
    guser "cd $D; set -a; . $D/session.env; set +a; nohup python3 $D/zygote-d100.py --socket $D/zygote.sock --log $D/zygote.log </dev/null >/dev/null 2>&1 &" || return 1
    local end=$(( $(date +%s) + 120 ))
    while [ "$(date +%s)" -lt "$end" ]; do
        vt "grep -q D100-PROBE-INSTALLED $D/zygote.log 2>/dev/null" && break
        sleep 3
    done
    vt "grep -E 'PRELOAD-COMPLETE|D100-PROBE' $D/zygote.log" | tee -a "$LOG"

    local ACT=/usr/share/sugar/activities/Write.activity
    local BID=*** EXEC= AID AROOT
    BID=$(vt "sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' $ACT/activity/activity.info | head -1" | tr -d '\r')
    EXEC=$(vt "sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' $ACT/activity/activity.info | head -1" | tr -d '\r')
    local XARGS; XARGS=$(printf '%s' "$EXEC" | sed 's/^sugar-activity3[[:space:]]*//')
    AID=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
    AROOT=$D/aroot-write
    vt "rm -rf $AROOT; mkdir -p $AROOT; chown -R $SESSUSER $AROOT" || return 1
    log "ZYGOTE: BID=$BID args='$XARGS'"

    guser "cd /home/$SESSUSER; set -a; . $D/session.env; set +a; nohup python3 $D/xlaunchtime.py $BID 150 > $D/xlt-Write.out 2>&1 </dev/null &" || return 1
    end=$(( $(date +%s) + 30 )); LINE=""
    while [ "$(date +%s)" -lt "$end" ]; do
        LINE=$(vt "grep READY $D/xlt-Write.out 2>/dev/null" | head -1)
        [ -n "$LINE" ] && break
        sleep 1
    done
    [ -n "$LINE" ] || { log "ZYGOTE: xlaunchtime never READY"; return 1; }

    guser "cd $ACT; set -a; . $D/session.env; set +a;
           export SUGAR_BUNDLE_PATH=$ACT SUGAR_BUNDLE_ID=$BID SUGAR_ACTIVITY_ROOT=$AROOT
           export SUGAR_ZYGOTE_SOCKET=$D/zygote.sock
           nohup python3 $D/sugar-activity3 $XARGS -b $BID -a $AID > $D/launch-Write.log 2>&1 </dev/null &" || return 1

    end=$(( $(date +%s) + 120 ))
    local M=""
    while [ "$(date +%s)" -lt "$end" ]; do
        M=$(vt "grep -E '^(MAPPED|TIMEOUT)' $D/xlt-Write.out 2>/dev/null" | head -1)
        [ -n "$M" ] && break
        sleep 3
    done
    log "ZYGOTE: Write -> ${M:-<no line within 120s>}"

    if [ -z "$M" ] || [ "$M" = "TIMEOUT" ]; then
        log "ZYGOTE: stalled — SIGUSR1 the child (faulthandler: all-thread stacks)"
        local cpid
        cpid=$(vt "grep -o 'child pid [0-9]*' $D/launch-Write.log 2>/dev/null | awk '{print \$3}' | head -1")
        [ -n "$cpid" ] || { log "ZYGOTE: no child pid in log"; return 1; }
        vt "kill -USR1 $cpid 2>/dev/null" || true
        sleep 4
        log "ZYGOTE: === PYTHON STACKS (from the launch log) ==="
        vt "tail -60 $D/launch-Write.log 2>/dev/null" | tee -a "$LOG"
        log "ZYGOTE: === KERNEL STATE ==="
        vt "echo SYSCALL:; cat /proc/$cpid/syscall 2>/dev/null;
            echo WCHAN:; cat /proc/$cpid/wchan 2>/dev/null; echo;
            echo STATUS:; grep -E '^(State|Threads)' /proc/$cpid/status 2>/dev/null;
            echo THREADS-DIRS:; ls /proc/$cpid/task 2>/dev/null" | tee -a "$LOG"
        vt "kill -TERM $cpid 2>/dev/null" || true
    fi
    # last [D100] lines
    vt "grep '^\[D100\]' $D/launch-Write.log 2>/dev/null | tail -4" | tee -a "$LOG"
}

down() {
    if qemu_running; then
        kill "$(cat "$WORK/qemu.pid")" 2>/dev/null || true
        sleep 2
        qemu_running && kill -9 "$(cat "$WORK/qemu.pid")" 2>/dev/null || true
        log "down: VM stopped"
    fi
}

case "${1:-all}" in
    boot) boot ;;
    session) session ;;
    control) control_chat ;;
    zygote) zygote_write ;;
    zy) boot && session && zygote_write ;;   # control already proven
    down) down ;;
    all)
        boot && session && control_chat && zygote_write
        down ;;
    *) echo "usage: $0 [all|boot|session|control|zygote|zy|down]"; exit 2 ;;
esac
