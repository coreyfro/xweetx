#!/bin/bash
# d49-ab.sh — D49 A/B: the rebuild-time cost of 0002(a)'s fsync'd metadata
# writes, run TOGETHER WITH the 0001 batching patch (the intended ship
# configuration), against the batch-only arm (0001 alone). TASKS.md D49:
# "A/B the rebuild time cost of (a), and run it together with the D47
# batching patch."
#
# Methodology = D47 §3 verbatim: same kept-aside 2000-seed image, same timed
# driver (drv47.py — construct -> _index_updating False wall time), -snapshot
# boots (runtime writes discarded; only offline injection persists), arms
# INTERLEAVED in ONE workspace (S1 B1 S2 B2 S3) so host drift hits both arms.
# The shipped control arm (20.11-20.17 s) is D47 §3's existing data; not re-run.
#
# Arm S (series)   = ~/d49/inject/{datastore,indexstore,metadatastore}.pyc
#                    (0001 batching + 0002 fsync/quarantine)
# Arm B (batch)    = ~/d47/inject/{datastore,indexstore}.pyc (0001) +
#                    the SHIPPED metadatastore.pyc extracted from the pristine
#                    seed (no fsync fix) — D47's arm B, rebuilt identically
#
# Usage: d49-ab.sh prep      # workspace + shipped-metadatastore extraction
#        d49-ab.sh           # full S1 B1 S2 B2 S3 sequence
# Evidence: ~/d49-results/ab-<LABEL>-<ts>/ ; table ~/d49/summary-ab.tsv
set -u

D49=$HOME/d49
D47=$HOME/d47
ORIG_SEED=$HOME/vxo-d40/rootfs.img.2000seed-1797610206
ABDIR=$HOME/vxo-d49ab                    # OWN workspace — D47's ~/vxo-d47 untouched
VXO=$HOME/d45/vxo.sh                     # -snapshot variant (byte-identical tools/vxo.sh)
DBFS=/sbin/debugfs
export VXO_SRC=$ORIG_SEED
export VXO_DIR=$ABDIR                   # vxo.sh: state dir (rootfs.img/source.txt/run)
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
export VXO_DISPLAY=${VXO_DISPLAY:-17}
DSLOG='/home/olpc/.sugar/default/logs/datastore.log'
DSDIR='/home/olpc/.sugar/default/datastore'
SP='/usr/lib/python3.14/site-packages/carquinyol'
ACT='/usr/share/dbus-1/services/org.laptop.sugar.DataStore.service'
O12PY=$HOME/Build/Apps/xweetx/tools/o12-session/py
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"

MODE=${1:-full}
TS=$(date -u +%Y%m%dT%H%M%SZ)
EVROOT=$HOME/d49-results
mkdir -p "$EVROOT" "$D49"
SUM=$D49/summary-ab.tsv
ABIMG=$ABDIR/rootfs.img
log() { echo "[$(date -u +%H:%M:%S)] $*"; }
vm_stopped() { ! pgrep -f "qemu-system-i38[6].*vxo-d49ab" >/dev/null 2>&1; }

dw() { $DBFS -w -R "rm $2" "$ABIMG" >/dev/null 2>&1 || true
       $DBFS -w -R "write $1 $2" "$ABIMG" >/dev/null 2>&1; }
sha_check() { local a b
    a=$($DBFS -R "cat $1" "$ABIMG" 2>/dev/null | sha256sum | cut -d' ' -f1)
    b=$(sha256sum "$2" | cut -d' ' -f1)
    [ "$a" = "$b" ]; }

inject_arm() { # inject_arm S|B — VM STOPPED; swap the carquinyol pyc set
    vm_stopped || { log "FAIL: VM running (inject needs it stopped)"; return 1; }
    local src_ds src_ix src_md
    if [ "$1" = "S" ]; then
        src_ds=$D49/inject/datastore.pyc
        src_ix=$D49/inject/indexstore.pyc
        src_md=$D49/inject/metadatastore.pyc
    else
        src_ds=$D47/inject/datastore.pyc
        src_ix=$D47/inject/indexstore.pyc
        src_md=$D49/orig-shipped/metadatastore.pyc
    fi
    for f in "$src_ds" "$src_ix" "$src_md"; do
        [ -f "$f" ] || { log "FAIL: missing $f"; return 1; }
    done
    dw "$src_ds" "$SP/datastore.pyc"      && sha_check "$SP/datastore.pyc" "$src_ds"      || { log "FAIL: inject datastore"; return 1; }
    dw "$src_ix" "$SP/indexstore.pyc"     && sha_check "$SP/indexstore.pyc" "$src_ix"     || { log "FAIL: inject indexstore"; return 1; }
    dw "$src_md" "$SP/metadatastore.pyc"  && sha_check "$SP/metadatastore.pyc" "$src_md"  || { log "FAIL: inject metadatastore"; return 1; }
    log "injected arm $1 (ds+ix+md sha-verified)"
}

wait_ssh() { local i=0
    while [ $i -lt "$1" ]; do $G 'true' 2>/dev/null && return 0; sleep 1; i=$((i+1)); done
    return 1; }

stage_guest_tools() {
    $G 'mkdir -m 755 -p /tmp/d41-tools /tmp/d35-ev /tmp/d49' 2>/dev/null
    cat "$O12PY/session_env.py" | $G 'cat > /tmp/d41-tools/session_env.py' 2>/dev/null
    cat "$D47/drv47.py"         | $G 'cat > /tmp/d49/drv47.py' 2>/dev/null
    cat "$D47/doccount.py"      | $G 'cat > /tmp/d49/doccount.py' 2>/dev/null
    printf '%s\n' '#!/bin/sh' 'set -a' '. /tmp/d35-ev/session.env' 'set +a' \
        'cd /tmp' 'exec python3 /tmp/d49/drv47.py' \
        | $G 'cat > /tmp/d49/launch-drv.sh' 2>/dev/null
    $G 'chmod 644 /tmp/d41-tools/* /tmp/d49/* 2>/dev/null; chmod 755 /tmp/d49/launch-drv.sh 2>/dev/null
chown -R olpc:olpc /tmp/d49 2>/dev/null; true' >/dev/null 2>&1 || true
}

wait_session() {
    wait_ssh 240 || { log "FAIL: guest ssh never came up"; return 1; }
    log "guest ssh up"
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

wait_rebuild_stable() { # doccount stable across two reads 15 s apart -> echo it
    local prev="" cur i=0
    while [ $i -lt 60 ]; do
        cur=$($G "python3 /tmp/d49/doccount.py $DSDIR/index 2>/dev/null" | tail -1)
        case "$cur" in
            ''|ERR*|-1) prev="" ;;
            *) if [ -n "$prev" ] && [ "$prev" = "$cur" ]; then echo "$cur"; return 0; fi
               prev="$cur" ;;
        esac
        sleep 15; i=$((i+1))
    done
    echo "${prev:-timeout}"; return 1
}

run_arm() { # run_arm LABEL ARM
    local LABEL=$1 ARM=$2
    EV=$EVROOT/ab-$LABEL-$TS
    mkdir -p "$EV"
    log "=== ab $LABEL (arm $ARM) ==="
    vm_stopped || { log "FAIL: qemu still running"; return 1; }
    inject_arm "$ARM" || return 1

    "$VXO" start >> "$EV/vxo-start.log" 2>&1 || { log "FAIL: vxo start"; return 1; }
    # staging needs the guest sshd UP first (S1 lesson 2026-12-18: staging
    # before ssh came up -> every cat|ssh pipe failed silently -> the doccount
    # probe spun 900 s on a missing /tmp file). Then verify nothing staged
    # zero-byte (d47 harness fault #3 pattern).
    wait_ssh 240 || { log "FAIL: guest ssh never came up"; "$VXO" stop >/dev/null 2>&1; return 1; }
    stage_guest_tools
    bad=$($G 'for f in /tmp/d41-tools/* /tmp/d49/*; do s=$(wc -c < "$f"); [ "$s" -eq 0 ] && echo "$f"; done; true')
    [ -z "$bad" ] || { log "FAIL: zero-byte staged: $bad"; "$VXO" stop >/dev/null 2>&1; return 1; }
    log "staged ok"
    wait_session || { "$VXO" stop >/dev/null 2>&1; return 1; }

    # natural rebuild first (D47 §3: same warm-up for every arm), then reset
    local TRIG i=0
    while [ $i -lt 120 ]; do
        TRIG=$($G "grep -m1 'Trigger index rebuild' $DSLOG 2>/dev/null" | grep -oE '^[0-9]+\.?[0-9]*' | head -1)
        [ -n "$TRIG" ] && break
        sleep 1; i=$((i+1))
    done
    [ -n "$TRIG" ] || { log "FAIL: no natural trigger in 120 s"; "$VXO" stop >/dev/null 2>&1; return 1; }
    log "natural trigger at $TRIG"
    local NDC
    NDC=$(wait_rebuild_stable) || log "WARN: natural rebuild not stable in 900 s"
    log "natural rebuild settled at doccount=$NDC"

    # stop the live service + activation aside, then the timed driver (D47 route)
    local PID DPID
    PID=$($G "ps w | grep '[d]atastore-service' | awk '{print \$1}'" | head -1)
    log "stopping live datastore-service pid=${PID:-none} (SIGTERM)"
    [ -n "$PID" ] && $G "kill -TERM $PID" 2>/dev/null
    sleep 3
    $G "mv $ACT ${ACT}.off-$(date +%s)" 2>/dev/null || log "WARN: activation move-aside failed"

    $G "nohup su olpc -c 'D47_ARM=$ARM D47_LABEL=$LABEL sh /tmp/d49/launch-drv.sh' > /tmp/d49/drv.log 2>&1 < /dev/null &" \
        >/dev/null 2>&1 || log "WARN: driver launch failed"
    sleep 6
    DPID=$($G "pgrep -f 'drv47.py' | head -1" 2>/dev/null | tr -dc '0-9\n' | head -1)
    log "driver launched pid=${DPID:-none}"

    i=0
    while [ $i -lt 90 ]; do
        if $G "grep -qE 'SUMMARY arm=|CAP reached' /tmp/d49/drv.log 2>/dev/null"; then
            log "driver finished (+$((i*10)) s of polling)"
            break
        fi
        sleep 10; i=$((i+1))
    done
    $G 'cat /tmp/d49/drv.log' > "$EV/drv.log" 2>&1 || true
    $G "cat $DSLOG 2>/dev/null" > "$EV/datastore-log.txt" 2>&1 || true
    $G "mv ${ACT}.off-* $ACT 2>/dev/null; true" >/dev/null 2>&1 || true

    local SUMLINE ENT
    SUMLINE=$(grep -m1 'SUMMARY arm=' "$EV/drv.log" 2>/dev/null)
    ENT=$(grep -m1 'ENTRIES-ON-DISK' "$EV/drv.log" 2>/dev/null | grep -oE '[0-9]+$')
    if [ -n "$SUMLINE" ]; then
        echo "$SUMLINE" > "$EV/summary-line.txt"
        echo "$ENT" > "$EV/entries-on-disk.txt"
        local span dc iu dclean
        span=$(echo "$SUMLINE" | grep -oE 'span_s=[0-9.]+' | cut -d= -f2)
        dc=$(echo "$SUMLINE" | grep -oE 'doccount=[0-9]+' | cut -d= -f2)
        iu=$(echo "$SUMLINE" | grep -oE 'index_updated=\w+' | cut -d= -f2)
        dclean=$(echo "$SUMLINE" | grep -oE 'ds_clean=\w+' | cut -d= -f2)
        printf 'ab\t%s\t%s\t%s\t%s\t%s\t%s\n' "$LABEL" "$ARM" "$span" "$dc" "$iu" "$dclean" >> "$SUM"
        log "$LABEL result: arm=$ARM span=${span}s doccount=$dc entries=$ENT flags=$iu/$dclean"
    else
        log "FAIL: no SUMMARY line in drv.log (CAP or crash?) — see $EV/drv.log"
        printf 'ab\t%s\t%s\tNO-SUMMARY\t\t\t\n' "$LABEL" "$ARM" >> "$SUM"
    fi

    "$VXO" stop >> "$EV/vxo-stop.log" 2>&1
    sleep 3
    vm_stopped || log "WARN: qemu lingered after stop"
}

if [ "$MODE" = "prep" ]; then
    # one-time: shipped metadatastore.pyc out of the pristine seed (D47's orig/
    # backup only covers datastore+indexstore — verified 2026-12-18)
    mkdir -p "$D49/orig-shipped"
    if [ ! -f "$D49/orig-shipped/metadatastore.pyc" ]; then
        $DBFS -R "cat $SP/metadatastore.pyc" "$ORIG_SEED" > "$D49/orig-shipped/metadatastore.pyc" 2>/dev/null
        log "extracted shipped metadatastore.pyc: $(sha256sum "$D49/orig-shipped/metadatastore.pyc" | cut -d' ' -f1)"
    else
        log "shipped metadatastore.pyc backup already present"
    fi
    # fresh workspace: seed copy + source.txt anchor (do_start keeps it then)
    vm_stopped || { log "FAIL: qemu running"; exit 1; }
    if [ ! -f "$ABDIR/source.txt" ] || ! sha256sum "$ORIG_SEED" | grep -qF "$(sed -n 2p "$ABDIR/source.txt" 2>/dev/null)"; then
        mkdir -p "$ABDIR"
        cp --sparse=always "$ORIG_SEED" "$ABIMG"   # overwrite-safe; no rm needed
        { echo "src: $ORIG_SEED"; sha256sum "$ORIG_SEED" | cut -d' ' -f1; date -u +%FT%TZ; } > "$ABDIR/source.txt"
        log "fresh $ABDIR workspace from the seed"
    else
        log "workspace present and seed-anchored"
    fi
    exit 0
fi

# full sequence — interleaved so host drift hits both arms equally
run_arm S1 S || exit 1
run_arm B1 B || exit 1
run_arm S2 S || exit 1
run_arm B2 B || exit 1
run_arm S3 S || exit 1
log "=== d49-ab sequence complete ==="
cat "$SUM"