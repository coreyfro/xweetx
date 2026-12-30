#!/bin/bash
# d26-vm-proof.sh -- D26 nine-activity re-proof of the C client, OUTER (smarty).
#
# A-367 §2: the re-proof goes on a REAL i586 guest kernel -- the D100
# rehearsal venue (throwaway -snapshot copy of the N58-A v02share disks,
# kernel var-618-vm.xo1, 256 MB) -- with the COMPILED C client injected:
# same compiler, same flags as sugar-zygote.mk, sha256 recorded and ENFORCED
# against the provenance record (workshop/reports/
# d26-zygote-proof-c-client-2026-12-29.md, compiled client cc0ab344...).
# The server is the frozen zygote.py 0.3 (sha 1c93f4c6...), untouched.
# The guest runs the real Sugar session, so no desk stub is needed: jarabe
# owns DataStore. Emulated programs alone cannot prove zygote 0.3 (A-367 §2);
# on the real kernel the 0.3 audit passes (D100 rehearsal 2026-12-29).
#
# Usage: bash tools/wp13-zygote/d26-vm-proof.sh [all|prep|boot|stage|session|run|collect|down|status]
# State: $WORK (smarty ~/d26-vm); evidence collected to $WORK/out/.
# Rule 7: every server this script starts comes down with it (the VM included).
set -u

# N74: the system QEMU damages guest memory -- the repaired build runs the
# proof when present (same preference as d100-vm-rehearse.sh).
[ -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"

WORK=$HOME/d26-vm
SRCDISK=$HOME/n58-vm-a                 # N58 pair A: v02share disks (read-only source)
PORT=2271
MEM=256
VAR618=${D26_KERNEL:-$HOME/d74/kernels/var-618-vm.xo1}
O=${D26_OUTPUT:-$HOME/Build/Personal/buildroot/output/xo1-v02next}
REPO=$HOME/Build/Personal/xweetx
SRC=$REPO/tools/wp13-zygote
SESSUSER=olpc
D=/tmp/d26
ACTS="Calculate Chat Maze Memorize Paint Read Terminal TurtleBlocks Write"
LOG=$WORK/outer.log
EV=$WORK/build
# The provenance record's compiled-client sha (same source b64e475c..., same
# toolchain, same flags). The injected binary MUST be these bytes.
EXPECT_SHA=cc0ab34418c137e1b4c4e49e587464798645fbba1f476c7aa444bb33502b2501
EXPECT_SRC_SHA=b64e475c4dd529bd85142def083921e3dc1e86d39d6a66f83e6ee54228b2b90c

# Default identity only: the N58 image authorizes smarty's ~/.ssh/id_ed25519
# (in n58-vm-a/sshkeys-combined.pub; the D100 rehearsal proved it against this
# image). A freshly generated key here could never be authorized in the image.
vt() { ssh -o UserKnownHostsFile="$WORK/known_hosts" \
    -o StrictHostKeyChecking=yes -o BatchMode=yes -o ConnectTimeout=8 \
    "root@127.0.0.1" -p "$PORT" "$@" 2>/dev/null; }
guser() { vt "su -s /bin/sh $SESSUSER -c $(printf '%q' "$1")"; }
log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG"; }

prep() {
    mkdir -p "$WORK/run" "$WORK/out" "$EV"
    [ -f "$WORK/known_hosts" ] && rm -f "$WORK/known_hosts"
    # no keyscan here: the VM is not up yet; boot() pins the host key once
    # sshd answers (vt() needs StrictHostKeyChecking=yes to work at all).
    for f in rootfs.img boot.img home.img; do
        [ -f "$WORK/run/$f" ] || cp "$SRCDISK/$f" "$WORK/run/" || { log "prep: missing $SRCDISK/$f"; return 1; }
    done
    log "prep: workdir ready ($WORK, port $PORT, disks copied -snapshot)"
}

boot() {
    rm -f "$WORK/qemu.pid" "$WORK/run/console.log"
    ( cd "$WORK/run" && setsid qemu-system-i386 \
        -M pc -cpu pentium2 -m "$MEM" -smp 1 \
        -kernel "$VAR618" \
        -append "console=ttyS0,115200 root=/dev/vda rw rootwait loglevel=4" \
        -snapshot \
        -drive file=rootfs.img,format=raw,if=virtio \
        -drive file=boot.img,format=raw,if=virtio \
        -drive file=home.img,format=raw,if=virtio \
        -netdev user,id=nMgmt,hostfwd=tcp:127.0.0.1:$PORT-:22 \
        -device virtio-net-pci,netdev=nMgmt,mac=52:54:00:d2:00:01 \
        -display none -serial file:"$WORK/run/console.log" \
        -pidfile "$WORK/qemu.pid" ) &
    disown
    log "boot: qemu started (TCG, real i586 kernel, -snapshot); waiting for ssh"
    # sshd answers first (permissive probe; the throwaway VM's host key is
    # not known yet), then pin it so vt()'s StrictHostKeyChecking=yes works.
    local i
    for i in $(seq 1 60); do
        if ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
               -o BatchMode=yes -o ConnectTimeout=5 \
               root@127.0.0.1 -p "$PORT" true 2>/dev/null; then
            ssh-keyscan -p "$PORT" -H 127.0.0.1 2>/dev/null | grep -v '^#' >> "$WORK/known_hosts"
            vt true || { log "boot: sshd answered but vt() cannot use the pinned key"; return 1; }
            log "boot: ssh up after ~$((i*5))s (host key pinned to $WORK/known_hosts)"
            return 0
        fi
        sleep 5
    done
    log "boot: ssh never came up"; tail -5 "$WORK/run/console.log"; return 1
}

# Compile the client under test with the provenance toolchain and flags, and
# ENFORCE the recorded sha (A-367 §2: inject the binary, record the sha).
build_client() {
    mkdir -p "$WORK/bin"
    local CC=$O/host/bin/i586-buildroot-linux-musl-gcc
    local OBJDUMP=$O/host/bin/i586-buildroot-linux-musl-objdump
    [ -x "$CC" ] || { log "build: no compiler $CC"; return 1; }
    [ -x "$OBJDUMP" ] || { log "build: no objdump $OBJDUMP"; return 1; }
    local s_sha
    s_sha=$(sha256sum "$SRC/sugar-activity3.c" | cut -d' ' -f1)
    [ "$s_sha" = "$EXPECT_SRC_SHA" ] || { log "build: SOURCE sha mismatch: $s_sha"; return 1; }
    # exactly what sugar-zygote.mk runs: $(TARGET_CC) $(TARGET_CFLAGS) -Wall
    local XFLAGS="-D_LARGEFILE_SOURCE -D_LARGEFILE64_SOURCE -D_FILE_OFFSET_BITS=64 -O2 -g0"
    $CC $XFLAGS -Wall -o "$WORK/bin/sugar-activity3" "$SRC/sugar-activity3.c" || return 1
    $OBJDUMP -f "$WORK/bin/sugar-activity3" > "$EV/build-info.txt" 2>&1
    grep -q "architecture: i386" "$EV/build-info.txt" || { log "build: not i386"; return 1; }
    local sse
    sse=$($OBJDUMP -d "$WORK/bin/sugar-activity3" | grep -cE 'xmm|%mm')
    echo "SSE/3DNow-vector instruction count: $sse" >> "$EV/build-info.txt"
    [ "$sse" = 0 ] || { log "build: SSE/3DNow instructions present ($sse)"; return 1; }
    $CC $XFLAGS -Wall -o "$EV/sugar-activity3.rebuild" "$SRC/sugar-activity3.c" || return 1
    local r1 r2
    r1=$(sha256sum "$WORK/bin/sugar-activity3" | cut -d' ' -f1)
    r2=$(sha256sum "$EV/sugar-activity3.rebuild" | cut -d' ' -f1)
    rm -f "$EV/sugar-activity3.rebuild"
    [ "$r1" = "$r2" ] || { log "build: nondeterministic ($r1 vs $r2)"; return 1; }
    echo "determinism: PASS (two independent compiles, identical sha256 $r1)" >> "$EV/build-info.txt"
    [ "$r1" = "$EXPECT_SHA" ] || { log "build: sha mismatch vs provenance record: $r1"; return 1; }
    {
        echo "source: $SRC/sugar-activity3.c sha256 $s_sha (= provenance record)"
        echo "compiled client sha256 $r1 (= provenance record cc0ab344...)"
        echo "toolchain: $CC ($($CC --version 2>/dev/null | head -1))"
        echo "flags: $XFLAGS -Wall"
        sha256sum "$SRC/zygote.py" "$SRC/sugar-activity3.py"
        echo "zygote.py: frozen 0.3 (provenance record 1c93f4c6...)"
    } >> "$EV/build-info.txt"
    log "build: client ok -- sha256 $r1 == provenance record (deterministic, i386, no SSE)"
}

stage() {
    vt "mkdir -p $D" || return 1
    local f want got
    for f in zygote.py sugar-activity3.py d26-vm-inner.sh d26-wincheck.py; do
        [ -f "$SRC/$f" ] || { log "stage: missing $SRC/$f"; return 1; }
        vt "cat > $D/$f" < "$SRC/$f" || return 1
    done
    vt "cat > $D/sugar-activity3" < "$WORK/bin/sugar-activity3" || return 1
    vt "chmod 755 $D/sugar-activity3 $D/zygote.py $D/sugar-activity3.py $D/d26-vm-inner.sh $D/d26-wincheck.py; chown -R $SESSUSER $D" || return 1
    # verify the staged bytes by reading them back (no hash tool needed in guest)
    for f in sugar-activity3 zygote.py sugar-activity3.py d26-vm-inner.sh d26-wincheck.py; do
        if [ "$f" = sugar-activity3 ]; then want=$(sha256sum "$WORK/bin/sugar-activity3" | cut -d' ' -f1)
        else want=$(sha256sum "$SRC/$f" | cut -d' ' -f1); fi
        got=$(vt "cat $D/$f" | sha256sum | cut -d' ' -f1)
        [ "$want" = "$got" ] || { log "stage: $f staged bytes differ ($want vs $got)"; return 1; }
    done
    log "stage: client + frozen zygote.py + proof body in guest $D (bytes verified both ways)"
}

session() {
    log "session: waiting for jarabe (up to 300s)"
    # jarabe detection exactly as the proven D100 rehearsal: comm is python3,
    # the session is found by its cmdline (jarabe.main).
    local end=$(( $(date +%s) + 300 )) jpid=""
    while [ "$(date +%s)" -lt "$end" ]; do
        jpid=$(vt 'for p in /proc/[0-9]*; do
            [ "$(cat $p/comm 2>/dev/null)" = "python3" ] || continue
            tr "\0" " " < $p/cmdline 2>/dev/null | grep -q "jarabe.main" || continue
            echo ${p#/proc/}; break; done' 2>/dev/null | tail -1)
        [ -n "$jpid" ] && break
        sleep 5
    done
    [ -n "$jpid" ] || { log "session: jarabe never appeared"; vt "tail -20 /tmp/xweetx-session.log 2>/dev/null"; return 1; }
    # capture the session env, filtered to the keys the proof needs (the raw
    # environ can carry values that break sourcing -- D100 rehearsal pattern)
    vt "tr '\0' '\n' < /proc/$jpid/environ > $D/session.env.raw;
        grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|HOME|USER|LOGNAME|PATH|SUGAR_PROFILE|SUGAR_LOCALEDIR|SHELL)=' $D/session.env.raw > $D/session.env;
        chown $SESSUSER $D/session.env*" || return 1
    vt "cat $D/session.env" > "$WORK/out/session.env" 2>/dev/null
    vt "grep -q '^DISPLAY=' $D/session.env" || { log "session: no DISPLAY in the captured env"; return 1; }
    # guest identity + the nine activity dirs (evidence; venue gaps are findings)
    vt "uname -r; uname -m" | tee -a "$LOG"
    local missing="" A
    for A in $ACTS; do
        vt "test -d /usr/share/sugar/activities/$A.activity" || missing="$missing $A"
    done
    [ -z "$missing" ] || log "session: NOTE activity dirs missing in the image:$missing"
    log "session: jarabe pid=$jpid, env captured + staged to guest $D"
}

run() {
    vt "rm -f $D/inner.log" || return 1
    local detach=""
    vt "command -v setsid >/dev/null 2>&1" && detach="setsid "
    vt "nohup ${detach}su -s /bin/sh $SESSUSER -c 'D26_DIR=$D D26_EV=$D/ev D26_SESS_ENV=$D/session.env sh $D/d26-vm-inner.sh > $D/inner.log 2>&1' </dev/null >/dev/null 2>&1 & sleep 1; echo started" \
        || { log "run: could not start the inner proof"; return 1; }
    log "run: inner proof started in guest (detached); polling for the verdict"
    local end=$(( $(date +%s) + 3300 )) last="" line
    while [ "$(date +%s)" -lt "$end" ]; do
        line=$(vt "grep -E '^(--- |MARKER:|VERDICT)' $D/inner.log 2>/dev/null | tail -3" 2>/dev/null)
        if [ -n "$line" ] && [ "$line" != "$last" ]; then
            echo "$line" | sed 's/^/run: /' | tee -a "$LOG"
            last="$line"
        fi
        if vt "grep -q '^VERDICT:' $D/inner.log 2>/dev/null"; then
            log "run: verdict reached"
            vt "grep -E '^(PROOF:|VERDICT)' $D/inner.log" | tee -a "$LOG"
            return 0
        fi
        sleep 10
    done
    log "run: TIMEOUT after 55 min -- collecting what is there"
    vt "tail -5 $D/inner.log" | tee -a "$LOG"
    return 1
}

collect() {
    vt "chown -R root $D 2>/dev/null" || true
    local f n=0
    for f in $(vt "ls $D/ev 2>/dev/null"); do
        vt "cat $D/ev/$f" > "$WORK/out/$f" 2>/dev/null && n=$((n+1))
    done
    vt "cat $D/inner.log" > "$WORK/out/inner.log" 2>/dev/null && n=$((n+1))
    cp "$EV/build-info.txt" "$WORK/out/" 2>/dev/null && n=$((n+1))
    log "collect: $n files in $WORK/out"
}

down() {
    if [ -f "$WORK/qemu.pid" ]; then
        kill "$(cat "$WORK/qemu.pid")" 2>/dev/null && log "down: VM stopped"
        rm -f "$WORK/qemu.pid"
    fi
}

status() {
    echo "qemu pid: $(cat "$WORK/qemu.pid" 2>/dev/null || echo none)"
    echo "ssh: $(vt true && echo up || echo down)"
    vt "grep -c LISTENING $D/ev/zygote.log 2>/dev/null" | sed 's/^/zygote LISTENING lines: /'
    vt "tail -3 $D/inner.log 2>/dev/null" | sed 's/^/inner: /'
}

case "${1:-all}" in
    prep) prep ;;
    boot) boot ;;
    build) build_client ;;
    stage) stage ;;
    session) session ;;
    run) run ;;
    collect) collect ;;
    down) down ;;
    status) status ;;
    all)
        prep && build_client && boot && stage && session && run; rc=$?
        collect
        [ "${D26_KEEP_VM:-0}" = 1 ] || down
        exit $rc
        ;;
    *) echo "usage: $0 [all|prep|boot|build|stage|session|run|collect|down|status]"; exit 2 ;;
esac