#!/bin/bash
# d41-pre.sh — one confirmation boot: is the Journal visibly open BEFORE F5?
# Boot the seeded copy -> settle -> PRE screenshot -> press F5 -> POST
# screenshot -> ds-state -> stop. All VM. Evidence: ~/d41-results/pre-check-<ts>/
set -u
VXO=$HOME/d41/vxo.sh
export VXO_DIR=$HOME/vxo-d40
export VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d41-results/pre-check-$TS
mkdir -p "$EV"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log"; }

$VXO stop >/dev/null 2>&1 || true
sleep 2
$VXO start >> "$EV/driver.log" 2>&1 || { log "FAIL: vxo start"; exit 1; }
i=0
while [ $i -lt 180 ]; do
    if $G 'true' 2>/dev/null; then log "ssh up after ${i}s"; break; fi
    i=$((i + 1)); sleep 1
done
[ $i -lt 180 ] || { log "FAIL: ssh timeout"; $VXO stop >/dev/null 2>&1; exit 1; }
i=0
while [ $i -lt 120 ]; do
    if $G 'ps w' 2>/dev/null | grep -q 'jarabe.main'; then break; fi
    i=$((i + 1)); sleep 1
done
log "jarabe present; settling 45 s (home burst + any startup Journal load)"
sleep 45
$VXO shot "$EV/screen-PRE-f5.png" >> "$EV/driver.log" 2>&1 || log "WARN: pre shot failed"
$G 'cut -d" " -f1 /proc/uptime; cat /home/olpc/.sugar/default/logs/datastore.log 2>/dev/null | head -4' > "$EV/ds-pre.txt" 2>&1 || true
log "PRE shot taken (uptime: $(head -1 "$EV/ds-pre.txt"))"
# stage the two tools the press needs, capture session.env, then press F5
$G 'mkdir -m 755 -p /tmp/d41-tools /tmp/d35-ev' 2>/dev/null || true
cat "$HOME/Build/Apps/xweetx/tools/o12-session/py/session_env.py" | $G 'cat > /tmp/d41-tools/session_env.py' || true
cat "$HOME/Build/Apps/xweetx/tools/xo-xtest.py" | $G 'cat > /tmp/d41-tools/xo-xtest.py' || true
$G 'chmod 644 /tmp/d41-tools/* 2>/dev/null
python3 /tmp/d41-tools/session_env.py /tmp/d35-ev/session.env >/dev/null 2>&1
chmod 644 /tmp/d35-ev/session.env 2>/dev/null
echo "DISPLAY-lines: $(grep -c DISPLAY /tmp/d35-ev/session.env 2>/dev/null)"' > "$EV/session-env.txt" 2>&1 || true
log "session.env: $(grep DISPLAY-lines "$EV/session-env.txt")"
timeout 60 $G 'su olpc -c "set -a; . /tmp/d35-ev/session.env; set +a; python3 /tmp/d41-tools/xo-xtest.py key F5"' > "$EV/press.log" 2>&1 || true
sleep 6
$VXO shot "$EV/screen-POST-f5.png" >> "$EV/driver.log" 2>&1 || log "WARN: post shot failed"
$G 'cat /home/olpc/.sugar/default/logs/datastore.log 2>/dev/null | wc -l; cut -d" " -f1 /proc/uptime' > "$EV/ds-post.txt" 2>&1 || true
$VXO stop >> "$EV/driver.log" 2>&1 || true
log "pre-check done: $EV"