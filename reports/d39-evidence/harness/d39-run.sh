#!/bin/sh
# d39-run.sh N -- ONE cold-cache boot on smarty (D35/D38 harness family).
#
# D39 (A-110): quantify the first-boot cold-cache penalty D35's boot 1 lost
# to the dead watcher: one boot on a FRESH rootfs copy with the HOST PAGE
# CACHE EVICTED for the copy (the strongest cold state available without
# root/reboot), the FIXED (D38 retry) watcher, and STOCK S40xorg -- the
# `sleep 3` stays in, so the comparison against D35's warm ~14.6 s is
# apples-to-apples (same rcS shape; the only intended variable is cache).
#
# Mode is fixed to the D35/D38 bridge configuration (real jarabe window on
# host Xvfb via the fork-direct socat relay + d38-vxo-session handover).
# Evidence lands in ~/d39-results/cold-<N>-<UTC ts>/. Every number produced
# is a VM number, never a card number.
#
# Needs on smarty: ~/d35-inject/{d35-mark,d35-rcS,d35-vxo-session},
# ~/d38/{d38-watch.py,d38-vxo-session,d38-dispprobe.py,d38-xtest.py},
# ~/d39/evict.py, ~/.ssh/id_ed25519.pub, qemu-system-i386, Xvfb + socat,
# /sbin/debugfs.
set -u
N=${1:-1}

VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4
VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
INJ=$HOME/d35-inject
D38=$HOME/d38
D39=$HOME/d39
DIR=$HOME/vxo-d39
IMG=$DIR/rootfs.img
RUN=$DIR/run
TMP=$DIR/tmp
DBFS=/sbin/debugfs
PUBKEY=$HOME/.ssh/id_ed25519.pub
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d39-results/cold-$N-$TS
GUEST="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"

[ -f "$VXO_SRC" ]    || { echo "FAIL: no rootfs source $VXO_SRC"; exit 1; }
[ -f "$VXO_KERNEL" ] || { echo "FAIL: no test kernel $VXO_KERNEL"; exit 1; }
[ -f "$PUBKEY" ]     || { echo "FAIL: no $PUBKEY"; exit 1; }
for f in d35-mark d35-rcS d35-vxo-session; do
    [ -f "$INJ/$f" ] || { echo "FAIL: missing $INJ/$f"; exit 1; }
done
for f in d38-watch.py d38-vxo-session d38-dispprobe.py d38-xtest.py; do
    [ -f "$D38/$f" ] || { echo "FAIL: missing $D38/$f"; exit 1; }
done
[ -f "$D39/evict.py" ] || { echo "FAIL: missing $D39/evict.py"; exit 1; }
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
pkill -f "qemu-[s]ystem-i386.*vxo-d39" 2>/dev/null && sleep 2
rm -rf "$RUN" "$TMP"; mkdir -p "$RUN" "$TMP"

# --- 1. fresh sparse copy -------------------------------------------------------
cp --sparse=always "$VXO_SRC" "$IMG" || { log "FAIL: copy"; exit 1; }
log "copy done ($(du -h --apparent-size "$IMG" | cut -f1) apparent, $(du -h "$IMG" | cut -f1) allocated)"

# --- 2. cold-cache prep: flush dirty pages, then evict the copy's clean pages --
# D35's warm boots rode a host cache warmed by cp itself and by prior reads;
# this is the explicit cold condition (NVMe read path, no host cache help).
sync
python3 "$D39/evict.py" "$IMG"     2>&1 | tee -a "$EV/driver.log"
python3 "$D39/evict.py" "$VXO_KERNEL" 2>&1 | tee -a "$EV/driver.log"
log "host page cache evicted for the boot image + test kernel (best-effort POSIX)"

dw() { # dw <hostfile> <target> [mode] -- dwrite pattern: rm+write+stat-verify
    "$DBFS" -w -R "rm $2" "$IMG" >/dev/null 2>&1
    "$DBFS" -w -R "write $1 $2" "$IMG" >/dev/null || { log "FAIL: write $2"; exit 1; }
    if [ -n "${3:-}" ]; then "$DBFS" -w -R "sif $2 mode $3" "$IMG" >/dev/null; fi
    "$DBFS" -R "stat $2" "$IMG" 2>/dev/null | grep -q "Inode:" || { log "FAIL: verify $2"; exit 1; }
}

# --- 3. injections (same shape as D38 bridge; NO S40xorg edit) ------------------
cp "$PUBKEY" "$TMP/sshkeys.pub"
dw "$TMP/sshkeys.pub" /boot/sshkeys.pub
dw "$INJ/d35-mark"  /usr/bin/d35-mark     0100755
# fixed (retry) watcher -- D35's d35-watch.py exits on the first XOpenDisplay
# failure; D39 needs the survivor (D38 ledger).
dw "$D38/d38-watch.py" /usr/bin/d35-watch.py 0100644
dw "$INJ/d35-rcS"      /etc/init.d/rcS       0100755

"$DBFS" -R "cat /etc/default/xweetx-session" "$IMG" > "$TMP/defaults" 2>/dev/null
{ cat "$TMP/defaults"; echo; echo "# --- D35/D39 bridge shim (appended) ---"
  echo 'XWEETX_DISPLAY=10.0.2.2:17'
  echo 'SESSION_xweetx="/usr/bin/vxo-session"'; } > "$TMP/defaults.new"
dw "$TMP/defaults.new" /etc/default/xweetx-session 0100644
dw "$D38/d38-vxo-session" /usr/bin/vxo-session 0100755
dw "$D38/d38-dispprobe.py" /usr/bin/d38-dispprobe.py 0100644

# STOCK S40xorg: assert the sleep 3 is still there (drift guard -- if it is
# gone the tree changed and the warm-baseline comparison is invalid).
"$DBFS" -R "cat /etc/init.d/S40xorg" "$IMG" > "$TMP/s40.orig" 2>/dev/null
grep -q "sleep 3" "$TMP/s40.orig" || { log "FAIL: S40xorg has no sleep 3 (tree drift? warm baseline invalid)"; exit 1; }
log "stock S40xorg confirmed (sleep 3 present; no edit applied)"

# inittab: INIT-START marker, prepended
"$DBFS" -R "cat /etc/inittab" "$IMG" > "$TMP/inittab" 2>/dev/null
{ grep -q "d35-mark INIT-START" "$TMP/inittab" || echo "::sysinit:/usr/bin/d35-mark INIT-START"
  cat "$TMP/inittab"
} > "$TMP/inittab.new"
dw "$TMP/inittab.new" /etc/inittab 0100644
log "injections done"

# --- 4. host X plumbing (fork-direct form, health-checked; D38 ledger) ----------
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

# --- 5. boot ------------------------------------------------------------------------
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

# --- 6. wait for ssh ------------------------------------------------------------------
i=0
while [ "$i" -lt 300 ]; do
    $GUEST true 2>/dev/null && break
    sleep 1; i=$((i + 1))
done
if [ "$i" -ge 300 ]; then log "FAIL: ssh never came up"; cp "$RUN/console.log" "$EV/" 2>/dev/null; exit 1; fi
date -u +%s.%N > "$EV/host-ssh-up.txt"
$GUEST "cut -d' ' -f1 /proc/uptime" > "$EV/guest-anchor-uptime.txt" 2>/dev/null
log "ssh up after ${i}s (guest uptime $(cat "$EV/guest-anchor-uptime.txt")s)"

# --- 7. wait for the first window (D35 method: real WNEW from the watcher) -----------
i=0
while [ "$i" -lt 450 ]; do
    $GUEST "grep -c WNEW /tmp/d35-windows.log 2>/dev/null" 2>/dev/null | grep -qv "^0$" && break
    sleep 2; i=$((i + 2))
done
date -u +%s.%N > "$EV/host-first-window.txt"
if [ "$i" -ge 450 ]; then log "WARN: no WNEW within 450s"; else log "first window seen after +${i}s polling"; fi
sleep 5   # let a few more windows settle for the record

# --- 8. collect evidence ----------------------------------------------------------------
cp "$RUN/console.log" "$EV/" 2>/dev/null
$GUEST "cat /run/d35-times.log 2>/dev/null || cat /tmp/d35-times.log" > "$EV/guest-d35-times.log" 2>/dev/null
$GUEST "cat /tmp/d35-windows.log 2>/dev/null" > "$EV/guest-d35-windows.log" 2>/dev/null
$GUEST "cat /tmp/d35-windows.err 2>/dev/null" > "$EV/guest-d35-windows.err" 2>/dev/null
$GUEST "cat /home/olpc/.xweetx-session.log 2>/dev/null" > "$EV/guest-session.log" 2>/dev/null
$GUEST "dmesg" > "$EV/guest-dmesg.txt" 2>/dev/null
$GUEST "cat /proc/meminfo" > "$EV/guest-meminfo.txt" 2>/dev/null
$GUEST "uname -r; ls /lib/modules/" > "$EV/guest-kernel-match.txt" 2>/dev/null
$GUEST "cat /etc/init.d/S40xorg" > "$EV/guest-S40xorg" 2>/dev/null

echo "===== D39 cold-$N summary ====="
echo "evidence: $EV"
grep -E "INIT-START|RC-BEGIN|RC-(START|END) S40xorg|RC-DONE" "$EV/guest-d35-times.log" 2>/dev/null
grep -m1 "WNEW" "$EV/guest-d35-windows.log" 2>/dev/null
echo "host anchors: t0=$(cat "$EV/host-t0.txt" 2>/dev/null) ssh-up=$(cat "$EV/host-ssh-up.txt" 2>/dev/null) window=$(cat "$EV/host-first-window.txt" 2>/dev/null)"
sleep 2   # let the console flush before cleanup kills qemu