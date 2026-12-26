#!/bin/sh
# d38-run.sh MODE N -- ONE D38 proof boot on smarty (D35 harness family).
#
#   MODE=bridge : the standard vxo/D35 configuration (XWEETX_DISPLAY=10.0.2.2:17
#                 shim + vxo-session) PLUS the D38 edit (sleep 3 removed from
#                 the copy's S40xorg). Proves: rcS total drops ~3 s and the
#                 first jarabe window still paints. N = 1 or 2 (two boots).
#   MODE=localx : the image's OWN :0 chain (no display shim) + the D38 edit +
#                 a staged X0 socket (d38-fakex) + a stub session. Proves the
#                 session's X-socket wait loop does the waiting. The VM test
#                 kernel is geode-fb only: no real local Xorg can come up in
#                 the VM, so the X0 socket is staged; on the card the real
#                 Xorg's socket plays that role. Label everything "VM/staged".
#
# Both modes: fresh sparse copy of output/xo1-v02chat/images/rootfs.ext4,
# -snapshot (source never touched), D35 instrumentation (d35-mark,
# d35-watch.py, instrumented rcS, INIT-START marker), D35 test kernel
# (qemu-d35-src bzImage). Evidence lands in ~/d38-results/<mode>-<N>-<UTC ts>/.
# Every number this produces is a VM number, never a card number.
#
# Needs on smarty: ~/d35-inject/{d35-mark,d35-watch.py,d35-rcS,d35-vxo-session},
# ~/d38/{d38-fakex,d38-stub-session}, ~/.ssh/id_ed25519.pub, qemu-system-i386,
# Xvfb + socat (bridge only), /sbin/debugfs.
set -u
[ ! -x "$HOME/qemu-fixed/bin/qemu-system-i386" ] || PATH="$HOME/qemu-fixed/bin:$PATH"   # N74: the system QEMU damages guest memory
MODE=${1:?usage: d38-run.sh bridge|localx N}
N=${2:-1}

VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4
VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
INJ=$HOME/d35-inject
D38=$HOME/d38
DIR=$HOME/vxo-d38
IMG=$DIR/rootfs.img
RUN=$DIR/run
TMP=$DIR/tmp
DBFS=/sbin/debugfs
PUBKEY=$HOME/.ssh/id_ed25519.pub
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d38-results/$MODE-$N-$TS
GUEST="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"

case "$MODE" in bridge|localx) ;; *) echo "FAIL: mode must be bridge|localx"; exit 1;; esac
[ -f "$VXO_SRC" ]    || { echo "FAIL: no rootfs source $VXO_SRC"; exit 1; }
[ -f "$VXO_KERNEL" ] || { echo "FAIL: no test kernel $VXO_KERNEL"; exit 1; }
[ -f "$PUBKEY" ]     || { echo "FAIL: no $PUBKEY"; exit 1; }
for f in d35-mark d35-rcS; do
    [ -f "$INJ/$f" ] || { echo "FAIL: missing $INJ/$f"; exit 1; }
done
for f in d38-watch.py d38-vxo-session d38-dispprobe.py d38-xtest.py; do
    [ -f "$D38/$f" ] || { echo "FAIL: missing $D38/$f"; exit 1; }
done
if [ "$MODE" = bridge ]; then
    [ -f "$INJ/d35-vxo-session" ] || { echo "FAIL: missing $INJ/d35-vxo-session"; exit 1; }
fi
[ "$MODE" = localx ] && { [ -f "$D38/d38-fakex" ] && [ -f "$D38/d38-stub-session" ] || { echo "FAIL: missing $D38 helpers"; exit 1; }; }
mkdir -p "$EV" "$RUN" "$TMP"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log"; }

cleanup() {
    [ -f "$RUN/qemu.pid"  ] && kill "$(cat "$RUN/qemu.pid")"  2>/dev/null
    [ -f "$RUN/socat.pid" ] && kill "$(cat "$RUN/socat.pid")" 2>/dev/null
    [ -f "$RUN/xvfb.pid"  ] && kill "$(cat "$RUN/xvfb.pid")"  2>/dev/null
    return 0
}
trap cleanup EXIT

# --- 0. clean slate -----------------------------------------------------------
# bracketed pattern: pkill -f can match its own invocation's shell (D35 8.7)
pkill -f "qemu-[s]ystem-i386.*vxo-d38" 2>/dev/null && sleep 2
rm -rf "$RUN" "$TMP"; mkdir -p "$RUN" "$TMP"

# --- 1. fresh sparse copy ------------------------------------------------------
cp --sparse=always "$VXO_SRC" "$IMG" || { log "FAIL: copy"; exit 1; }
log "copy done ($(du -h --apparent-size "$IMG" | cut -f1) apparent, $(du -h "$IMG" | cut -f1) allocated)"

dw() { # dw <hostfile> <target> [mode] -- dwrite pattern: rm+write+stat-verify
    "$DBFS" -w -R "rm $2" "$IMG" >/dev/null 2>&1
    "$DBFS" -w -R "write $1 $2" "$IMG" >/dev/null || { log "FAIL: write $2"; exit 1; }
    if [ -n "${3:-}" ]; then "$DBFS" -w -R "sif $2 mode $3" "$IMG" >/dev/null; fi
    "$DBFS" -R "stat $2" "$IMG" 2>/dev/null | grep -q "Inode:" || { log "FAIL: verify $2"; exit 1; }
}

# --- 2. injections ---------------------------------------------------------------
cp "$PUBKEY" "$TMP/sshkeys.pub"
dw "$TMP/sshkeys.pub" /boot/sshkeys.pub
dw "$INJ/d35-mark"  /usr/bin/d35-mark     0100755
# D38 uses the retry watcher (d35-watch.py exits on the FIRST XOpenDisplay
# failure; with sleep-3 gone the watcher starts before eth0 has an address --
# bridge-1 lost that race and logged no windows). Shared D35 files untouched.
dw "$D38/d38-watch.py" /usr/bin/d35-watch.py 0100644
dw "$INJ/d35-rcS"      /etc/init.d/rcS       0100755

"$DBFS" -R "cat /etc/default/xweetx-session" "$IMG" > "$TMP/defaults" 2>/dev/null
if [ "$MODE" = bridge ]; then
    { cat "$TMP/defaults"; echo; echo "# --- D35/D38 bridge shim (appended) ---"
      echo 'XWEETX_DISPLAY=10.0.2.2:17'
      echo 'SESSION_xweetx="/usr/bin/vxo-session"'; } > "$TMP/defaults.new"
    dw "$TMP/defaults.new" /etc/default/xweetx-session 0100644
    # D38 session shim: D35's route wait PLUS a display-reachability probe
    # (bridge-1: Sugar started on the LINK route before slirp DHCP finished
    # and died silently; the probe makes the handover deterministic).
    dw "$D38/d38-vxo-session" /usr/bin/vxo-session 0100755
    dw "$D38/d38-dispprobe.py" /usr/bin/d38-dispprobe.py 0100644
else
    { cat "$TMP/defaults"; echo; echo "# --- D38 localx shim (appended) ---"
      echo 'SESSION_xweetx="/usr/bin/d38-stub-session"'; } > "$TMP/defaults.new"
    dw "$TMP/defaults.new" /etc/default/xweetx-session 0100644
    dw "$D38/d38-stub-session" /usr/bin/d38-stub-session 0100755
    dw "$D38/d38-fakex"        /usr/bin/d38-fakex        0100755
fi

# the D38 edit itself: same textual change the staged post-build patch makes
"$DBFS" -R "cat /etc/init.d/S40xorg" "$IMG" > "$TMP/s40.orig" 2>/dev/null
grep -q "sleep 3" "$TMP/s40.orig" || { log "FAIL: S40xorg has no sleep 3 (drift?)"; exit 1; }
sed 's/sleep 3 && //' "$TMP/s40.orig" > "$TMP/s40.new"
dw "$TMP/s40.new" /etc/init.d/S40xorg 0100755
if "$DBFS" -R "cat /etc/init.d/S40xorg" "$IMG" 2>/dev/null | grep -q "sleep 3"; then
    log "FAIL: sleep 3 still present after edit"; exit 1
fi
log "D38 edit injected (sleep 3 gone from S40xorg)"

# inittab: INIT-START marker (+ backgrounded fakex for localx), prepended
"$DBFS" -R "cat /etc/inittab" "$IMG" > "$TMP/inittab" 2>/dev/null
{
    grep -q "d35-mark INIT-START" "$TMP/inittab" || echo "::sysinit:/usr/bin/d35-mark INIT-START"
    if [ "$MODE" = localx ]; then
        grep -q "d38-fakex" "$TMP/inittab" || echo "::sysinit:/bin/sh -c '/usr/bin/d38-fakex >>/tmp/d38-fakex.log 2>&1 &'"
    fi
    cat "$TMP/inittab"
} > "$TMP/inittab.new"
dw "$TMP/inittab.new" /etc/inittab 0100644
log "injections done"

# --- 3. host X plumbing (bridge only) --------------------------------------------
# D38 ledger: the long-running EXEC-form socat relay ("EXEC:socat -
# UNIX-CONNECT:...") was accepting TCP but failing the X handshake (jarabe/
# metacity/libwnck: "Unable to open X display"; D38 bridge-1/1b). The
# fork-direct form below is proven good, and the driver now HEALTH-CHECKS
# both legs before boot instead of blindly reusing whatever it finds.
if [ "$MODE" = bridge ]; then
    XT="$D38/d38-xtest.py"
    xok() { python3 "$XT" "$1" >/dev/null 2>&1; }
    if xok :17; then
        log "Xvfb :17 healthy (reused)"
    else
        for p in $(pgrep -f "Xvfb :17"); do kill "$p" 2>/dev/null; done
        sleep 1
        Xvfb :17 -screen 0 1024x600x24 >"$RUN/xvfb.log" 2>&1 &
        echo $! > "$RUN/xvfb.pid"; sleep 1
        xok :17 || { log "FAIL: Xvfb :17 unhealthy after fresh start"; cat "$RUN/xvfb.log" 2>/dev/null; exit 1; }
        log "Xvfb :17 started fresh"
    fi
    if xok 127.0.0.1:17; then
        log "socat relay 6017 healthy (reused)"
    else
        for p in $(pgrep -f "TCP-LISTEN:6017"); do kill "$p" 2>/dev/null; done
        sleep 1
        socat TCP-LISTEN:6017,bind=127.0.0.1,reuseaddr,fork \
            UNIX-CONNECT:/tmp/.X11-unix/X17 >"$RUN/socat.log" 2>&1 &
        echo $! > "$RUN/socat.pid"; sleep 1
        xok 127.0.0.1:17 || { log "FAIL: socat relay unhealthy after fresh start"; cat "$RUN/socat.log" 2>/dev/null; exit 1; }
        log "socat relay started fresh (fork-direct form)"
    fi
fi

# --- 4. boot ------------------------------------------------------------------------
: > "$RUN/console.log"
date -u +%s.%N > "$EV/host-t0.txt"
nice -n 10 qemu-system-i386 -M pc -cpu pentium2 -m 256 -smp 1 -no-reboot \
    -kernel "$VXO_KERNEL" \
    -append "console=ttyS0,115200 root=/dev/vda rw rootwait loglevel=4" \
    -drive file="$IMG",format=raw,if=virtio -snapshot \
    -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:2222-:22" -device virtio-net-pci,netdev=n0 \
    -display none -serial file:"$RUN/console.log" -monitor none \
    -qmp unix:"$RUN/qmp.sock",server,nowait -pidfile "$RUN/qemu.pid" -daemonize \
    >>"$RUN/console.log" 2>&1 || { log "FAIL: qemu launch"; exit 1; }
log "qemu up (pid $(cat "$RUN/qemu.pid" 2>/dev/null))"

# --- 5. wait for ssh ------------------------------------------------------------------
i=0
while [ "$i" -lt 300 ]; do
    $GUEST true 2>/dev/null && break
    sleep 1; i=$((i + 1))
done
if [ "$i" -ge 300 ]; then log "FAIL: ssh never came up"; cp "$RUN/console.log" "$EV/" 2>/dev/null; exit 1; fi
date -u +%s.%N > "$EV/host-ssh-up.txt"
$GUEST "cut -d' ' -f1 /proc/uptime" > "$EV/guest-anchor-uptime.txt" 2>/dev/null
log "ssh up after ${i}s (guest uptime $(cat "$EV/guest-anchor-uptime.txt" 2>/dev/null)s)"

# --- 6. mode-specific wait -------------------------------------------------------------
if [ "$MODE" = bridge ]; then
    # first window painted on the host Xvfb via the bridge (D35 method)
    i=0
    while [ "$i" -lt 450 ]; do
        $GUEST "grep -c WNEW /tmp/d35-windows.log 2>/dev/null" 2>/dev/null | grep -qv "^0$" && break
        sleep 2; i=$((i + 2))
    done
    date -u +%s.%N > "$EV/host-first-window.txt"
    if [ "$i" -ge 450 ]; then log "WARN: no WNEW within 450s"; else log "first window seen after +${i}s polling"; fi
    sleep 5   # let a few more windows settle for the record
else
    # localx: wait for the stub session (i.e. the wait loop released it)
    i=0
    while [ "$i" -lt 450 ]; do
        $GUEST "grep -h STUB-SESSION-START /run/d35-times.log /tmp/d35-times.log 2>/dev/null" 2>/dev/null | grep -q . && break
        sleep 2; i=$((i + 2))
    done
    date -u +%s.%N > "$EV/host-first-window.txt"
    if [ "$i" -ge 450 ]; then log "WARN: stub session never started within 450s"; else log "stub session started after +${i}s polling"; fi
    sleep 3
fi

# --- 7. collect evidence ----------------------------------------------------------------
cp "$RUN/console.log" "$EV/" 2>/dev/null
$GUEST "cat /run/d35-times.log 2>/dev/null || cat /tmp/d35-times.log" > "$EV/guest-d35-times.log" 2>/dev/null
$GUEST "cat /tmp/d35-windows.log 2>/dev/null" > "$EV/guest-d35-windows.log" 2>/dev/null
$GUEST "cat /tmp/d35-windows.err 2>/dev/null" > "$EV/guest-d35-windows.err" 2>/dev/null
$GUEST "cat /home/olpc/.xweetx-session.log 2>/dev/null" > "$EV/guest-session.log" 2>/dev/null
$GUEST "cat /etc/init.d/S40xorg" > "$EV/guest-S40xorg" 2>/dev/null
$GUEST "cat /etc/default/xweetx-session" > "$EV/guest-default-xweetx-session" 2>/dev/null
if [ "$MODE" = localx ]; then
    $GUEST "cat /tmp/d38-fakex.log 2>/dev/null" > "$EV/guest-fakex.log" 2>/dev/null
fi

echo "===== D38 $MODE-$N summary ====="
echo "evidence: $EV"
grep -E "INIT-START|RC-BEGIN|RC-(START|END) S40xorg|RC-DONE" "$EV/guest-d35-times.log" 2>/dev/null
[ "$MODE" = bridge ] && grep -m1 "WNEW" "$EV/guest-d35-windows.log" 2>/dev/null
[ "$MODE" = localx ] && grep -E "S90xweetx|SOCKET|STUB|FAKEX" "$EV/guest-d35-times.log" 2>/dev/null
echo "host anchors: t0=$(cat "$EV/host-t0.txt" 2>/dev/null) ssh-up=$(cat "$EV/host-ssh-up.txt" 2>/dev/null) window=$(cat "$EV/host-first-window.txt" 2>/dev/null)"
sleep 2   # let the console flush before cleanup kills qemu
