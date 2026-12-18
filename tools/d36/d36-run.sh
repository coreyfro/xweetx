#!/bin/sh
# d36-run.sh N — D36: one boot of the SEEDED datastore (200 Journal entries),
# wizard-walk to the home view, poll until the DataStore index reports 200,
# then collect diagnostics. The VM is left RUNNING for the interactive
# scroll/search measurement phase (d36-collect.sh stops it + gathers).
#
# Assumes: ~/vxo/rootfs.img exists with the standard vxo injection AND the
# D35 injection AND the D36 seed (d36-seed.py) applied; test kernel built.
# Evidence: ~/d36-results/run-N-<UTC ts>/
set -u
N=${1:-1}
VXO=$HOME/Build/Apps/xweetx/tools/vxo.sh
O12=$HOME/Build/Apps/xweetx/tools/o12-session/py
XT=$HOME/Build/Apps/xweetx/tools/xo-xtest.py
D36=$HOME/d36
export VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d36-results/run-$N-$TS
GUEST="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"

mkdir -p "$EV"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log"; }

[ -f "$VXO_KERNEL" ] || { echo "FAIL: no test kernel at $VXO_KERNEL"; exit 1; }
[ -f "$HOME/vxo/rootfs.img" ] || { echo "FAIL: no rootfs copy (vxo.sh start once first)"; exit 1; }

# --- 0. clean slate ---------------------------------------------------------
$VXO status 2>&1 | tee -a "$EV/driver.log" || true
$VXO stop 2>&1 | tee -a "$EV/driver.log" || true
sleep 2

# --- 1. launch ---------------------------------------------------------------
date +%s.%N > "$EV/host-t0.txt"
log "launching (host t0=$(cat "$EV/host-t0.txt"))"
$VXO start 2>&1 | tee -a "$EV/driver.log"

# --- 2. wait for guest ssh ---------------------------------------------------
i=0; SSH_UP=0
while [ $i -lt 300 ]; do
    if $GUEST 'true' 2>/dev/null; then
        SSH_UP=$i
        date +%s.%N > "$EV/host-ssh-up.txt"
        $GUEST 'cat /proc/uptime' > "$EV/guest-anchor-uptime.txt" 2>/dev/null || true
        log "guest ssh up after ${i}s"
        break
    fi
    i=$((i + 1)); sleep 1
done
if [ "$SSH_UP" = 0 ]; then
    log "TIMEOUT waiting for guest ssh; keeping console"
    cp "$HOME/vxo/run/console.log" "$EV/console.log" 2>/dev/null || true
    exit 1
fi

# --- 3. stage tools ----------------------------------------------------------
$GUEST 'mkdir -p /tmp/d36-tools /tmp/d36-ev && chmod 755 /tmp/d36-tools /tmp/d36-ev' 2>/dev/null
for f in session_env.py find_node.py click_xy.py win_count.py xshow.py; do
    cat "$O12/$f" | $GUEST "cat > /tmp/d36-tools/$f && chmod 644 /tmp/d36-tools/$f" 2>/dev/null \
        || log "WARN: staging $f failed"
done
cat "$XT" | $GUEST 'cat > /tmp/d36-tools/xo-xtest.py && chmod 755 /tmp/d36-tools/xo-xtest.py' 2>/dev/null \
    || log "WARN: staging xo-xtest.py failed"
for f in d36-count.py d36-tree.py d36-poll.sh d36-as-olpc.sh; do
    cat "$D36/$f" | $GUEST "cat > /tmp/d36-tools/$f && chmod 755 /tmp/d36-tools/$f" 2>/dev/null \
        || log "WARN: staging $f failed"
done
cat "$HOME/d35-inject/d35-wizard.sh" | $GUEST 'cat > /tmp/d36-tools/d35-wizard.sh && chmod 755 /tmp/d36-tools/d35-wizard.sh' 2>/dev/null \
    || log "WARN: staging d35-wizard.sh failed"
log "tools staged"

# --- 4. wizard (every -snapshot boot pays first-boot state) ------------------
log "walking the intro wizard"
timeout 420 $GUEST 'sh /tmp/d36-tools/d35-wizard.sh' > "$EV/wizard.txt" 2>&1
log "wizard rc=$? : $(tail -1 "$EV/wizard.txt" 2>/dev/null)"

# --- 5. settle + index-ready poll --------------------------------------------
sleep 10
log "polling DataStore for index-ready (COUNT 200)"
timeout 360 $GUEST 'sh /tmp/d36-tools/d36-poll.sh 330' > "$EV/count-poll.log" 2>&1
POLL_RC=$?
READY_LINE=$(grep -m1 'COUNT 200' "$EV/count-poll.log" 2>/dev/null)
log "poll rc=$POLL_RC ready='${READY_LINE:-NONE}'"
T0=$(cat "$EV/host-t0.txt")
if [ -n "$READY_LINE" ]; then
    set -- $READY_LINE
    awk -v a="$1" -v b="$T0" 'BEGIN{printf "index-ready at host t0+%.1fs (guest uptime %ss)\n", a-b, $2}' \
        | tee -a "$EV/driver.log"
    echo "$1 $2" > "$EV/index-ready.txt"
fi

# --- 6. diagnostics ----------------------------------------------------------
log "collecting diagnostics"
$GUEST 'cat /run/d35-times.log 2>/dev/null' > "$EV/d35-times.log" 2>/dev/null || true
$GUEST 'cat /tmp/d35-windows.log 2>/dev/null' > "$EV/d35-windows.log" 2>/dev/null || true
$GUEST 'cat /home/olpc/.xweetx-session.log 2>/dev/null' > "$EV/guest-session.log" 2>/dev/null || true
$GUEST 'cat /var/log/messages 2>/dev/null' > "$EV/guest-syslog" 2>/dev/null || true
$GUEST 'ps w' > "$EV/guest-ps.txt" 2>/dev/null || true
$GUEST 'cat /proc/uptime; echo; free' > "$EV/guest-state.txt" 2>/dev/null || true
$GUEST 'ls -la /home/olpc/.sugar/default/ 2>/dev/null; echo; ls /home/olpc/.sugar/default/logs/ 2>/dev/null' \
    > "$EV/guest-sugar-tree.txt" 2>/dev/null || true
$GUEST 'sh /tmp/d36-tools/d36-as-olpc.sh "python3 /tmp/d36-tools/win_count.py ''"' \
    > "$EV/windows.txt" 2>&1 || true
$GUEST 'sh /tmp/d36-tools/d36-as-olpc.sh "python3 /tmp/d36-tools/d36-tree.py 10 2500"' \
    > "$EV/atspi-tree.txt" 2>&1 || true
$VXO shot "$EV/screen-after-poll.png" >/dev/null 2>&1 || log "WARN: shot failed"
log "diagnostics collected — VM LEFT RUNNING for the measurement phase"
log "evidence: $EV"