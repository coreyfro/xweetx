#!/bin/bash
# d49-natspan.sh — D49 A/B (deliverable metric): the NATURAL rebuild span of
# the series arm (0001 batching + 0002 fsync'd metadata writes) vs the
# batch-only arm (0001 alone), measured where 0002(a)'s cost actually lands:
# the rebuild's per-entry metadata write-back.
#
# Why not the drv47 route (d49-ab.sh)? __update_index_cb writes metadata back
# ONLY for missing props (filesize/timestamp/creation_time). The seed lacks
# some -> the first (natural) rebuild pays the write-back; a driver rebuild
# after a natural warm-up finds every prop present -> stores nothing -> never
# touches the fsync'd path. Verified 2026-12-18: S-arm driver span 8.08 s ==
# D47's batch-only driver spans, while the same arm's natural rebuild took
# ~48 s to settle. The natural span IS the number the D49 row asks for.
#
# Method per run: fresh -snapshot boot of the seed + the arm's pyc set ->
# guest-side span poller (spol.py: xapian doccount every 2 s; prints the
# guest epoch when doccount first hits the target) -> trigger epoch from the
# guest log -> span = hit_epoch - trigger_epoch (BOTH guest clock: exact, no
# ssh round-trip noise, no log-quiet heuristic). Then verify doccount/flags.
# Order interleaved S B S B S B in ONE workspace so host drift hits both.
#
# Usage: d49-natspan.sh            # full S1 B1 S2 B2 S3 B3
# Evidence: ~/d49-results/ns-<LABEL>-<ts>/ ; table ~/d49/summary-natspan.tsv
set -u

D49=$HOME/d49
D47=$HOME/d47
ORIG_SEED=$HOME/vxo-d40/rootfs.img.2000seed-1797610206
ABDIR=$HOME/vxo-d49ab                    # same workspace as d49-ab.sh (sequential use only)
VXO=$HOME/d45/vxo.sh
DBFS=/sbin/debugfs
export VXO_SRC=$ORIG_SEED
export VXO_DIR=$ABDIR
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
export VXO_DISPLAY=${VXO_DISPLAY:-17}
DSLOG='/home/olpc/.sugar/default/logs/datastore.log'
DSDIR='/home/olpc/.sugar/default/datastore'
SP='/usr/lib/python3.14/site-packages/carquinyol'
ACT='/usr/share/dbus-1/services/org.laptop.sugar.DataStore.service'
O12PY=$HOME/Build/Apps/xweetx/tools/o12-session/py
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"

TS=$(date -u +%Y%m%dT%H%M%SZ)
EVROOT=$HOME/d49-results
mkdir -p "$EVROOT"
SUM=$D49/summary-natspan.tsv
ABIMG=$ABDIR/rootfs.img
log() { echo "[$(date -u +%H:%M:%S)] $*"; }
vm_stopped() { ! pgrep -f "qemu-system-i38[6].*vxo-d49ab" >/dev/null 2>&1; }

dw() { $DBFS -w -R "rm $2" "$ABIMG" >/dev/null 2>&1 || true
       $DBFS -w -R "write $1 $2" "$ABIMG" >/dev/null 2>&1; }
sha_check() { local a b
    a=$($DBFS -R "cat $1" "$ABIMG" 2>/dev/null | sha256sum | cut -d' ' -f1)
    b=$(sha256sum "$2" | cut -d' ' -f1)
    [ "$a" = "$b" ]; }

inject_arm() { # S = series (d49/inject), B = batch-only (d47/inject + shipped metadatastore)
    vm_stopped || { log "FAIL: VM running"; return 1; }
    local src_ds src_ix src_md
    if [ "$1" = "S" ]; then
        src_ds=$D49/inject/datastore.pyc; src_ix=$D49/inject/indexstore.pyc; src_md=$D49/inject/metadatastore.pyc
    else
        src_ds=$D47/inject/datastore.pyc; src_ix=$D47/inject/indexstore.pyc; src_md=$D49/orig-shipped/metadatastore.pyc
    fi
    dw "$src_ds" "$SP/datastore.pyc"     && sha_check "$SP/datastore.pyc" "$src_ds"     || { log "FAIL: inject datastore"; return 1; }
    dw "$src_ix" "$SP/indexstore.pyc"    && sha_check "$SP/indexstore.pyc" "$src_ix"    || { log "FAIL: inject indexstore"; return 1; }
    dw "$src_md" "$SP/metadatastore.pyc" && sha_check "$SP/metadatastore.pyc" "$src_md" || { log "FAIL: inject metadatastore"; return 1; }
    log "injected arm $1 (sha-verified)"
}

wait_ssh() { local i=0
    while [ $i -lt "$1" ]; do $G 'true' 2>/dev/null && return 0; sleep 1; i=$((i+1)); done
    return 1; }

stage_guest_tools() {
    $G 'mkdir -m 755 -p /tmp/d41-tools /tmp/d35-ev /tmp/d49' 2>/dev/null
    cat "$O12PY/session_env.py" | $G 'cat > /tmp/d41-tools/session_env.py' 2>/dev/null
    cat "$D49/spol.py"          | $G 'cat > /tmp/d49/spol.py' 2>/dev/null
    cat "$D47/doccount.py"      | $G 'cat > /tmp/d49/doccount.py' 2>/dev/null
    printf '%s\n' '#!/bin/sh' 'set -a' '. /tmp/d35-ev/session.env' 'set +a' \
        'cd /tmp' 'exec python3 /tmp/d49/spol.py' \
        | $G 'cat > /tmp/d49/launch-spol.sh' 2>/dev/null
    $G 'chmod 644 /tmp/d41-tools/* /tmp/d49/* 2>/dev/null; chmod 755 /tmp/d49/launch-spol.sh 2>/dev/null
chown -R olpc:olpc /tmp/d49 2>/dev/null; true' >/dev/null 2>&1 || true
}

wait_session() {
    wait_ssh 240 || { log "FAIL: guest ssh never came up"; return 1; }
    local i=0
    while [ $i -lt 150 ]; do
        $G 'ps w' 2>/dev/null | grep -q 'jarabe.main' && break
        sleep 1; i=$((i+1))
    done
    $G 'python3 /tmp/d41-tools/session_env.py /tmp/d35-ev/session.env >/dev/null 2>&1
chmod 644 /tmp/d35-ev/session.env 2>/dev/null; chmod 755 /tmp/d35-ev 2>/dev/null
echo "DISPLAY-lines: $(grep -c DISPLAY /tmp/d35-ev/session.env 2>/dev/null)"' \
        > "$EV/session-env.txt" 2>&1 || true
    grep -q "DISPLAY-lines: [1-9]" "$EV/session-env.txt" || log "WARN: session.env incomplete"
    log "session env ok"
}

run_arm() { # run_arm LABEL ARM
    local LABEL=$1 ARM=$2
    EV=$EVROOT/ns-$LABEL-$TS
    mkdir -p "$EV"
    log "=== natspan $LABEL (arm $ARM) ==="
    vm_stopped || { log "FAIL: qemu running"; return 1; }
    inject_arm "$ARM" || return 1
    "$VXO" start >> "$EV/vxo-start.log" 2>&1 || { log "FAIL: vxo start"; return 1; }
    wait_ssh 240 || { log "FAIL: ssh never came up"; "$VXO" stop >/dev/null 2>&1; return 1; }
    stage_guest_tools
    bad=$($G 'for f in /tmp/d41-tools/* /tmp/d49/*; do s=$(wc -c < "$f"); [ "$s" -eq 0 ] && echo "$f"; done; true')
    [ -z "$bad" ] || { log "FAIL: zero-byte staged: $bad"; "$VXO" stop >/dev/null 2>&1; return 1; }
    wait_session || { "$VXO" stop >/dev/null 2>&1; return 1; }

    # span poller first (index may not exist yet; spol.py tolerates that),
    # then wait for the trigger; span = spol HIT epoch - log trigger epoch
    $G 'nohup python3 /tmp/d49/spol.py '$DSDIR'/index 2000 2 > /tmp/d49/span.log 2>&1 &' >/dev/null 2>&1 \
        || log "WARN: spol launch failed"
    local TRIG i=0
    while [ $i -lt 180 ]; do
        TRIG=$($G "grep -m1 'Trigger index rebuild' $DSLOG 2>/dev/null" | grep -oE '^[0-9]+\.?[0-9]*' | head -1)
        [ -n "$TRIG" ] && break
        sleep 1; i=$((i+1))
    done
    [ -n "$TRIG" ] || { log "FAIL: no trigger in 180 s"; "$VXO" stop >/dev/null 2>&1; return 1; }
    log "trigger at $TRIG (guest clock)"

    i=0
    while [ $i -lt 96 ]; do   # cap 960 s
        if $G 'grep -q "^HIT " /tmp/d49/span.log 2>/dev/null'; then break; fi
        sleep 10; i=$((i+1))
    done
    $G 'cat /tmp/d49/span.log' > "$EV/span.log" 2>&1 || true
    $G "cat $DSLOG 2>/dev/null" > "$EV/datastore-log.txt" 2>&1 || true
    $G "python3 /tmp/d49/doccount.py $DSDIR/index 2>/dev/null" > "$EV/final-doccount.txt" 2>&1 || true
    $G "test -e $DSDIR/index_updated && echo yes || echo no" > "$EV/flag-index_updated.txt" 2>&1 || true
    $G "test -e $DSDIR/ds_clean && echo yes || echo no" > "$EV/flag-ds_clean.txt" 2>&1 || true
    $G "grep -cE 'Quarantined corrupt entry' $DSLOG 2>/dev/null" > "$EV/quarantine-lines.txt" 2>&1 || true

    local HIT SPAN DC IU DCL QL
    HIT=$(grep -m1 '^HIT ' "$EV/span.log" 2>/dev/null | awk '{print $2}')
    DC=$(tail -1 "$EV/final-doccount.txt" 2>/dev/null)
    IU=$(cat "$EV/flag-index_updated.txt" 2>/dev/null)
    DCL=$(cat "$EV/flag-ds_clean.txt" 2>/dev/null)
    QL=$(cat "$EV/quarantine-lines.txt" 2>/dev/null | tail -1)
    if [ -n "$HIT" ]; then
        SPAN=$(awk -v h="$HIT" -v t="$TRIG" 'BEGIN{printf "%.1f", h-t}')
        echo "$SPAN" > "$EV/span-s.txt"
        printf 'ns\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$LABEL" "$ARM" "$SPAN" "$DC" "$IU" "$DCL" "$QL" >> "$SUM"
        log "$LABEL result: arm=$ARM span=${SPAN}s doccount=$DC flags=$IU/$DCL quar_lines=$QL"
    else
        log "FAIL: spol never HIT (see $EV/span.log)"
        printf 'ns\t%s\t%s\tNO-HIT\t%s\t%s\t%s\t%s\n' "$LABEL" "$ARM" "$DC" "$IU" "$DCL" "$QL" >> "$SUM"
    fi
    "$VXO" stop >> "$EV/vxo-stop.log" 2>&1
    sleep 3
}

if [ ! -f "$D49/spol.py" ]; then
    log "FAIL: $D49/spol.py missing (scp it over first)"; exit 1
fi
run_arm S1 S || exit 1
run_arm B1 B || exit 1
run_arm S2 S || exit 1
run_arm B2 B || exit 1
run_arm S3 S || exit 1
run_arm B3 B || exit 1
log "=== natspan sequence complete ==="
cat "$SUM"