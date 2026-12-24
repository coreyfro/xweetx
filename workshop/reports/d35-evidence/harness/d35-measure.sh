#!/bin/sh
# d35-measure.sh N — ONE full D35 instrumented boot + evidence collection.
# Runs on smarty. Assumes: the rootfs copy exists with the standard vxo
# injection AND the D35 injection (d35-inject.sh) already applied; the test
# kernel is built. Boots via tools/vxo.sh (fresh console capture), waits for
# ssh, waits for Sugar to paint, walks the intro wizard, lets the home view
# settle, screenshots, collects all guest logs, stops the VM.
# Evidence: ~/d35-results/boot-N-<UTC ts>/
set -u
N=${1:-1}
VXO=$HOME/Build/Apps/xweetx/tools/vxo.sh
O12=$HOME/Build/Apps/xweetx/tools/o12-session/py
export VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d35-results/boot-$N-$TS
GUEST="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"

mkdir -p "$EV"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log"; }
now() { date +%s.%N; }
since_t0() { awk -v a="$1" -v b="$(cat "$EV/host-t0.txt")" 'BEGIN{printf "%.1f", a-b}'; }

[ -f "$VXO_KERNEL" ] || { echo "FAIL: no test kernel at $VXO_KERNEL"; exit 1; }

# --- 0. clean slate -------------------------------------------------------
$VXO status 2>&1 | tee -a "$EV/driver.log" || true
$VXO stop 2>&1 | tee -a "$EV/driver.log" || true
sleep 2

# --- 1. launch -------------------------------------------------------------
now > "$EV/host-t0.txt"
log "launching (host t0=$(cat "$EV/host-t0.txt"))"
$VXO start 2>&1 | tee -a "$EV/driver.log"

# --- 2. wait for guest ssh --------------------------------------------------
i=0; SSH_UP=0
while [ $i -lt 300 ]; do
    if $GUEST 'true' 2>/dev/null; then
        SSH_UP=$i
        now > "$EV/host-ssh-up.txt"
        $GUEST 'cat /proc/uptime' > "$EV/guest-anchor-uptime.txt" 2>/dev/null || true
        log "guest ssh up after ${i}s (t0+$(since_t0 "$(cat "$EV/host-ssh-up.txt")")s; anchor: $(cat "$EV/guest-anchor-uptime.txt" 2>/dev/null))"
        break
    fi
    i=$((i+1)); sleep 1
done
if [ "$SSH_UP" = 0 ]; then
    log "TIMEOUT waiting for guest ssh; keeping console for diagnosis"
    cp "$HOME/vxo/run/console.log" "$EV/console.log" 2>/dev/null || true
    exit 1
fi

# --- 3. stage wizard tools (D28 bug-3: /tmp, world-readable) ----------------
$GUEST 'mkdir -p /tmp/d35-tools /tmp/d35-ev && chmod 755 /tmp/d35-tools /tmp/d35-ev' 2>/dev/null
for f in session_env.py find_node.py click_xy.py; do
    cat "$O12/$f" | $GUEST "cat > /tmp/d35-tools/$f && chmod 644 /tmp/d35-tools/$f" 2>/dev/null \
        || log "WARN: staging $f failed"
done
cat "$HOME/d35-inject/d35-wizard.sh" | $GUEST 'cat > /tmp/d35-tools/d35-wizard.sh && chmod 644 /tmp/d35-tools/d35-wizard.sh' 2>/dev/null \
    || log "WARN: staging d35-wizard.sh failed"
log "wizard tools staged"

# --- 4. wait for the FIRST MAPPED WINDOW (Sugar painting) -------------------
# Boot-1 lesson: the sugar PROCESS exists seconds after S90 but TCG imports
# take minutes; "ps | grep sugar" fired before anything painted and the wizard
# walked an empty screen. Wait for the watcher's first WNEW (a real X map).
i=0; PAINTED=0
while [ $i -lt 450 ]; do
    if $GUEST 'grep -q "^WNEW" /tmp/d35-windows.log 2>/dev/null' 2>/dev/null; then
        PAINTED=1
        log "first mapped window +$((i*2))s after ssh-up"
        break
    fi
    if [ $((i % 30)) = 29 ]; then
        $GUEST 'kill -0 "$(cat /tmp/d35-watch.pid)" 2>/dev/null' 2>/dev/null \
            || log "WARN: watcher pid not alive at +$((i*2))s (cat guest-d35-windows.err)"
    fi
    i=$((i+1)); sleep 2
done
[ "$PAINTED" = 1 ] || log "TIMEOUT: no mapped window within 900s — continuing to collect anyway"

# --- 4b. walk the intro wizard (only now meaningful: windows exist) ---------
now > "$EV/host-wizard-start.txt"
$GUEST 'sh /tmp/d35-tools/d35-wizard.sh' 2>&1 | tee -a "$EV/wizard.txt"
now > "$EV/host-wizard-end.txt"
log "wizard walk finished (see wizard.txt)"

# --- 4c. wait for a POST-wizard mapped window (the home view) ---------------
# Boot-3 lesson: the home view usually paints DURING the wizard walk (window
# churn at ~29-31 s while the wizard was still up), so a long post-wizard wait
# is mostly wasted — 90 s is enough to conclude "already painted". The window
# trace + after-wizard.png are the real evidence either way.
WZ_EPOCH=$(awk '/WIZARD-DONE/{print $3}' "$EV/wizard.txt" 2>/dev/null | tail -1)
$VXO shot "$EV/after-wizard.png" 2>&1 | tee -a "$EV/driver.log" || log "WARN: after-wizard shot failed"
if [ -n "$WZ_EPOCH" ]; then
    i=0; HOMEWIN=0
    while [ $i -lt 45 ]; do
        if $GUEST "awk -v t=$WZ_EPOCH '\$1==\"WNEW\" && \$3>t' /tmp/d35-windows.log 2>/dev/null | head -1 | grep -q WNEW" 2>/dev/null; then
            HOMEWIN=1
            log "post-wizard window (home-view candidate) +$((i*2))s after wizard"
            break
        fi
        i=$((i+1)); sleep 2
    done
    [ "$HOMEWIN" = 1 ] || log "NOTE: no post-wizard window within 90s — home view painted pre/post-wizard per the trace"
else
    log "WARN: no WIZARD-DONE epoch found — skipping the home-view wait"
fi

# --- 5. settle + screenshot --------------------------------------------------
sleep 25
now > "$EV/host-settled.txt"
$VXO shot "$EV/home.png" 2>&1 | tee -a "$EV/driver.log" || log "WARN: shot failed"

# --- 6. collect guest evidence ----------------------------------------------
$GUEST 'cat /tmp/d35-times.log /run/d35-times.log 2>/dev/null' > "$EV/guest-d35-times.log" 2>/dev/null || true
$GUEST 'cat /tmp/d35-windows.log 2>/dev/null' > "$EV/guest-d35-windows.log" 2>/dev/null || true
$GUEST 'cat /tmp/d35-windows.err 2>/dev/null' > "$EV/guest-d35-windows.err" 2>/dev/null || true
$GUEST 'cat /var/log/messages 2>/dev/null' > "$EV/guest-syslog" 2>/dev/null || true
$GUEST 'cat /home/olpc/.xweetx-session.log 2>/dev/null' > "$EV/guest-session.log" 2>/dev/null || true
$GUEST 'dmesg' > "$EV/guest-dmesg.txt" 2>/dev/null || true
$GUEST 'ps w' > "$EV/guest-ps.txt" 2>/dev/null || true
$GUEST 'cat /proc/uptime; echo; free; echo; uname -a' > "$EV/guest-state.txt" 2>/dev/null || true
$GUEST 'ls -la /home/olpc/.sugar/default 2>/dev/null; echo; ls /home/olpc/.sugar/default/logs 2>/dev/null' > "$EV/guest-sugar-tree.txt" 2>/dev/null || true
$GUEST 'cat /tmp/d35-ev/wizard-session.txt 2>/dev/null' > "$EV/guest-wizard-session.txt" 2>/dev/null || true
log "guest evidence collected"

# --- 7. console + stop -------------------------------------------------------
cp "$HOME/vxo/run/console.log" "$EV/console.log" 2>/dev/null || true
$VXO stop 2>&1 | tee -a "$EV/driver.log" || true
log "DONE boot $N — evidence in $EV"