#!/bin/bash
# d59-run.sh — D59: cProfile jarabe from session exec to the first window
# (WP-19, the function-level follow-up to D42's importtime split; the
# "shell's own 1.9 s"). All VM numbers; report-only.
#
#   PHASE=stage  : build the D59 working copy (~/d59-vm) from the proven
#                  D40-seeded reference (~/vxo-d40/rootfs.img) using
#                  vxo.sh itself (one plain boot + stop; -snapshot
#                  discards the boot, the copy + standard injections
#                  persist). Idempotent: skipped when the copy exists.
#   PHASE=inject : VM STOPPED; debugfs-write the D59 cProfile wrapper
#                  (/usr/bin/d59-pywrap + /usr/lib/d59-driver.py) and the
#                  PATH-armed session shim (/usr/bin/vxo-session) into the
#                  working copy. Backs up the pre-D59 (D35) shim once.
#                  Idempotent (rm+write+stat-verify+ROUND-TRIP cmp — the
#                  N44 lesson: debugfs stat/rc can lie about content).
#   PHASE=run    : boot the working copy, wait for the guest's dump file
#                  (the driver freezes cProfile AT the first window and
#                  writes ~1 s later), settle on Home, screenshot, collect
#                  all evidence, stop.
#
# Harness only: throwaway copy, -snapshot boots; no image/recipe/source
# change. Ledger lessons applied (D42/D43 family): guest umask 077,
# staged verification, bracket-trick pgrep, collect BEFORE stop, both
# log halves (session log + ~/.sugar/default/logs).
# Evidence: ~/d59-results/<phase>-<ts>/ ; driver log ~/d59/d59-driver.log.
set -u
PHASE=${1:?usage: d59-run.sh stage|inject|run}

VXO=$HOME/d59/vxo.sh                  # byte-identical copy of repo tools/vxo.sh
D59=$HOME/d59
WORK=$HOME/d59-vm                     # VXO_DIR for this task
REF=$HOME/vxo-d40/rootfs.img          # the proven D40-seeded reference (never touched)
DBFS=/sbin/debugfs
IMG=$WORK/rootfs.img
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d59-results/$PHASE-$TS
mkdir -p "$EV"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log" >> "$D59/d59-driver.log"; }
now() { date +%s.%N; }

case "$PHASE" in stage|inject|run) ;; *) echo "FAIL: phase must be stage|inject|run" >&2; exit 1;; esac

# the vxo environment every phase needs (defaults = D42's proven set)
export VXO_DIR=$WORK
export VXO_SRC=$REF
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
export VXO_DISPLAY=${VXO_DISPLAY:-17}
export VXO_SSH_PORT=${VXO_SSH_PORT:-2222}

vxo_running() { pgrep -f "qemu-system-i38[6].*d59-vm" >/dev/null 2>&1; }

if [ "$PHASE" = stage ]; then
    [ -f "$REF" ] || { log "FAIL: no reference $REF"; exit 1; }
    if [ -f "$IMG" ]; then
        log "stage: working copy already exists ($IMG) — nothing to do"
        exit 0
    fi
    vxo_running && { log "FAIL: a d59-vm qemu is running"; exit 1; }
    log "stage: one plain vxo.sh start (builds the working copy + standard injections; the boot itself is discarded by -snapshot)"
    "$VXO" start 2>&1 | tee -a "$EV/driver.log"
    sleep 20
    "$VXO" stop 2>&1 | tee -a "$EV/driver.log" || true
    [ -f "$IMG" ] || { log "FAIL: stage produced no $IMG"; exit 1; }
    log "stage OK: $IMG + source.txt + run/injected present"
    exit 0
fi

if [ "$PHASE" = inject ]; then
    [ -f "$IMG" ] || { log "FAIL: no $IMG (run stage first)"; exit 1; }
    vxo_running && { log "FAIL: a d59-vm qemu is running; stop it first"; exit 1; }
    # local syntax gates before writing (D35-inject pattern)
    sh -n "$D59/d59-pywrap" "$D59/d59-vxo-session" || { log "FAIL: sh -n"; exit 1; }
    python3 -c "import ast,sys; ast.parse(open('$D59/d59-driver.py').read())" || { log "FAIL: py syntax"; exit 1; }
    # back up the current (D35) shim once
    if [ ! -f "$D59/vxo-session.pre-d59" ]; then
        $DBFS -R "cat /usr/bin/vxo-session" "$IMG" > "$D59/vxo-session.pre-d59" 2>/dev/null
        [ -s "$D59/vxo-session.pre-d59" ] || { log "FAIL: could not back up vxo-session"; exit 1; }
        grep -q "d35-mark" "$D59/vxo-session.pre-d59" || log "WARN: backup lacks the D35 marker — unexpected shim?"
    fi
    dw() { # dw LOCAL REMOTE — overwrite-safe debugfs write (vxo.sh pattern)
        $DBFS -w -R "rm $2" "$IMG" >/dev/null 2>&1 || true
        $DBFS -w -R "write $1 $2" "$IMG" >/dev/null 2>&1 || { log "FAIL: write $2"; exit 1; }
    }
    dw "$D59/d59-pywrap"      /usr/bin/d59-pywrap
    $DBFS -w -R "sif /usr/bin/d59-pywrap mode 0100755" "$IMG" >/dev/null
    dw "$D59/d59-driver.py"   /usr/lib/d59-driver.py
    $DBFS -w -R "sif /usr/lib/d59-driver.py mode 0100644" "$IMG" >/dev/null
    dw "$D59/d59-vxo-session" /usr/bin/vxo-session
    $DBFS -w -R "sif /usr/bin/vxo-session mode 0100755" "$IMG" >/dev/null
    # verify modes (fail loud — D17 pattern)
    $DBFS -R "stat /usr/bin/d59-pywrap" "$IMG" 2>/dev/null | grep -q "Mode:.*0755" || { log "FAIL: verify pywrap mode"; exit 1; }
    $DBFS -R "stat /usr/lib/d59-driver.py" "$IMG" 2>/dev/null | grep -q "Mode:.*0644" || { log "FAIL: verify driver mode"; exit 1; }
    $DBFS -R "stat /usr/bin/vxo-session" "$IMG" 2>/dev/null | grep -q "Mode:.*0755" || { log "FAIL: verify session mode"; exit 1; }
    $DBFS -R "cat /usr/bin/vxo-session" "$IMG" 2>/dev/null | grep -q "D59-WRAP-ARMED" || { log "FAIL: verify armed marker"; exit 1; }
    $DBFS -R "cat /usr/lib/d59-driver.py" "$IMG" 2>/dev/null | grep -q "D59-DUMPED" || { log "FAIL: verify driver marker"; exit 1; }
    # CONTENT round-trip (N44 lesson): cat each file back, cmp byte-for-byte
    for pair in "/usr/bin/d59-pywrap:$D59/d59-pywrap" \
                "/usr/lib/d59-driver.py:$D59/d59-driver.py" \
                "/usr/bin/vxo-session:$D59/d59-vxo-session"; do
        remote=${pair%%:*}; local_f=${pair#*:}
        $DBFS -R "cat $remote" "$IMG" 2>/dev/null > "$EV/rt.tmp"
        cmp -s "$EV/rt.tmp" "$local_f" || { log "FAIL: round-trip $remote"; exit 1; }
    done
    log "inject OK: pywrap + driver + armed session shim (modes + round-trip verified)"
    exit 0
fi

# --- run ------------------------------------------------------------------
[ -f "$IMG" ] || { log "FAIL: no $IMG (run stage first)"; exit 1; }
$DBFS -R "cat /usr/bin/vxo-session" "$IMG" 2>/dev/null | grep -q "D59-WRAP-ARMED" \
    || { log "FAIL: copy not D59-injected; run 'd59-run.sh inject' first"; exit 1; }

"$VXO" status 2>&1 | tee -a "$EV/driver.log" || true
"$VXO" stop   2>&1 | tee -a "$EV/driver.log" || true
sleep 2
now > "$EV/host-t0.txt"
log "launching (host t0=$(cat "$EV/host-t0.txt"))"
"$VXO" start 2>&1 | tee -a "$EV/driver.log"

# wait for guest ssh (<=300 s), record anchors
i=0; SSH_UP=0
while [ $i -lt 300 ]; do
    if $G 'true' 2>/dev/null; then
        SSH_UP=$i
        now > "$EV/host-ssh-up.txt"
        $G 'cat /proc/uptime' > "$EV/guest-anchor-uptime.txt" 2>/dev/null || true
        log "guest ssh up after ${i}s (anchor: $(cat "$EV/guest-anchor-uptime.txt" 2>/dev/null))"
        break
    fi
    i=$((i+1)); sleep 1
done
if [ "$SSH_UP" = 0 ]; then
    log "TIMEOUT waiting for guest ssh; keeping console for diagnosis"
    cp "$WORK/run/console.log" "$EV/console.log" 2>/dev/null || true
    exit 1
fi

# wait for the D59 dump file. cProfile is far slower than D42's importtime
# run, so the cap is generous (1200 s). The driver freezes stats AT the
# first window and writes ~1 s later; the session keeps running.
i=0; DUMPED=0
while [ $i -lt 600 ]; do
    if $G 'test -s /tmp/d59-profile.bin' 2>/dev/null; then
        DUMPED=1
        now > "$EV/host-dump-seen.txt"
        log "dump file present after $((i*2))s past ssh-up"
        break
    fi
    if [ $((i % 15)) = 14 ]; then
        log "still waiting for the dump (+$((i*2))s) — log tails:"
        $G 'tail -2 /home/olpc/.xweetx-session.log 2>/dev/null; tail -2 /home/olpc/.sugar/default/logs/shell.log 2>/dev/null' 2>/dev/null | tee -a "$EV/driver.log"
    fi
    i=$((i+1)); sleep 2
done
[ "$DUMPED" = 1 ] || log "WARN: no dump file within 1200s — collecting anyway for diagnosis"

# first mapped window (corroboration: the D35 watcher's WNEW log)
i=0; PAINTED=0
while [ $i -lt 150 ]; do
    if $G 'grep -q "^WNEW" /tmp/d35-windows.log 2>/dev/null' 2>/dev/null; then
        PAINTED=1
        log "first mapped window seen by the D35 watcher"
        break
    fi
    i=$((i+1)); sleep 2
done
[ "$PAINTED" = 1 ] || log "WARN: no WNEW within 300s after the dump wait"

# settle on Home (the session keeps running after the dump; D42 settled 45 s)
sleep 45
now > "$EV/host-settled.txt"
"$VXO" shot "$EV/home.png" 2>&1 | tee -a "$EV/driver.log" || log "WARN: shot failed"

# sanity: driver fired, session healthy, dump readable
$G 'python3 -V 2>&1' > "$EV/guest-python.txt" 2>&1
$G 'for f in /home/olpc/.xweetx-session.log /home/olpc/.sugar/default/logs/shell.log; do echo "== $f"; grep -n "D59-" "$f" 2>/dev/null | head -8; echo "tracebacks: $(grep -c "^Traceback" "$f" 2>/dev/null)"; done; ls -la /tmp/d59-profile.bin 2>/dev/null' \
    > "$EV/sanity.txt" 2>&1
log "sanity: $(tr '\n' '; ' < "$EV/sanity.txt" | head -c 600)"

# collect guest evidence (-snapshot: collect BEFORE stop)
$G 'cat /tmp/d35-times.log /run/d35-times.log 2>/dev/null' > "$EV/guest-d35-times.log" 2>/dev/null || true
$G 'cat /tmp/d35-windows.log 2>/dev/null' > "$EV/guest-d35-windows.log" 2>&1 || true
$G 'cat /tmp/d35-windows.err 2>/dev/null' > "$EV/guest-d35-windows.err" 2>&1 || true
$G 'cat /home/olpc/.xweetx-session.log 2>/dev/null' > "$EV/guest-session.log" 2>&1 || true
$G 'ls -laR /home/olpc/.sugar/default/logs/ 2>/dev/null' > "$EV/guest-logs-listing.txt" 2>&1 || true
$G 'for f in $(find /home/olpc/.sugar/default/logs -type f 2>/dev/null); do echo "=== FILE: $f ==="; head -c 2000000 "$f"; echo; done' \
    > "$EV/guest-sugar-logs.txt" 2>&1 || true
$G 'ps w' > "$EV/guest-ps.txt" 2>&1 || true
$G 'cat /proc/uptime; echo; free; echo; uname -a' > "$EV/guest-state.txt" 2>&1 || true
# the profile itself + the in-guest datastore entry count (report context)
$G 'cat /tmp/d59-profile.bin' > "$EV/d59-profile.bin" 2>/dev/null || true
$G 'ls /home/olpc/.sugar/default/datastore 2>/dev/null | grep -c "^[0-9a-f-]\{36\}$"' \
    > "$EV/guest-entry-count.txt" 2>&1 || true
cp "$WORK/run/console.log" "$EV/console.log" 2>/dev/null || true

log "evidence collected in $EV ($(du -sh "$EV" 2>/dev/null | cut -f1))"
"$VXO" stop 2>&1 | tee -a "$EV/driver.log" || true
log "DONE — parse on the Pi; report to workshop/reports/"