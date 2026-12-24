#!/bin/bash
# D56 supplementary probe (standalone — mirrors d56-run.sh primitives):
# the v0.1 Home ring shows 7 tiles; Read + Terminal ship favorite:false
# (upstream activities.hidden). Source says the List view (ActivitiesList)
# has NO hidden/favorite filter. This probe switches to the List view and
# captures proof the two entries are present and clickable.
set -u
D56=$HOME/d56
EVBASE=$HOME/d56-results
VXO=$D56/vxo.sh
export VXO_DIR=$HOME/vxo-d56
export VXO_SRC=$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
export VXO_DISPLAY=17
export VXO_SEED_INTRO=1
TOOLS=/tmp/d56-tools
SEV=/tmp/d35-ev
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
EV=$EVBASE/probe-listview-$(date -u +%Y%m%dT%H%M%SZ)
mkdir -p "$EV/shots"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log"; }
shot() {
    local n=$1 t e f
    t=$(date +%s.%N); e=${t%.*}
    f="$EV/shots/$n-$e.xwd"
    DISPLAY=:17 xwd -root -silent > "$f" 2>/dev/null && \
        convert "$f" "${f%.xwd}.png" 2>/dev/null
    echo "$t $n" >> "$EV/shots-index.txt"
}
run_as() { $G "sh $TOOLS/d36-as-olpc.sh \"$1\"" 2>>"$EV/run-as.err"; }
guest_press() { local out; out=$(run_as "python3 $TOOLS/d56-press.py $*"); echo "$out" >> "$EV/press.log"; echo "$out"; }
as_root() { $G "$1" 2>>"$EV/as-root.err"; }

log "=== D56 probe: List view launch path for Read/Terminal ==="
$VXO start >> "$EV/driver.log" 2>&1 || { log "FAIL: vxo start"; exit 1; }
i=0; while [ $i -lt 180 ]; do as_root 'true' && { log "guest ssh up after ${i}s"; break; }; sleep 1; i=$((i+1)); done
[ $i -lt 180 ] || { log "FAIL: ssh never up"; $VXO stop >> "$EV/driver.log" 2>&1; exit 1; }
i=0; while [ $i -lt 150 ]; do as_root 'ps w' | grep -q 'jarabe.main' && { log "jarabe.main present"; break; }; i=$((i+1)); sleep 1; done
sleep 5
# stage tools (same files/paths as the driver; zero-byte guard included)
as_root "mkdir -m 755 -p $TOOLS $SEV"
for f in d56-press.py d56-atspi.py d36-as-olpc.sh session_env.py; do
    cat "$D56/$f" | as_root "cat > $TOOLS/$f" || { log "FAIL: stage $f"; $VXO stop >> "$EV/driver.log" 2>&1; exit 1; }
done
as_root "chmod 644 $TOOLS/* 2>/dev/null; chmod 755 $TOOLS $SEV 2>/dev/null; true"
as_root "wc -c $TOOLS/*" > "$EV/staged-sizes.txt" 2>&1
bad=$(awk '$1 == 0 {print $2}' "$EV/staged-sizes.txt")
[ -z "$bad" ] || { log "FAIL: zero-byte staged: $bad"; $VXO stop >> "$EV/driver.log" 2>&1; exit 1; }
log "staged ok"
# session.env BEFORE any run_as (d36-as-olpc.sh sources it for DISPLAY/bus) —
# probe run 2026-12-19T083002Z skipped this: /tmp/d35-ev empty -> every run_as
# silently failed -> ring gate burned its full timeout and the click was a no-op.
as_root "python3 $TOOLS/session_env.py $SEV/session.env > $TOOLS/session-capture.txt 2>&1
chmod 644 $SEV/session.env 2>/dev/null
chmod 755 $SEV $TOOLS 2>/dev/null
echo DISPLAY-lines: \$(grep -c DISPLAY $SEV/session.env 2>/dev/null)" > "$EV/session-env.txt" 2>&1
grep -q "DISPLAY-lines: [1-9]" "$EV/session-env.txt" \
    || { log "FAIL: session.env has no DISPLAY"; $VXO stop >> "$EV/driver.log" 2>&1; exit 1; }
log "session.env captured with DISPLAY"
# wait for the home ring to render (extents canary: icon-sized node below toolbar)
i=0; hit=""
while [ $i -lt 24 ]; do
    hit=$(run_as "python3 $TOOLS/d56-atspi.py extents --budget 2000 --showing" 2>/dev/null | awk '
        /^EXT / { split($4, c, ",");
            if (c[3] >= 50 && c[3] <= 120 && c[4] >= 50 && c[4] <= 120 && c[2] > 100) { print "hit"; exit } }')
    [ -n "$hit" ] && { log "ring rendered after ~$((i*10))s"; break; }
    sleep 10; i=$((i+1))
done
[ -n "$hit" ] || log "WARN: ring gate timed out — probing anyway"
sleep 5
shot pre-listview
# List view radio button (home extents dump: radio button 1093,0,53,53 -> centre 1119,26)
guest_press click 1119 26
sleep 8
shot listview
run_as "python3 $TOOLS/d56-atspi.py tree --budget 3000" > "$EV/listview-tree.txt" 2>&1
run_as "python3 $TOOLS/d56-atspi.py extents --budget 3000 --showing" > "$EV/listview-extents.txt" 2>&1
log "tree nodes: $(grep -c '^NODE' "$EV/listview-tree.txt")"
grep -inE "terminal|read" "$EV/listview-tree.txt" | head -12 > "$EV/listview-matches.txt" 2>/dev/null || true
log "Terminal/Read matches in tree:"
cat "$EV/listview-matches.txt"
$VXO stop >> "$EV/driver.log" 2>&1
sleep 2
pgrep -f "qemu-system-i38[6].*vxo-d5" >/dev/null && log "WARN: qemu residue after stop"
log "probe complete: $EV"
