#!/bin/bash
# d49-killrun.sh — D49 kill proof on the VM (architect note A-117 ③):
# the fsync'd-atomic-metadata-writes + quarantine-never-delete fix
# (patches/ask/sugar3-datastore-0002, series after 0001) against the D47
# kill test that lost 122 of 2000 entries.
#
# usage (on smarty):
#   d49-killrun.sh kill LABEL TARGET_DC    # TARGET_DC=0 -> first partial;
#                                          # N -> kill at first doccount >= N
#   d49-killrun.sh corrupt LABEL N         # inject N zeroed creation_time
#                                          # files offline (no kill), prove the
#                                          # quarantine handler
#
# Arm: the three SERIES pycs (datastore=0001+0002, indexstore=0001,
# metadatastore=0002) injected into a FRESH sparse copy of the kept-aside
# 2000-seed original per run (A-117 ⑤: D49 gets its own fresh copy; the
# old ~/vxo-d47k/ deletion then goes to the owner — cron deletion wall).
# Kill mechanics are D47 killrun v2/v3 verbatim where they overlap:
#   - kill -9 datastore-service AND move its dbus activation aside in ONE
#     remote command (else dbus re-activates within ~2 s and completes the
#     rebuild before the reboot leg);
#   - probe takes the ABSOLUTE index path under argv (the "~" -> /root trap);
#   - activation restored + boot-1 log moved to /root before the reboot leg
#     (boot 2 must be able to start the service and log unambiguously);
#   - stop = QMP powerdown -> 20 s -> TERM -> KILL: with the DS service
#     dead the guest shutdown hangs, so qemu gets TERM = hard stop = the
#     power-cut equivalent (page cache + ext4 journal state lost).
#
# Evidence: ~/d49-results/<mode>-<LABEL>-<ts>/ ; summary ~/d49/summary.tsv
set -u
MODE=${1:?usage: d49-killrun.sh kill LABEL TARGET_DC | corrupt LABEL N}
LABEL=${2:?LABEL required}
ARG3=${3:-0}

ORIG_SEED=$HOME/vxo-d40/rootfs.img.2000seed-1797610206
DIR=$HOME/vxo-d49
IMG=$DIR/rootfs.img
D49=$HOME/d49
VNOSNAP=$HOME/d47/vxo-nosnap.sh          # proven, -snapshot-free variant
DOCCOUNT=$HOME/d47/doccount.py           # generic guest probe (argv path)
O12PY=$HOME/Build/Apps/xweetx/tools/o12-session/py
DBFS=/sbin/debugfs
SP='/usr/lib/python3.14/site-packages/carquinyol'
DSDIR='/home/olpc/.sugar/default/datastore'
DSLOG='/home/olpc/.sugar/default/logs/datastore.log'
ACT='/usr/share/dbus-1/services/org.laptop.sugar.DataStore.service'
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"

export VXO_SRC=$ORIG_SEED                # provenance anchor for source.txt
export VXO_KERNEL=$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage
export VXO_DISPLAY=${VXO_DISPLAY:-17}
export VXO_DIR=$DIR

TS=$(date -u +%Y%m%dT%H%M%SZ)
EV=$HOME/d49-results/$MODE-$LABEL-$TS
mkdir -p "$EV"
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log"; }
gnow() { $G 'python3 -c "import time; print(time.time())"' 2>/dev/null | tr -dc '0-9.\n' | head -1; }
vm_stopped() { ! pgrep -f "qemu-system-i38[6].*vxo-d49" >/dev/null 2>&1; }

dw() { # dw LOCAL REMOTE — overwrite-safe debugfs write (d42/d45 pattern)
    $DBFS -w -R "rm $2" "$IMG" >/dev/null 2>&1 || true
    $DBFS -w -R "write $1 $2" "$IMG" >/dev/null 2>&1 || { log "FAIL: write $2"; return 1; }
}
sha_check() { # sha_check REMOTE LOCAL
    local a b
    a=$($DBFS -R "cat $1" "$IMG" 2>/dev/null | sha256sum | cut -d' ' -f1)
    b=$(sha256sum "$2" | cut -d' ' -f1)
    [ "$a" = "$b" ] || { log "FAIL: sha mismatch $1"; return 1; }
}

inject_series() { # VM STOPPED — the three series pyc into the image
    vm_stopped || { log "FAIL: VM running"; return 1; }
    local m st mode
    for m in datastore indexstore metadatastore; do
        dw "$D49/inject/$m.pyc" "$SP/$m.pyc" || return 1
        sha_check "$SP/$m.pyc" "$D49/inject/$m.pyc" || return 1
        # D47 lesson: NEVER sif mode here — debugfs write already lands a
        # regular 100644 root-owned inode; `sif mode` without S_IFREG gives
        # the guest kernel a "bogus i_mode". Verify instead.
        st=$($DBFS -R "stat $SP/$m.pyc" "$IMG" 2>/dev/null)
        echo "$st" | grep -q 'Type: regular' || { log "FAIL: $m.pyc not regular"; return 1; }
        mode=$(echo "$st" | grep -oE 'Mode: *[0-7]+' | grep -oE '[0-7]+' | head -1)
        case "$mode" in
            *06[46]4) log "injected (series) $SP/$m.pyc (mode $mode)" ;;
            *) log "FAIL: $m.pyc bad mode '$mode'"; return 1 ;;
        esac
    done
}

fresh_copy() { # VM STOPPED — fresh sparse copy of the pristine seed
    vm_stopped || { log "FAIL: a vxo-d49 qemu is running; stop it first"; return 1; }
    [ -f "$ORIG_SEED" ] || { log "FAIL: no $ORIG_SEED"; return 1; }
    mkdir -p "$DIR/run"
    cp --sparse=always "$ORIG_SEED" "$IMG" || { log "FAIL: cp seed -> $IMG"; return 1; }
    { echo "src: $ORIG_SEED"; sha256sum "$ORIG_SEED" | cut -d' ' -f1; date -u +%FT%TZ; } \
        > "$DIR/source.txt"
    touch "$DIR/run/injected"   # seed carries pubkey+shim (D47 prep verified)
    log "fresh copy from pristine seed ($IMG)"
}

wait_ssh() { local i=0
    while [ $i -lt "$1" ]; do $G 'true' 2>/dev/null && return 0; sleep 1; i=$((i + 1)); done
    return 1; }

stage_guest_tools() {
    $G 'mkdir -m 755 -p /tmp/d41-tools /tmp/d35-ev /tmp/d49' 2>/dev/null || true
    cat "$O12PY/session_env.py" | $G 'cat > /tmp/d41-tools/session_env.py' 2>/dev/null \
        || log "WARN: staging session_env.py"
    cat "$DOCCOUNT" | $G 'cat > /tmp/d49/doccount.py' 2>/dev/null || log "WARN: staging doccount.py"
    $G 'chmod 644 /tmp/d41-tools/* /tmp/d49/* 2>/dev/null; true' >/dev/null 2>&1 || true
}

wait_session() {
    wait_ssh 240 || { log "FAIL: guest ssh never came up"; return 1; }
    log "guest ssh up"
    local i=0
    while [ $i -lt 120 ]; do
        $G 'ps w' 2>/dev/null | grep -q 'jarabe.main' && break
        sleep 1; i=$((i + 1))
    done
    $G 'python3 /tmp/d41-tools/session_env.py /tmp/d35-ev/session.env >/dev/null 2>&1
chmod 644 /tmp/d35-ev/session.env 2>/dev/null; chmod 755 /tmp/d35-ev 2>/dev/null
echo "DISPLAY-lines: $(grep -c DISPLAY /tmp/d35-ev/session.env 2>/dev/null)"' \
        > "$EV/session-env.txt" 2>&1 || true
    grep -q "DISPLAY-lines: [1-9]" "$EV/session-env.txt" || log "WARN: session.env incomplete"
    log "session env ok"
}

wait_trigger() { # epoch of 'Trigger index rebuild' in the CURRENT dslog
    local i=0 TRIG=""
    while [ $i -lt 120 ]; do
        TRIG=$($G "grep -m1 'Trigger index rebuild' $DSLOG 2>/dev/null" | grep -oE '^[0-9]+\.?[0-9]*' | head -1)
        [ -n "$TRIG" ] && break
        sleep 1; i=$((i + 1))
    done
    [ -n "$TRIG" ] || return 1
    echo "$TRIG"
}

wait_quiet() { # natural-rebuild completion heuristic (D43/D47)
    local t=$1 max=$2 q=${3:-20} last="" idx s=0 e
    while [ $s -lt "$max" ]; do
        idx=$($G "ls -d $DSDIR/index 2>/dev/null && echo Y || echo N" | tail -1)
        last=$($G "grep 'Index updating' $DSLOG 2>/dev/null | tail -1" | grep -oE '^[0-9]+\.?[0-9]*' | head -1)
        e=$(gnow)
        if [ -n "$last" ]; then
            if awk -v a="$e" -v b="$last" -v q="$q" 'BEGIN{exit !(a-b>=q)}'; then
                [ "$idx" = "Y" ] && { echo "$e"; return 0; }
            fi
        fi
        sleep 5; s=$((s + 5))
    done
    return 1
}

wait_rebuild_done() { # doccount stable across two reads 15 s apart -> echo it
    # (the log-quiet heuristic fired MID-rebuild in K1: the fsync'd series
    # rebuild is far slower than the batch-only arm — the doccount IS the
    # ground truth for completion, so poll that, not the log)
    local prev="" cur i=0
    while [ $i -lt 60 ]; do
        cur=$($G "python3 /tmp/d49/doccount.py $DSDIR/index 2>/dev/null" | tail -1)
        case "$cur" in
            ''|ERR*|-1) prev="" ;;
            *) if [ -n "$prev" ] && [ "$prev" = "$cur" ]; then echo "$cur"; return 0; fi
               prev="$cur" ;;
        esac
        sleep 15; i=$((i + 1))
    done
    echo "${prev:-timeout}"; return 1
}

kill_ds_and_disable() { # ONE remote command: find pid, kill -9, activation aside
    $G "p=\$(ps w | grep '[d]atastore-service' | awk '{print \$1}' | head -1); [ -n \"\$p\" ] && kill -9 \$p; mv $ACT ${ACT}.off-\$(date +%s) 2>/dev/null; true" 2>/dev/null
}
restore_activation() {
    $G "for f in $ACT.off-*; do [ -f \"\$f\" ] && mv \"\$f\" $ACT; done; true" >/dev/null 2>&1 || true
}

rdump_forensics() { # offline post-stop forensics; $1=dumpname $2=extra-echo
    # K1 lesson: after a hard stop the image's inode-bitmap block can be torn
    # ("Inode bitmap checksum does not match") and debugfs refuses to open it.
    # Fix: rdump an e2fsck-repaired COPY (journal replayed = the most
    # consistent crash-time view); the frozen original stays untouched.
    local DUMP=$EV/$1
    local WORKIMG=$D49/work-fsck.img      # one reusable slot; cp overwrites
    local E2FSCK=/sbin/e2fsck
    mkdir -p "$DUMP"
    cp --sparse=always "$IMG" "$WORKIMG" || { log "WARN: work copy for fsck failed"; return 1; }
    "$E2FSCK" -fy "$WORKIMG" > "$EV/e2fsck-$1.log" 2>&1
    log "e2fsck on the work copy rc=$? (repaired-copy only; frozen original untouched)"
    $DBFS -R "rdump $DSDIR $DUMP" "$WORKIMG" > "$EV/rdump-$1.log" 2>&1 \
        || { log "WARN: rdump $1 failed"; return 1; }
    [ -d "$DUMP/datastore" ] || { log "WARN: rdump $1 produced no datastore tree"; return 1; }
    local UUIDS EMPTY KEYS QUARDIRS EU ECT
    # shard-scoped entry count (2-hex-char dirs only — excludes checksums/,
    # index/ and quarantine/ subtrees; K1 counted 2001 with a raw depth-2 find)
    UUIDS=$(find "$DUMP/datastore"/[0-9a-f][0-9a-f] -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l)
    UUIDS_RAW=$(find "$DUMP/datastore" -mindepth 2 -maxdepth 2 -type d 2>/dev/null | wc -l)
    EMPTY=$(find "$DUMP/datastore" -path '*/metadata/*' -type f -size 0 2>/dev/null | wc -l)
    KEYS=$(find "$DUMP/datastore" -path '*/metadata/*' -name '*.key' 2>/dev/null | wc -l)
    QUARDIRS=$(find "$DUMP/datastore" -mindepth 1 -maxdepth 1 -type d -name quarantine 2>/dev/null | wc -l)
    EU=$(find "$DUMP/datastore" -path '*/metadata/uid' -type f -size 0 2>/dev/null | wc -l)
    ECT=$(find "$DUMP/datastore" -path '*/metadata/creation_time' -type f -size 0 2>/dev/null | wc -l)
    { echo "offline dump $1 (post-stop, fsck-repaired copy):"
      echo "  uuid-entry-dirs=$UUIDS (shard-scoped; expect 2000)"
      echo "  uuid-entry-dirs-raw-depth2=$UUIDS_RAW (K1 diagnostic)"
      echo "  empty-metadata-files=$EMPTY"
      echo "  empty-uid-files=$EU"
      echo "  empty-creation_time-files=$ECT"
      echo "  dot-key-leftovers=$KEYS"
      echo "  quarantine-dir-present=$QUARDIRS"
      [ -n "${2:-}" ] && echo "$2"
    } | tee "$EV/forensics-$1.txt"
}

# --------------------------------------------------------------------------
case "$MODE" in
kill)
    TARGET=$ARG3
    log "=== D49 killrun $LABEL (series 0001+0002; target doccount=$TARGET) ==="
    fresh_copy || exit 1
    inject_series || exit 1

    "$VNOSNAP" start >> "$EV/driver.log" 2>&1 || { log "FAIL: vxo start"; exit 1; }
    wait_ssh 240 || { log "FAIL: boot-1 ssh"; "$VNOSNAP" stop >/dev/null 2>&1; exit 1; }
    stage_guest_tools
    wait_session || { "$VNOSNAP" stop >/dev/null 2>&1; exit 1; }
    TRIG=$(wait_trigger) || { log "FAIL: no DS trigger within 120s"; "$VNOSNAP" stop >/dev/null 2>&1; exit 1; }
    echo "$TRIG" > "$EV/boot1-trigger-epoch.txt"
    log "boot-1 rebuild triggered at $TRIG"

    # kill loop: probe doccount every pass (the ssh round-trip paces it);
    # kill the FIRST probe that reaches the target (or the first partial).
    KILLED=""; i=0; BAD=0
    while [ $i -lt 300 ]; do
        DC=$($G "python3 /tmp/d49/doccount.py $DSDIR/index 2>/dev/null" | tail -1)
        case "$DC" in
            ''|ERR*|-1)
                BAD=$((BAD + 1))
                if [ $BAD -ge 10 ]; then
                    log "probe unhealthy ($BAD bad reads) — time-boxed kill at poll #$i"
                    kill_ds_and_disable
                    KILLED="probe-timeout"
                    break
                fi ;;
            *)
                if [ "$DC" -gt 0 ] && [ "$DC" -lt 2000 ]; then
                    if [ "$TARGET" -eq 0 ] || [ "$DC" -ge "$TARGET" ]; then
                        kill_ds_and_disable
                        log "MID-REBUILD KILL at doccount=$DC (poll #$i, target $TARGET)"
                        KILLED="$DC"
                        break
                    fi
                elif [ "$DC" -ge 2000 ]; then
                    log "rebuild COMPLETED before target reached (DC=$DC, target=$TARGET) — killing post-complete; retry with a lower target for a mid-window kill"
                    kill_ds_and_disable
                    KILLED="post-complete:$DC"
                    break
                fi ;;
        esac
        i=$((i + 1))
    done
    echo "$KILLED" > "$EV/killed-at-doccount.txt"
    sleep 2

    # post-kill state
    $G "ls -la $DSDIR 2>/dev/null" > "$EV/post-kill-dsdir.txt" 2>&1 || true
    $G "test -e $DSDIR/index_updated && echo FLAG-UPDATED-PRESENT || echo FLAG-UPDATED-ABSENT" \
        > "$EV/post-kill-flag.txt" 2>&1 || true
    $G "python3 /tmp/d49/doccount.py $DSDIR/index 2>/dev/null" > "$EV/post-kill-doccount.txt" 2>&1 || true
    $G "tail -15 $DSLOG 2>/dev/null" > "$EV/post-kill-dslog.txt" 2>&1 || true

    # activation BACK + boot-1 log to /root (guest /tmp is tmpfs), then the
    # hard stop: QMP powerdown -> guest shutdown hangs (DS dead) -> TERM.
    restore_activation
    $G "cat $DSLOG 2>/dev/null" > "$EV/boot1-datastore-log-full.txt" 2>&1 || true
    $G "mv $DSLOG /root/dslog-boot1-$LABEL-$(date +%s).log 2>/dev/null; true" >/dev/null 2>&1 || true
    cp "$DIR/run/console.log" "$EV/boot1-console.log" 2>/dev/null || true
    "$VNOSNAP" stop > "$EV/stop1.log" 2>&1 || true
    sleep 3
    if grep -q "power-down timed out" "$EV/stop1.log"; then
        echo "TERM (hard stop)" > "$EV/hard-stop.txt"
        log "boot-1 stop: hard stop confirmed (power-down timeout -> TERM)"
    else
        echo "clean-powerdown" > "$EV/hard-stop.txt"
        log "WARN: boot-1 stop looks CLEAN (no power-down timeout) — not a power-cut equivalent; inspect stop1.log"
    fi

    # offline forensics on the frozen image (before boot 2 mutates it)
    rdump_forensics rdump-killed "" || true

    # ---- boot 2 ----
    log "booting the kill copy (boot 2) ..."
    "$VNOSNAP" start >> "$EV/driver.log" 2>&1 || { log "FAIL: boot-2 start"; exit 1; }
    wait_ssh 240 || { log "FAIL: boot-2 ssh"; "$VNOSNAP" stop >/dev/null 2>&1; exit 1; }
    stage_guest_tools   # guest /tmp is tmpfs: re-stage after the reboot
    wait_session || { "$VNOSNAP" stop >/dev/null 2>&1; exit 1; }
    $G 'cut -d" " -f1 /proc/uptime' > "$EV/boot2-uptime-s.txt" 2>&1 || true

    sleep 15
    $G "cat $DSLOG 2>/dev/null" > "$EV/boot2-datastore-log.txt" 2>&1 || true
    DC2=$($G "python3 /tmp/d49/doccount.py $DSDIR/index 2>/dev/null" | tail -1)
    echo "$DC2" > "$EV/boot2-early-doccount.txt"
    if grep -q 'Trigger index rebuild' "$EV/boot2-datastore-log.txt"; then
        echo "REBUILD-TRIGGERED" > "$EV/boot2-verdict.txt"
        log "boot 2: index seen STALE -> full rebuild triggered (0001 flag deferral working)"
        TRIG2_EPOCH=$($G "grep -m1 'Trigger index rebuild' $DSLOG 2>/dev/null" | grep -oE '^[0-9]+\.?[0-9]*' | head -1)
        HOST_T0=$(gnow)
        DCW=$(wait_rebuild_done) || log "WARN: boot-2 doccount not stable within 900s; measuring anyway"
        HOST_T1=$(gnow)
        MT=$($G "find $DSDIR/index -type f -printf '%T@\n' 2>/dev/null | sort -rn | head -1" | tr -dc '0-9.\n' | head -1)
        SPAN_HOST=$(awk -v a="${HOST_T1:-0}" -v b="${HOST_T0:-0}" 'BEGIN{printf "%.1f", a-b}')
        SPAN_GUEST=$(awk -v a="${MT:-0}" -v b="${TRIG2_EPOCH:-0}" 'BEGIN{if (b>0 && a>b) printf "%.1f", a-b; else print "n/a"}')
        { echo "boot-2 rebuild span:"
          echo "  host-side (trigger observed -> doccount stable): ${SPAN_HOST}s (includes stability slack, up to ~30 s)"
          echo "  guest-clock (trigger log -> newest index mtime): ${SPAN_GUEST}s"
          echo "  settled doccount: $DCW"
        } | tee "$EV/boot2-rebuild-span.txt"
        sleep 5
    elif $G "test -e $DSDIR/index_updated" >/dev/null 2>&1; then
        case "$DC2" in
            2000) echo "FAST-PATH-COMPLETE" > "$EV/boot2-verdict.txt"
                  log "boot 2: no trigger, flag present, doccount=2000 — healthy complete state" ;;
            *)    echo "FAST-PATH-PARTIAL-UNSAFE" > "$EV/boot2-verdict.txt"
                  log "boot 2: no trigger, flag present, doccount=$DC2 — UNSAFE (partial index served)" ;;
        esac
    else
        echo "FAST-PATH-NO-FLAG" > "$EV/boot2-verdict.txt"
        log "boot 2: no trigger, no flag — unknown state; inspect dsdir"
    fi

    # ---- final verification ----
    DC3=$($G "python3 /tmp/d49/doccount.py $DSDIR/index 2>/dev/null" | tail -1)
    # shard-scoped live-entry count (K1 lesson: the raw depth-2 find counted a
    # non-shard directory too -> 2001; the diagnostic below names it)
    LIVE=$($G "find $DSDIR/[0-9a-f][0-9a-f] -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l" | tail -1)
    $G "find $DSDIR -mindepth 2 -maxdepth 2 -type d -not -path \"$DSDIR/[0-9a-f][0-9a-f]/*\" 2>/dev/null" \
        > "$EV/boot2-nonshard-depth2-dirs.txt" 2>&1 || true
    QN=$($G "ls $DSDIR/quarantine 2>/dev/null | wc -l" | tail -1)
    QLOG=$($G "grep -c 'Quarantined corrupt entry' $DSLOG 2>/dev/null" | tail -1)
    EMPLIVE=$($G "find $DSDIR -path '*/metadata/*' -type f -size 0 2>/dev/null | wc -l" | tail -1)
    $G "python3 /tmp/d49/doccount.py $DSDIR/index 2>/dev/null" > "$EV/boot2-final-doccount.txt" 2>&1 || true
    $G "ls -la $DSDIR 2>/dev/null" > "$EV/boot2-dsdir.txt" 2>&1 || true
    $G "test -e $DSDIR/index_updated && echo FLAG-UPDATED-PRESENT || echo FLAG-UPDATED-ABSENT" \
        > "$EV/boot2-flag-final.txt" 2>&1 || true
    $G "grep 'Quarantined corrupt entry' $DSLOG 2>/dev/null" > "$EV/quarantine-log-lines.txt" 2>&1 || true
    $G "cat $DSLOG 2>/dev/null" > "$EV/boot2-datastore-log-full.txt" 2>&1 || true
    cp "$DIR/run/console.log" "$EV/boot2-console.log" 2>/dev/null || true
    "$VNOSNAP" shot "$EV/boot2-screen.png" >> "$EV/driver.log" 2>&1 || true
    "$VNOSNAP" stop >> "$EV/driver.log" 2>&1 || true

    VERDICT=$(cat "$EV/boot2-verdict.txt" 2>/dev/null)
    PASS="FAIL"
    # pass: nothing lost (live+quarantined=2000), index lists every
    # non-quarantined entry, zero empty metadata files live, boot 2 rebuilt
    # (the stale path was exercised) or fast-pathed onto a COMPLETE index.
    if [ $((LIVE + QN)) -eq 2000 ] && [ "$DC3" -eq "$LIVE" ] && [ "$EMPLIVE" -eq 0 ] \
       && { [ "$VERDICT" = "REBUILD-TRIGGERED" ] || [ "$VERDICT" = "FAST-PATH-COMPLETE" ]; }; then
        PASS="PASS"
    fi
    { echo "RESULT $MODE $LABEL:"
      echo "  killed-at-doccount: $KILLED (target $TARGET)"
      echo "  hard-stop: $(cat "$EV/hard-stop.txt")"
      echo "  boot-2 verdict: $VERDICT"
      echo "  final-doccount=$DC3  live-entry-dirs=$LIVE  quarantined=$QN (log lines=$QLOG)"
      echo "  empty-metadata-files-live=$EMPLIVE"
      echo "  POST-KILL offline: $(grep uuid-entry-dirs "$EV/forensics-rdump-killed.txt" 2>/dev/null)"
      echo "  VERDICT: $PASS"
    } | tee "$EV/result.txt"
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$MODE" "$LABEL" "$KILLED" "$VERDICT" \
        "$DC3" "$LIVE" "$QN" "$PASS" >> "$D49/summary.tsv"
    log "killrun collected: $EV"
    ;;
# --------------------------------------------------------------------------
corrupt)
    N=$ARG3
    log "=== D49 corrupt-injection $LABEL ($N entries zeroed offline; no kill) ==="
    fresh_copy || exit 1
    inject_series || exit 1

    # pick N uuid entry dirs offline and zero their creation_time value file
    # (debugfs ls prints "inode (links) name" runs — extract uuid-shaped names)
    : > "$D49/empty.bin"
    PICKED=$($DBFS -R "ls $DSDIR/00" "$IMG" 2>/dev/null \
        | grep -oE '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' \
        | head -"$N")
    [ "$(echo "$PICKED" | grep -c .)" -eq "$N" ] || { log "FAIL: could not pick $N uuid dirs from shard 00"; exit 1; }
    for u in $PICKED; do
        dw "$D49/empty.bin" "$DSDIR/00/$u/metadata/creation_time" || exit 1
    done
    log "zeroed creation_time for $N entries: $(echo $PICKED | tr '\n' ' ')"
    echo "$PICKED" > "$EV/corrupted-entries.txt"

    "$VNOSNAP" start >> "$EV/driver.log" 2>&1 || { log "FAIL: vxo start"; exit 1; }
    wait_ssh 240 || { log "FAIL: ssh"; "$VNOSNAP" stop >/dev/null 2>&1; exit 1; }
    stage_guest_tools
    wait_session || { "$VNOSNAP" stop >/dev/null 2>&1; exit 1; }
    TRIG=$(wait_trigger) || { log "FAIL: no DS trigger within 120s"; "$VNOSNAP" stop >/dev/null 2>&1; exit 1; }
    log "rebuild triggered at $TRIG — letting it run to completion"
    HOST_T0=$(gnow)
    DCW=$(wait_rebuild_done) || log "WARN: doccount not stable within 900s; verifying by counts anyway"
    HOST_T1=$(gnow)
    log "rebuild settled at doccount=$DCW after ~$(awk -v a="${HOST_T1:-0}" -v b="${HOST_T0:-0}" 'BEGIN{printf "%.0f", a-b}')s (host-side)"
    sleep 5

    DC3=$($G "python3 /tmp/d49/doccount.py $DSDIR/index 2>/dev/null" | tail -1)
    LIVE=$($G "find $DSDIR/[0-9a-f][0-9a-f] -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l" | tail -1)
    QN=$($G "ls $DSDIR/quarantine 2>/dev/null | wc -l" | tail -1)
    QLOG=$($G "grep -c 'Quarantined corrupt entry' $DSLOG 2>/dev/null" | tail -1)
    EMPLIVE=$($G "find $DSDIR -path '*/metadata/*' -type f -size 0 2>/dev/null | wc -l" | tail -1)
    $G "grep 'Quarantined corrupt entry' $DSLOG 2>/dev/null" > "$EV/quarantine-log-lines.txt" 2>&1 || true
    $G "ls -la $DSDIR/quarantine 2>/dev/null" > "$EV/quarantine-dir.txt" 2>&1 || true
    $G "cat $DSLOG 2>/dev/null" > "$EV/datastore-log-full.txt" 2>&1 || true
    $G "ls -la $DSDIR 2>/dev/null" > "$EV/dsdir.txt" 2>&1 || true
    "$VNOSNAP" shot "$EV/screen.png" >> "$EV/driver.log" 2>&1 || true
    "$VNOSNAP" stop >> "$EV/driver.log" 2>&1 || true
    sleep 3

    # offline: the quarantined entries must be INTACT under quarantine/
    rdump_forensics rdump-post "expect: quarantine holds $N dirs; live=$((2000 - N))" || true
    QOFF=$(find "$EV/rdump-post/datastore/quarantine" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l)

    PASS="FAIL"
    if [ "$QN" -eq "$N" ] && [ "$QOFF" -eq "$N" ] && [ "$QLOG" -ge "$N" ] \
       && [ $((LIVE + QN)) -eq 2000 ] && [ "$DC3" -eq "$LIVE" ]; then
        PASS="PASS"
    fi
    { echo "RESULT $MODE $LABEL:"
      echo "  corrupted: $N entries (creation_time zeroed offline)"
      echo "  quarantined live=$QN offline=$QOFF (log lines=$QLOG; expect $N each)"
      echo "  live-entry-dirs=$LIVE (expect $((2000 - N)))  final-doccount=$DC3 (expect $((2000 - N)))"
      echo "  empty-metadata-files-live=$EMPLIVE (the zeroed ones moved to quarantine)"
      echo "  VERDICT: $PASS"
    } | tee "$EV/result.txt"
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$MODE" "$LABEL" "corrupt=$N" "quar=$QN" \
        "$DC3" "$LIVE" "$PASS" >> "$D49/summary.tsv"
    log "corrupt run collected: $EV"
    ;;
*)
    echo "FAIL: mode must be kill|corrupt" >&2; exit 1 ;;
esac