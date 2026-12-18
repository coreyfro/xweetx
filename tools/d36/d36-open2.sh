#!/bin/sh
# d36-open2.sh — M1 on a FRESH boot with the WARM index (flags + index dir
# persist in the rootfs copy): boot -> wizard -> winpoll -> F5 -> measure
# Journal window map + first-cells render. Stops the VM at the end.
# Evidence: ~/d36-results/run-2-<UTC ts>/
set -u
VXO=$HOME/Build/Apps/xweetx/tools/vxo.sh
O12=$HOME/Build/Apps/xweetx/tools/o12-session/py
XT=$HOME/Build/Apps/xweetx/tools/xo-xtest.py
D36=$HOME/d36
export VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d36-results/run-2-$TS
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
mkdir -p "$EV"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log"; }

$VXO stop >/dev/null 2>&1 || true
sleep 2
date +%s.%N > "$EV/host-t0.txt"
log "launch host t0=$(cat "$EV/host-t0.txt")"
$VXO start >/dev/null 2>&1 &
VXO_PID=$!

i=0; SSH_UP=0
while [ $i -lt 180 ]; do
    if $G 'true' 2>/dev/null; then SSH_UP=$i; date +%s.%N > "$EV/host-ssh-up.txt"; log "ssh up after ${i}s"; break; fi
    i=$((i + 1)); sleep 1
done
[ "$SSH_UP" = 0 ] && { log "TIMEOUT ssh"; cp "$HOME/vxo/run/console.log" "$EV/console.log" 2>/dev/null; exit 1; }

# stage tools (guest /tmp is fresh each boot). EXPLICIT source map — an
# earlier fallback chain silently staged xo-xtest.py under every name.
$G 'mkdir -p /tmp/d36-tools /tmp/d36-ev /tmp/d35-tools /tmp/d35-ev && chmod 755 /tmp/d36-tools /tmp/d36-ev /tmp/d35-tools /tmp/d35-ev' 2>/dev/null
stage() { # stage DESTNAME SRCPATH
    cat "$2" | $G "cat > /tmp/d36-tools/$1 && cat > /tmp/d35-tools/$1 && chmod 755 /tmp/d36-tools/$1 /tmp/d35-tools/$1" 2>/dev/null \
        || log "WARN stage $1"
}
stage session_env.py "$O12/session_env.py"
stage find_node.py "$O12/find_node.py"
stage click_xy.py "$O12/click_xy.py"
stage win_count.py "$O12/win_count.py"
stage xshow.py "$O12/xshow.py"
stage xo-xtest.py "$XT"
stage d35-wizard.sh "$HOME/d35-inject/d35-wizard.sh"
for f in d36-count.py d36-tree.py d36-cells.py d36-winpoll.py d36-as-olpc.sh; do
    stage "$f" "$D36/$f"
done
# verify staging actually landed distinct files
$G 'md5sum /tmp/d36-tools/d36-winpoll.py /tmp/d36-tools/d35-wizard.sh /tmp/d36-tools/xo-xtest.py 2>/dev/null' > "$EV/staged-md5.txt" 2>&1 || true
log "tools staged (md5: $(tr '\n' ' ' < "$EV/staged-md5.txt" | cut -c1-100))"

# wait for jarabe session process
i=0
while [ $i -lt 90 ]; do
    if $G 'ps w' 2>/dev/null | grep -q 'jarabe.main'; then break; fi
    i=$((i + 1)); sleep 1
done
date +%s.%N > "$EV/host-jarabe-up.txt"
log "jarabe process present (host t0+$(awk -v a="$(cat "$EV/host-jarabe-up.txt")" -v b="$(cat "$EV/host-t0.txt")" 'BEGIN{printf "%.1f", a-b}')"

# wizard (clear the intro so F5 reaches the frame key grabber). The intro
# activity needs a few seconds after jarabe start to appear — retry.
log "wizard walk (retry until the intro is walked or confirmed absent)"
w=0
while [ $w -lt 3 ]; do
    timeout 300 $G 'sh /tmp/d35-tools/d35-wizard.sh' > "$EV/wizard-$w.txt" 2>&1
    if grep -q "intro wizard detected" "$EV/wizard-$w.txt" \
       || grep -qE "WIZARD-DONE$" "$EV/wizard-$w.txt"; then
        log "wizard attempt $w: intro walked/done"
        break
    fi
    if [ $w -lt 2 ]; then
        log "wizard attempt $w: intro not visible yet — waiting 12s"
        sleep 12
    fi
    w=$((w + 1))
done
cat "$EV"/wizard-*.txt > "$EV/wizard.txt" 2>/dev/null || true

# M1: winpoll + F5
log "M1: winpoll + F5"
timeout 120 $G 'sh -c "
su olpc -c \"nohup python3 /tmp/d36-tools/d36-winpoll.py 50 0.1 >/tmp/d36-winp.log 2>&1 &\"
sleep 3
echo PRE-PRESS \$(date +%s.%N) uptime=\$(cut -d\\  -f1 /proc/uptime)
su olpc -c \"set -a; . /tmp/d35-ev/session.env; set +a; python3 /tmp/d36-tools/xo-xtest.py key F5\"
echo POST-PRESS \$(date +%s.%N) uptime=\$(cut -d\\  -f1 /proc/uptime)
sleep 24
echo ---winp---
cat /tmp/d36-winp.log
"' > "$EV/open-measure.log" 2>&1
log "open measurement collected"

# post state: cells probe + DS service start + DS log + screenshot
timeout 90 $G 'sh /tmp/d36-tools/d36-as-olpc.sh "python3 /tmp/d36-tools/d36-cells.py"' > "$EV/cells-after-open.txt" 2>&1 || true
$G 'ps w | grep datastore-service | grep -v grep; echo; head -6 /home/olpc/.sugar/default/logs/datastore.log 2>/dev/null; echo; cut -d" " -f1 /proc/uptime' > "$EV/ds-state.txt" 2>&1 || true
$VXO shot "$EV/screen-after-open.png" >/dev/null 2>&1 || true
$VXO stop >/dev/null 2>&1 || true
log "VM stopped. Evidence: $EV"