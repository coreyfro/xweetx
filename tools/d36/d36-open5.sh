#!/bin/sh
# d36-open3.sh — M1 (Journal open) without the d35-wizard dependency:
# boot (warm index) -> stage+verify tools -> session.env directly ->
# winpoll+F5 attempt 1 -> if the Journal did not open, kill the intro
# activity and retry (attempt 2) -> collect -> stop VM.
# Evidence: ~/d36-results/run-3-<UTC ts>/
set -u
VXO=$HOME/Build/Apps/xweetx/tools/vxo.sh
O12=$HOME/Build/Apps/xweetx/tools/o12-session/py
XT=$HOME/Build/Apps/xweetx/tools/xo-xtest.py
D36=$HOME/d36
export VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d36-results/run-5-$TS
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
mkdir -p "$EV"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log"; }

$VXO stop >/dev/null 2>&1 || true
sleep 2
date +%s.%N > "$EV/host-t0.txt"
log "launch host t0=$(cat "$EV/host-t0.txt")"
$VXO start >/dev/null 2>&1 &

i=0; SSH_UP=0
while [ $i -lt 180 ]; do
    if $G 'true' 2>/dev/null; then SSH_UP=$i; date +%s.%N > "$EV/host-ssh-up.txt"; log "ssh up after ${i}s"; break; fi
    i=$((i + 1)); sleep 1
done
[ "$SSH_UP" = 0 ] && { log "TIMEOUT ssh"; cp "$HOME/vxo/run/console.log" "$EV/console.log" 2>/dev/null; exit 1; }

$G 'mkdir -p /tmp/d36-tools /tmp/d36-ev /tmp/d35-ev && chmod 755 /tmp/d36-tools /tmp/d36-ev /tmp/d35-ev' 2>/dev/null
stage() {
    cat "$2" | $G "cat > /tmp/d36-tools/$1 && chmod 755 /tmp/d36-tools/$1" 2>/dev/null \
        || log "WARN stage $1"
}
stage session_env.py "$O12/session_env.py"
stage find_node.py "$O12/find_node.py"
stage xo-xtest.py "$XT"
for f in d36-count.py d36-cells.py d36-winpoll.py d36-as-olpc.sh d36-m1-guest.sh d36-intro-guest.sh d36-intro2-guest.sh; do
    stage "$f" "$D36/$f"
done
$G 'wc -c /tmp/d36-tools/* 2>/dev/null' > "$EV/staged-sizes.txt" 2>&1 || true
log "staged sizes: $(tr '\n' ' ' < "$EV/staged-sizes.txt" | sed 's/\/tmp\/d36-tools\///g' | cut -c1-160)"

i=0
while [ $i -lt 90 ]; do
    if $G 'ps w' 2>/dev/null | grep -q 'jarabe.main'; then break; fi
    i=$((i + 1)); sleep 1
done
date +%s.%N > "$EV/host-jarabe-up.txt"
log "jarabe present at host t0+$(awk -v a="$(cat "$EV/host-jarabe-up.txt")" -v b="$(cat "$EV/host-t0.txt")" 'BEGIN{printf "%.1f", a-b}')"
sleep 10

# session env directly (no wizard)
$G 'python3 /tmp/d36-tools/session_env.py /tmp/d35-ev/session.env >/tmp/d36-ev/session-env.out 2>&1; chmod 644 /tmp/d35-ev/session.env 2>/dev/null; head -2 /tmp/d35-ev/session.env 2>/dev/null | cut -c1-60; cat /tmp/d36-ev/session-env.out 2>/dev/null | head -2' \
    > "$EV/session-env.txt" 2>&1 || true
log "session.env: $(grep -vE '^Warning|Permanently' "$EV/session-env.txt" | tr '\n' ' ' | cut -c1-120)"

# walk the first-run intro (it holds focus; F5 cannot reach the frame while
# it is up). Step-aware walker: color->Next, grade/gender->figure+Done.
log "walking the first-run intro (step-aware)"
timeout 240 $G 'sh /tmp/d36-tools/d36-intro2-guest.sh' > "$EV/intro-walk.log" 2>&1 || true
log "intro walk: $(grep -vE '^Warning|Permanently' "$EV/intro-walk.log" | tail -1)"
$VXO shot "$EV/screen-post-walk.png" >/dev/null 2>&1 || true
sleep 5

measure_open() { # measure_open LABEL
    timeout 100 $G "sh /tmp/d36-tools/d36-m1-guest.sh $1" > "$EV/open-$1.log" 2>&1
    timeout 90 $G 'sh /tmp/d36-tools/d36-as-olpc.sh "python3 /tmp/d36-tools/d36-cells.py"' > "$EV/cells-$1.txt" 2>&1 || true
    log "attempt $1 collected: $(grep -E 'CELLS-VISIBLE' "$EV/cells-$1.txt" | head -1)"
}

log "M1 attempt 1: winpoll + F5 (intro walked)"
measure_open a1
if ! grep -qE "D36 entry|zebraquixotic" "$EV/cells-a1.txt" 2>/dev/null; then
    log "attempt 1: no Journal rows — clicking the frame search box, retrying"
    $G 'su olpc -c "set -a; . /tmp/d35-ev/session.env; set +a; python3 /tmp/d36-tools/xo-xtest.py move 175 30; python3 /tmp/d36-tools/xo-xtest.py click"' >/dev/null 2>&1 || true
    sleep 3
    log "M1 attempt 2: winpoll + F5 (search box clicked)"
    measure_open a2
else
    log "attempt 1: Journal rows visible — open measured"
fi

$G 'ps w | grep datastore-service | grep -v grep; echo; head -6 /home/olpc/.sugar/default/logs/datastore.log 2>/dev/null; echo; cut -d" " -f1 /proc/uptime' > "$EV/ds-state.txt" 2>&1 || true
$VXO shot "$EV/screen-final.png" >/dev/null 2>&1 || true
$VXO stop >/dev/null 2>&1 || true
log "VM stopped. Evidence: $EV"