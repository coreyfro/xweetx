#!/bin/bash
# D57 memory leg: idle memory at Home on the v02zy (zygote) rootfs, D44 method.
# Boot -> settle gate -> PSS table + meminfo/free/zram/ps/window-tree/screenshot
# -> zygote presence check -> stop. Evidence under ~/d57-results/d57-mem-<TS>/.
set -u
export D56=$HOME/d57
export VXO_DIR=$HOME/vxo-d57
export VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02zy/images/rootfs.ext4
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
export VXO_DISPLAY=17
V=$HOME/d57/vxo.sh
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d57-results/d57-mem-$TS
mkdir -p "$EV"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/console.log"; }

trap '$V stop >> "'"$EV"'/console.log" 2>&1 || true' EXIT

log "=== D57 mem leg start ==="
$V start >> "$EV/console.log" 2>&1 || { log "FAIL: vxo start"; exit 1; }

# wait for guest ssh (up to 240 s)
t_end=$((SECONDS + 240)); sshup=0
while [ $SECONDS -lt $t_end ]; do
    if $G "true" >/dev/null 2>&1; then sshup=1; break; fi
    sleep 3
done
[ $sshup = 1 ] || { log "FAIL: guest ssh never came up"; exit 1; }
log "guest ssh up; T0 set (session-start approximation)"

# stage d44-mem.py with sha256 verified both ends (dropbear: no scp — D43)
src_sha=$(sha256sum /tmp/d44-mem.py | awk '{print $1}')
cat /tmp/d44-mem.py | $G "cat > /tmp/d44-mem.py"
dst_sha=$($G "sha256sum /tmp/d44-mem.py" | awk '{print $1}')
[ "$src_sha" = "$dst_sha" ] || { log "FAIL: d44-mem.py staging sha mismatch"; exit 1; }
log "d44-mem.py staged, sha OK (${src_sha:0:16}...)"

# settle gate: >=55 s since T0, load1 < 0.5 on two consecutive samples >=10 s apart,
# and datastore "Index updating" line count unchanged over 15 s
t0=$SECONDS
prev_idx=-1; idx_stable=0; low_load=0; prev_load=""
while [ $((SECONDS - t0)) -lt 420 ]; do
    el=$((SECONDS - t0))
    l1=$($G "cat /proc/loadavg" 2>/dev/null | awk '{print $1}')
    ix=$($G "grep -c 'Index updating' /home/olpc/.sugar/default/logs/datastore.log 2>/dev/null || echo 0" 2>/dev/null)
    now=$(date +%s)
    # load gate: two consecutive samples >=10 s apart, both < 0.5
    if [ -n "$prev_load" ] && [ $((now - prev_t)) -ge 10 ]; then
        if awk "BEGIN{exit !($l1 < 0.5 && $prev_load < 0.5)}"; then low_load=1; else low_load=0; fi
        prev_load=$l1; prev_t=$now
    else
        prev_load=$l1; prev_t=$now
    fi
    # index quiescence
    if [ "$ix" = "$prev_idx" ]; then idx_stable=$((idx_stable + 3)); else idx_stable=0; prev_idx=$ix; fi
    if [ $el -ge 55 ] && [ $low_load = 1 ] && [ $idx_stable -ge 15 ]; then
        log "settle gate MET at +${el}s (load1=$l1, index lines=$ix stable ${idx_stable}s)"
        break
    fi
    sleep 3
done
if [ $el -ge 420 ]; then log "WARN: settle gate timeout at 420s (load1=$l1 idx=$ix) — capturing anyway"; fi

# captures
$G "python3 /tmp/d44-mem.py" > "$EV/pss-table.txt" 2>"$EV/pss.err"
$G "cat /proc/meminfo" > "$EV/meminfo.txt"
$G "free" > "$EV/free.txt"
{ $G "cat /proc/swaps"; echo "--- zram sysfs ---"; $G 'for f in orig_data_size compr_data_size mem_used_total num_pages; do echo -n "$f: "; cat /sys/block/zram0/$f 2>/dev/null || echo n/a; done'; } > "$EV/swaps-zram.txt"
$G "ps auxww 2>/dev/null || ps" > "$EV/ps.txt"
$G "cat /proc/loadavg" > "$EV/loadavg-1.txt"; sleep 10; $G "cat /proc/loadavg" > "$EV/loadavg-2.txt"
DISPLAY=:17 xwininfo -root -tree > "$EV/window-tree.txt" 2>&1
$V shot "$EV/home.png" >> "$EV/console.log" 2>&1 || log "WARN: screenshot failed"
{ $G "pgrep -af zygote 2>/dev/null; echo ---; pgrep -c python3 2>/dev/null"; } > "$EV/zygote-check.txt" 2>&1
tail -40 "$VXO_DIR/run/console.log" > "$EV/guest-console-tail.txt" 2>/dev/null
{
  echo "D57 mem leg — $(date -u) UTC"
  echo "rootfs copy sha: $(sha256sum $VXO_DIR/rootfs.img | awk '{print $1}')"
  echo "source sha:      $(sha256sum $VXO_SRC | awk '{print $1}')"
  echo "kernel sha:      $(sha256sum $VXO_KERNEL | awk '{print $1}')"
  echo "VXO_DIR=$VXO_DIR VXO_SRC=$VXO_SRC VXO_KERNEL=$VXO_KERNEL DISPLAY=:17"
  echo "settle: el=${el}s load1=$l1 idx=$ix"
} > "$EV/context.txt"
log "captures done; stopping VM"
$V stop >> "$EV/console.log" 2>&1
sleep 2
pgrep -f "qemu-system-i38[6]" >/dev/null && log "WARN: qemu still up" || log "VM stopped clean"
log "=== D57 mem leg DONE: $EV ==="