#!/bin/bash
# d56-run.sh — D56: nine-activity launch times in the VM (WP-19 / K16 baseline;
# A-120 order: after D55, D54, D53).
#
# Method (row text): D40-seeded boot of the v02chat rootfs; launch each of the
# nine from the Home ring by XTEST (pointer parked between launches, A-116 ③);
# time click → first activity window (D35 watcher WNEW, guest clock) and click
# → the activity's toolbar reachable in AT-SPI (d56-atspi.py probe encounter
# epoch, poll-bounded); close with the Stop button; 2 rounds, one fresh boot
# per round (-snapshot: identical cold state each boot; the host page cache is
# warm for both rounds — labelled in the report). Note any launch that needs a
# second click. EVERY NUMBER IS A VM NUMBER (QEMU TCG pentium2, 256 MB, Xvfb +
# socat bridge, D35 test kernel). Card lane untouched (A-96); luthic untouched.
#
# Subcommands:
#   explore        boot #1 (pre-inject): seed check, home tree, 9-icon table,
#                  verbose cycles for Calculate + Terminal + Maze (no watcher
#                  yet — frame-poll timing, coarse; validates the mechanism)
#   inject         (VM stopped) D35-instrument ~/vxo-d56/rootfs.img + verify
#   measure N      fresh boot; full nine-activity round; collect; stop
#
# Proven patterns reused: tools/vxo.sh (repo copy, sha-pinned both ends),
# d35-inject.sh + d35-watch.py (~/d35-inject/), D41 staging/umask/set-a
# lessons, D48 guards/shots/park, D36 as-olpc runner, o12 session_env.py.
# Evidence: ~/d56-results/d56-<ts>-<cmd>[-rN]/ — driver.log, shots/,
# summary-rN.tsv, icons-rN.txt, trees, watcher excerpts, findings.
# Harness repo copy: workshop/reports/d56-evidence/harness/ (this file + the two .py).
set -u
# D57 reuse: every path below is env-overridable; the defaults are the exact
# D56 values, so an unparameterised run behaves identically to the D56 harness.
D56=${D56:-$HOME/d56}
EVBASE=${EVBASE:-$HOME/d56-results}
VXO=$D56/vxo.sh
export VXO_DIR=${VXO_DIR:-$HOME/vxo-d56}
export VXO_SRC=${VXO_SRC:-$HOME/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4}
export VXO_KERNEL=${VXO_KERNEL:-$HOME/Build/Apps/buildroot/output/qemu-d35-src/arch/x86/boot/bzImage}
export VXO_DISPLAY=17
export VXO_SEED_INTRO=1
WINLOG=/tmp/d35-windows.log          # guest path (D35 watcher)
TOOLS=/tmp/d56-tools                 # guest path
SEV=/tmp/d35-ev                      # guest path (session.env; D35 convention)
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -p 2222 root@127.0.0.1"
# NB: NO ssh -n here — stage_tools pipes file data THROUGH ssh's stdin
# (`cat f | $G 'cat > dest'`); -n sends that stdin to /dev/null and every
# staged file comes out zero-byte (caught by the staging verifier, calibrate
# run 2026-12-19). Loops that must not lose their stdin use arrays +
# here-strings instead (see attempt_stop_close).

ACT_ORDER="Calculate Chat Maze Memorize Paint Read Terminal TurtleBlocks Write"
bundle_of() {
    case "$1" in
        Calculate)    echo org.laptop.Calculate ;;
        Chat)         echo org.laptop.Chat ;;
        Maze)         echo vu.lux.olpc.Maze ;;
        Memorize)     echo org.laptop.Memorize ;;
        Paint)        echo org.laptop.Oficina ;;
        Read)         echo org.laptop.sugar.ReadActivity ;;
        Terminal)     echo org.laptop.Terminal ;;
        TurtleBlocks) echo org.laptop.TurtleArtActivity ;;
        Write)        echo org.laptop.AbiWordActivity ;;
        *)            echo "" ;;
    esac
}

# bounds in seconds (all waits bounded; generous under TCG)
SSH_WAIT=180; JARABE_WAIT=150; HOME_GATE=160; RING_GATE=240; HOME_SETTLE=10
WNEW1=240; WNEW2=180; PROBE_MAX=150; CLOSE1=6; CLOSE2=40
PARK_X=150; PARK_Y=150               # A-116 ③: away from icons/corners/edges

CMD=${1:-}
TS=$(date -u +%Y%m%dT%H%M%SZ)
case "$CMD" in
    explore)        EV=$EVBASE/d56-$TS-explore ;;
    calibrate)      EV=$EVBASE/d56-$TS-calibrate ;;
    inject)         EV=$EVBASE/d56-$TS-inject ;;
    measure)        EV=$EVBASE/d56-$TS-r${2:-?} ;;
    *) echo "usage: d56-run.sh explore|calibrate|inject|measure N" >&2; exit 2 ;;
esac
mkdir -p "$EV/shots"
SUMMARY=$EV/summary.tsv
printf 'r\tact\tbundle\ticon\tpress_epoch\twindow_epoch\td1\ttoolbar_epoch\td2\tsecond\tdialog\tclose_epoch\tnotes\n' > "$SUMMARY"

log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a "$EV/driver.log"; }

shot() { # shot NAME — xwd + png, epoch in the name (D48 pattern)
    local n=$1 t e f
    t=$(date +%s.%N); e=${t%.*}
    f="$EV/shots/$n-$e.xwd"
    DISPLAY=:17 xwd -root -silent > "$f" 2>/dev/null && \
        convert "$f" "${f%.xwd}.png" 2>/dev/null
    echo "$t $n" >> "$EV/shots-index.txt"
}

# guest runners -------------------------------------------------------------
run_as() { # run_as "INNER-CMD" — as olpc with session.env (no inner quotes!)
    $G "sh $TOOLS/d36-as-olpc.sh \"$1\"" 2>>"$EV/run-as.err"
}
guest_press() { # guest_press ARGS... — logged verbatim
    local out
    out=$(run_as "python3 $TOOLS/d56-press.py $*")
    echo "$out" >> "$EV/press.log"
    echo "$out"
}
as_root() { $G "$1" 2>>"$EV/as-root.err"; }

stage_tools() {
    as_root "mkdir -m 755 -p $TOOLS $SEV"
    local f
    for f in d56-press.py d56-atspi.py d36-as-olpc.sh session_env.py; do
        [ -f "$D56/$f" ] || { log "FAIL: missing $D56/$f"; return 1; }
        cat "$D56/$f" | as_root "cat > $TOOLS/$f" || { log "FAIL: stage $f"; return 1; }
    done
    as_root "chmod 644 $TOOLS/* 2>/dev/null; chmod 755 $TOOLS $SEV 2>/dev/null; true"
    as_root "wc -c $TOOLS/*" > "$EV/staged-sizes.txt" 2>&1
    local bad
    bad=$(awk '$1 == 0 {print $2}' "$EV/staged-sizes.txt")
    [ -z "$bad" ] || { log "FAIL: zero-byte staged files: $bad"; return 1; }
    log "staged ok: $(wc -l < "$EV/staged-sizes.txt") files"
}

capture_session_env() {
    as_root "python3 $TOOLS/session_env.py $SEV/session.env > $TOOLS/session-capture.txt 2>&1
chmod 644 $SEV/session.env 2>/dev/null
chmod 755 $SEV $TOOLS 2>/dev/null
echo DISPLAY-lines: \$(grep -c DISPLAY $SEV/session.env 2>/dev/null)" > "$EV/session-env.txt" 2>&1
    grep -q "DISPLAY-lines: [1-9]" "$EV/session-env.txt" \
        || { log "FAIL: session.env has no DISPLAY"; return 1; }
    log "session.env captured with DISPLAY"
}

seed_check() {
    local n
    n=$(as_root "grep -c \"nick='Hermes'\" /home/olpc/.config/glib-2.0/settings/keyfile 2>/dev/null")
    log "seed check: keyfile nick='Hermes' lines=${n:-0} (expect >=1)"
    [ "${n:-0}" -ge 1 ] || { log "FAIL: D40 seed not visible in the copy"; return 1; }
}

guards() {
    [ -f "$VXO" ] || { log "FAIL: no $VXO"; exit 1; }
    [ -f "$VXO_SRC" ] || { log "FAIL: no VXO_SRC $VXO_SRC"; exit 1; }
    [ -f "$VXO_KERNEL" ] || { log "FAIL: no VXO_KERNEL"; exit 1; }
    pgrep -f "qemu-system-i38[6].*vxo-d5" >/dev/null && { log "FAIL: a vxo-d56 qemu already running"; exit 1; }
    [ -S /tmp/.X11-unix/X17 ] && { log "FAIL: display :17 busy"; exit 1; }
    local dfree
    dfree=$(df -BG --output=avail /home | tail -1 | tr -dc '0-9')
    [ "${dfree:-0}" -ge 4 ] || { log "FAIL: /home free ${dfree}G < 4G"; exit 1; }
}

wait_ssh() {
    local i=0
    while [ $i -lt $SSH_WAIT ]; do
        as_root 'true' && { log "guest ssh up after ${i}s"; return 0; }
        sleep 1; i=$((i + 1))
    done
    log "FAIL: guest ssh never came up"; return 1
}

wait_jarabe() {
    local i=0
    while [ $i -lt $JARABE_WAIT ]; do
        as_root 'ps w' | grep -q 'jarabe.main' && { log "jarabe.main present (waited ${i}s)"; return 0; }
        i=$((i + 1)); sleep 1
    done
    log "FAIL: jarabe.main never appeared"; return 1
}

home_gate() { # wait until the session UI is registered in AT-SPI, then settle
    # (the Home ring tiles are NOT exposed by name — explore boot proved it —
    #  so the gate waits for the registered UI itself, not for icon names)
    local i=0 n=0
    while [ $i -lt $((HOME_GATE / 5)) ]; do
        n=$(run_as "python3 $TOOLS/d56-atspi.py tree --budget 400" | grep -c '^NODE')
        [ "${n:-0}" -ge 25 ] && { log "session UI in AT-SPI (${n} nodes) after ~$((i * 5))s"; return 0; }
        sleep 5; i=$((i + 1))
    done
    log "WARN: home gate timed out (last node count ${n:-0}) — proceeding anyway"
    return 0
}

ring_gate() { # wait until the Home ring is actually RENDERED in extents
    # home_gate's 25-node threshold passes on the bare toolkit (~30 nodes)
    # while jarabe is still importing — measure r1 (2026-12-19T080505Z) proved
    # it: empty frames-base, every table row drifted, 9x FAIL-NOICON. The ring
    # tiles are the only icon-sized (50-120 px) nodes on a rendered home view
    # (owner mark 108x108 included), so "any such node below the toolbar" is
    # a direct readiness signal for what do_cycle is about to click.
    local i=0 hit="" RG=${RING_GATE:-240}
    while [ $i -lt $((RG / 10)) ]; do
        hit=$(run_as "python3 $TOOLS/d56-atspi.py extents --budget 2000 --showing" 2>/dev/null | awk '
            /^EXT / {
                split($4, c, ",");
                if (c[3] >= 50 && c[3] <= 120 && c[4] >= 50 && c[4] <= 120 && c[2] > 100) { print "hit"; exit }
            }')
        [ -n "$hit" ] && { log "ring rendered in extents after ~$((i * 10))s"; return 0; }
        sleep 10; i=$((i + 1))
    done
    log "WARN: ring gate timed out (${RG}s) — proceeding anyway (cycles will validate/FAIL-NOICON)"
    return 0
}

validate_table() { # validate_table R — extents sanity check of calibrated coords
    local R=$1 act cx cy hit miss=0
    [ -f "$D56/d56-icon-table.tsv" ] || { log "no icon table yet — cycles will use pick_icon"; return 0; }
    run_as "python3 $TOOLS/d56-atspi.py extents --budget 2000 --showing" > "$EV/extents-r$R.txt" 2>&1
    while IFS=$'\t' read -r act cx cy _frame; do
        [ "$act" = "act" ] && continue   # header row
        hit=$(awk -v cx="$cx" -v cy="$cy" '
            /^EXT / {
                split($4, c, ",");
                mx = c[1] + c[3] / 2; my = c[2] + c[4] / 2;
                if (((mx - cx) ^ 2 + (my - cy) ^ 2) <= 900) { print; exit }
            }' "$EV/extents-r$R.txt")
        if [ -z "$hit" ]; then
            miss=$((miss + 1))
            log "WARN table drift: no AT-SPI node within 30px of $act ($cx,$cy)"
        fi
    done < "$D56/d56-icon-table.tsv"
    if [ $miss -eq 0 ]; then
        log "table validation: every row has a node within 30px"
    else
        log "table validation: $miss row(s) drifted — cycles will still try the coords"
    fi
    return 0
}

icon_table() { # icon_table TAG — find all nine; write $EV/icons-TAG.txt
    local tag=$1 act out
    : > "$EV/icons-$tag.txt"
    for act in $ACT_ORDER; do
        out=$(run_as "python3 $TOOLS/d56-atspi.py find $act")
        { echo "=== $act"; echo "$out" | grep -E '^(FIND|FIND-DONE)'; } >> "$EV/icons-$tag.txt"
    done
    log "icon table written: $EV/icons-$tag.txt"
}

pick_icon() { # pick_icon ACT -> "cx cy" centre of the best icon-sized match, or ""
    local act=$1
    run_as "python3 $TOOLS/d56-atspi.py find $act" | grep "^FIND $act " | awk -F'|' -v act="$act" '
        {
            name=$3; ext=$5;
            gsub(/^ +| +$/, "", name); gsub(/^ +| +$/, "", ext);
            split(ext, c, ",");
            if (c[3]+0 < 20 || c[3]+0 > 400 || c[4]+0 < 20 || c[4]+0 > 400) next;
            cx = int(c[1] + c[3] / 2); cy = int(c[2] + c[4] / 2);
            if (name == act) { print cx, cy; exit }
            if (first == "") { first = cx " " cy }
        }
        END { if (first != "") print first }'
}

park_pointer() {
    guest_press move $PARK_X $PARK_Y >> "$EV/driver.log" 2>&1
}

palette_count() {
    run_as "python3 $TOOLS/d56-atspi.py tree --budget 1500 --maxd 10" | grep -ci palette
}

watcher_running() {
    as_root 'ps w' | grep -q '[d]35-watch'
}

watcher_offset() {
    as_root "wc -l < $WINLOG 2>/dev/null" | tr -dc '0-9'
}

wait_wnew() { # wait_wnew BID WOFF TMO_SECONDS -> the WNEW line, or ""
    # locals SPLIT: bash expands every RHS of a combined `local a=$1 b=$((...))`
    # BEFORE binding any of them — tmo expanded as 0, t_end==SECONDS, the wait
    # loop ran ZERO times (measure r1 2026-12-19T081054Z: "no window within
    # 240s" logged 2s after the press while the window opened 9.3s later;
    # every cycle LAUNCH-FAILed on this one line). Reproduced on smarty's
    # bash 5.3.15: combined form -> t_end=0; split form -> t_end=240.
    local bid="$1" woff="$2" tmo="$3"
    local t_end=$((SECONDS + tmo))
    local line
    while [ $SECONDS -lt $t_end ]; do
        line=$(as_root "tail -n +$((woff + 1)) $WINLOG 2>/dev/null" | grep -m1 -E "WNEW.*bundle=$bid( w|$)")
        [ -n "$line" ] && { echo "$line"; return 0; }
        sleep 1
    done
    return 1
}

frame_n() { # frame_n NAME -> count of frames with that name
    run_as "python3 $TOOLS/d56-atspi.py hasframe $1" | awk '/^HASFRAME /{print $2; exit}'
}

frame_epoch() { # frame_epoch NAME -> epoch of the hasframe check
    run_as "python3 $TOOLS/d56-atspi.py hasframe $1" | awk '/^HASFRAME /{print $3; exit}'
}

delta() { # delta A B -> B-A with 2 decimals (awk float math)
    awk -v a="$1" -v b="$2" 'BEGIN{ if (a == "" || b == "") print "n/a"; else printf "%.2f", b - a }'
}

wnew_name() { # wnew_name LINE -> the window's name= field, unquoted (best effort)
    echo "$1" | sed -n "s/.*name=\(.*\) aid=.*/\1/p" | tr -d "'" | sed 's/ *$//'
}

# close_activity NAME FRAME_NAME WID — stop-button close with dialog fallback.
# Sets CLOSE_E / DIALOG in the caller's scope via globals (bash 3.2 dynamic
# scope: called from do_cycle). Returns 0 when the frame is gone.
close_activity() {
    local name=$1 fr=$2 wid=$3 woff=$4
    CLOSE_E=""; DIALOG=0
    # the stop button was clicked by the caller already; wait for the frame
    local i=0 seen=0
    while [ $i -lt $CLOSE1 ]; do
        if [ -n "$wid" ]; then
            local wu
            wu=$(as_root "tail -n +$((woff + 1)) $WINLOG 2>/dev/null" | grep -m1 "WUNMAP.*wid=$wid")
            if [ -n "$wu" ]; then CLOSE_E=$(echo "$wu" | awk '{print $3}'); seen=1; break; fi
        fi
        if [ "$(frame_n "$fr")" = "0" ]; then CLOSE_E=$(frame_epoch "$fr"); seen=1; break; fi
        sleep 2; i=$((i + 1))
    done
    if [ $seen -eq 0 ]; then
        # maybe the stop dialog ("Stop: name your journal entry") is up
        local tree
        tree=$(run_as "python3 $TOOLS/d56-atspi.py tree --budget 3000")
        echo "$tree" > "$EV/tree-close-$(echo "$name" | tr -c 'a-zA-Z0-9' '-' | cut -c1-30).txt"
        if echo "$tree" | grep -qiE "journal entry|name your"; then
            DIALOG=1
            log "stop dialog detected for $name — pressing Return (accept the pre-filled title)"
            echo "$tree" | grep -iE "journal entry|name your" >> "$EV/dialog-$name.txt"
            guest_press key Return >> "$EV/driver.log" 2>&1
            i=0
            while [ $i -lt $CLOSE2 ]; do
                if [ -n "$wid" ]; then
                    local wu2
                    wu2=$(as_root "tail -n +$((woff + 1)) $WINLOG 2>/dev/null" | grep -m1 "WUNMAP.*wid=$wid")
                    [ -n "$wu2" ] && { CLOSE_E=$(echo "$wu2" | awk '{print $3}'); seen=1; break; }
                fi
                if [ "$(frame_n "$fr")" = "0" ]; then CLOSE_E=$(frame_epoch "$fr"); seen=1; break; fi
                sleep 2; i=$((i + 1))
            done
        fi
    fi
    [ $seen -eq 1 ]
}

# do_cycle ROUND ACT [VERBOSE] — one launch→toolbar→stop cycle. Appends a
# summary row; returns non-zero when the cycle failed outright.
do_cycle() {
    local R=$1 ACT=$2 VERBOSE=${3:-0}
    local BID FRNAME NOTES="" SECOND=0 PRE_E="" WNEW_E="" WNEW_WID="" D1="" TB_E="" D2=""
    local DIALOG=0 CLOSE_E="" ix="" iy=""
    BID=$(bundle_of "$ACT")
    [ -n "$BID" ] || { log "FAIL: no bundle for $ACT"; return 1; }
    FRNAME=$ACT
    log "--- cycle r$R $ACT ($BID) verbose=$VERBOSE"

    # 0. it must not already be open
    local hf
    hf=$(frame_n "$ACT")
    if [ "${hf:-0}" != "0" ]; then
        log "ANOMALY $ACT already open at cycle start (hasframe=$hf)"
        NOTES="$NOTES preopen;"
    fi

    # 1. park + palette check (A-116 ③)
    park_pointer
    local pal ptry=0
    pal=$(palette_count)
    while [ "${pal:-0}" != "0" ] && [ $ptry -lt 3 ]; do
        park_pointer; sleep 2; pal=$(palette_count); ptry=$((ptry + 1))
    done
    log "palette check ($ACT): count=${pal:-?} after $ptry re-park(s)"
    [ "${pal:-0}" != "0" ] && { log "WARN palette still present after $ptry re-parks ($ACT)"; NOTES="$NOTES palette;"; }
    shot "pre-$ACT"

    # 2. icon coordinates: calibrated table first (the ring tiles are NOT
    #    exposed to AT-SPI by name — explore boot evidence), pick_icon fallback
    local ico=""
    if [ -f "$D56/d56-icon-table.tsv" ]; then
        local row
        row=$(awk -F'\t' -v a="$ACT" '$1 == a {print $2 " " $3; exit}' "$D56/d56-icon-table.tsv")
        [ -n "$row" ] && { ico=$row; log "calibrated coords for $ACT: $row"; }
    fi
    [ -z "$ico" ] && ico=$(pick_icon "$ACT")
    if [ -z "$ico" ]; then
        log "FAIL-NOICON $ACT: no icon-sized match in the AT-SPI tree"
        shot "noicon-$ACT"
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
            "$R" "$ACT" "$BID" "" "" "" "" "n/a" "n/a" "$SECOND" "$DIALOG" "" "noicon" >> "$SUMMARY"
        return 1
    fi
    ix=${ico%% *}; iy=${ico##* }
    log "icon for $ACT at centre ($ix,$iy)"

    # 3. arm the watcher offset, click, time
    local woff=0 use_watch=1
    if watcher_running; then woff=$(watcher_offset); else use_watch=0; log "WARN watcher not running — frame-poll timing only"; fi
    local pout
    pout=$(guest_press click "$ix" "$iy")
    PRE_E=$(echo "$pout" | awk '/^PRESS/{print $2; exit}')
    log "press epoch $PRE_E (uptime $(echo "$pout" | awk '/^PRESS/{print $3; exit}'))"

    # 4. window appearance: WNEW (watcher) or frame-poll fallback
    local line="" wmiss=0
    if [ $use_watch -eq 1 ]; then
        line=$(wait_wnew "$BID" "$woff" "$WNEW1")
        if [ -z "$line" ]; then
            if [ "$(frame_n "$ACT")" != "0" ]; then
                wmiss=1
                WNEW_E=$(frame_epoch "$ACT")
                NOTES="$NOTES watcher-miss;"
                log "WATCHER-MISS $ACT: frame present but no WNEW within ${WNEW1}s — Δ1 from hasframe (coarse)"
            else
                SECOND=1
                log "SECOND CLICK for $ACT: no window within ${WNEW1}s — clicking again"
                pout=$(guest_press click "$ix" "$iy")
                log "second press epoch $(echo "$pout" | awk '/^PRESS/{print $2; exit}')"
                line=$(wait_wnew "$BID" "$woff" "$WNEW2")
                if [ -z "$line" ]; then
                    if [ "$(frame_n "$ACT")" != "0" ]; then
                        wmiss=1; WNEW_E=$(frame_epoch "$ACT"); NOTES="$NOTES watcher-miss2;"
                    else
                        log "LAUNCH-FAIL $ACT: no window after two clicks and full waits"
                        shot "fail-$ACT"
                        run_as "python3 $TOOLS/d56-atspi.py tree --budget 2500" > "$EV/failtree-$ACT.txt" 2>&1
                        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
                            "$R" "$ACT" "$BID" "$ix,$iy" "${PRE_E:-}" "" "" "n/a" "n/a" "$SECOND" "$DIALOG" "" "launch-fail" >> "$SUMMARY"
                        return 1
                    fi
                fi
            fi
        fi
    else
        # explore mode (no watcher): poll the frame, time-bounded
        local t_end2=$((SECONDS + WNEW1))
        while [ $SECONDS -lt $t_end2 ]; do
            if [ "$(frame_n "$ACT")" != "0" ]; then WNEW_E=$(frame_epoch "$ACT"); break; fi
            sleep 3
        done
        [ -n "$WNEW_E" ] || { log "LAUNCH-FAIL $ACT (explore): no frame within ${WNEW1}s"; shot "fail-$ACT"; return 1; }
    fi
    if [ $wmiss -eq 0 ] && [ -n "$line" ]; then
        WNEW_E=$(echo "$line" | awk '{print $3}')
        WNEW_WID=$(echo "$line" | grep -oE 'wid=[0-9a-f]+' | head -1 | cut -d= -f2)
        local nm
        nm=$(wnew_name "$line")
        [ -n "$nm" ] && FRNAME=$nm
    fi
    D1=$(delta "$PRE_E" "$WNEW_E")
    log "window: epoch $WNEW_E wid=${WNEW_WID:-?} frame='$FRNAME' Δ1=${D1}s second=$SECOND"

    # 5. toolbar reachable in AT-SPI (probe loop; encounter epoch)
    local pout2="" tbline="" sbline="" probe_titles="$FRNAME $ACT" t_end=$((SECONDS + PROBE_MAX))
    while [ $SECONDS -lt $t_end ]; do
        pout2=$(run_as "python3 $TOOLS/d56-atspi.py probe $probe_titles")
        tbline=$(echo "$pout2" | grep '^TOOLBAR' | head -1)
        sbline=$(echo "$pout2" | grep '^STOPBTN' | head -1)
        [ -n "$tbline" ] && break
        sleep 5
    done
    if [ -n "$tbline" ]; then
        TB_E=$(echo "$tbline" | awk '{print $2}')
        D2=$(delta "$PRE_E" "$TB_E")
        log "toolbar: $tbline Δ2=${D2}s (poll granularity ~5 s + walk time — upper bound)"
    else
        D2="n/a"
        log "NO-TOOLBAR $ACT: no tool bar node in the frame subtree within ${PROBE_MAX}s"
        NOTES="$NOTES no-toolbar;"
    fi
    [ $VERBOSE -eq 1 ] && { echo "$pout2" > "$EV/probe-$ACT.txt"; log "verbose probe dump: $EV/probe-$ACT.txt"; }
    shot "launched-$ACT"

    # 6. close with the Stop button: name match, else rightmost-toolbar-button
    #    position fallback (toolkit inserts Stop at -1); last resorts alt-F4
    #    then process kill — every path logged, method noted in the summary
    if attempt_stop_close "$R-$ACT" "$FRNAME" "$WNEW_WID" "$woff"; then
        log "closed: method=$STOPMETHOD epoch ${CLOSE_E:-?} dialog=$DIALOG"
        NOTES="$NOTES stop=$STOPMETHOD;"
    else
        log "ANOMALY close-fail $ACT after name+position stops — alt-F4 then kill"
        NOTES="$NOTES close-fail;"
        guest_press key alt+F4 >> "$EV/driver.log" 2>&1
        sleep 3
        if [ "$(frame_n "$FRNAME")" != "0" ]; then
            as_root "pkill -f sugar-activity3" >> "$EV/driver.log" 2>&1 || true
            sleep 3
            NOTES="$NOTES killed;"
        fi
        if [ "$(frame_n "$FRNAME")" = "0" ]; then
            CLOSE_E=$(frame_epoch "$FRNAME")
            NOTES="$NOTES stop=lastresort;"
            log "closed via last resort (epoch ${CLOSE_E:-?})"
        else
            log "ROUND-RISK: $ACT will not close — continuing (next cycles log preopen)"
            NOTES="$NOTES unclosed;"
        fi
    fi

    # 7. settle, back Home, park
    sleep 5
    guest_press key F3 >> "$EV/driver.log" 2>&1
    sleep 3
    park_pointer
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$R" "$ACT" "$BID" "$ix,$iy" "${PRE_E:-}" "${WNEW_E:-}" "${D1:-}" \
        "${TB_E:-}" "${D2:-}" "$SECOND" "$DIALOG" "${CLOSE_E:-}" "$NOTES" >> "$SUMMARY"
    log "CYCLE-DONE r$R $ACT Δ1=${D1}s Δ2=${D2}s second=$SECOND dialog=$DIALOG $NOTES"
    return 0
}

# setup_boot TAG — guards, vxo start, ssh/jarabe, stage, env, seed, home -----
setup_boot() {
    local tag=$1
    guards
    log "=== boot ($tag) — vxo.sh start (display :17, seeded copy)"
    "$VXO" start >> "$EV/driver.log" 2>&1 || { log "FAIL: vxo start"; return 1; }
    wait_ssh || return 1
    wait_jarabe || return 1
    sleep 5
    stage_tools || return 1
    capture_session_env || return 1
    seed_check || return 1
    home_gate
    ring_gate
    sleep $HOME_SETTLE
    shot "home-$tag"
    return 0
}

# calibration helpers ---------------------------------------------------------
match_act() { # window/frame title -> activity key ("" when unmapped)
    # SUBSTRING globs on purpose: the real frame names are like
    # 'Calculate Activity' / 'Turtle Blocks Activity' (first calibrate run:
    # exact-key matching mapped nothing). Normalised: lower, no space/-/_ .
    local n
    n=$(echo "$1" | tr '[:upper:]' '[:lower:]' | tr -d ' -_')
    case "$n" in
        *calculate*)             echo Calculate ;;
        *chat*)                  echo Chat ;;
        *maze*)                  echo Maze ;;
        *memorize*)              echo Memorize ;;
        *paint*|*oficina*)       echo Paint ;;
        *read*)                  echo Read ;;
        *terminal*)              echo Terminal ;;
        *turtle*)                echo TurtleBlocks ;;
        *write*|*abiword*)       echo Write ;;
        *)                       echo "" ;;
    esac
}

stop_candidates() { # stop_candidates PROBE_FILE -> up to 3 "cx cy", rightmost first
    # TB-BTN <epoch> <role> <name> <desc> | x,y,w,h  — the toolkit inserts
    # StopButton at -1 (rightmost), so rightmost-first is the stop order.
    awk '/^TB-BTN/ {
            idx = index($0, "|");
            if (idx == 0) next;
            ext = substr($0, idx + 1); gsub(/ /, "", ext);
            n = split(ext, c, ",");
            if (n < 4) next;
            ok = 1;
            for (i = 1; i <= 4; i++) if (c[i] !~ /^-?[0-9]+$/) ok = 0;
            if (!ok) next;
            printf "%d %d\n", int(c[1] + c[3] / 2), int(c[2] + c[4] / 2)
         }' "$1" | awk '!seen[$0]++' | sort -k1,1nr | head -3
}

attempt_stop_close() { # attempt_stop_close TAG FR WID WOFF -> sets CLOSE_E DIALOG STOPMETHOD
    # Close an activity the product way: the Stop button. Name match first
    # (GTK tooltips often never reach ATK, so this may miss), then the
    # rightmost-toolbar-button position fallback, each click verified by the
    # frame going away. close_activity handles the save dialog (Return).
    # NB: two separate `local` statements — bash expands ALL words of one
    # local command before assigning any of them, so pf="$tag" on the same
    # line dies under set -u ("tag: unbound variable", calibrate-run lesson).
    local tag=$1 fr=$2 wid=$3 woff=$4
    local pf="$EV/probe-$tag.txt"
    local pout="" sbline ext okext sx sy sw sh scx scy i cand
    STOPMETHOD=""
    for i in 1 2 3; do
        pout=$(run_as "python3 $TOOLS/d56-atspi.py probe $fr")
        echo "$pout" >> "$pf"
        echo "$pout" | grep -q '^FRAME-NOMATCH' || break
        sleep 5
    done
    sbline=$(echo "$pout" | grep '^STOPBTN' | head -1)
    if [ -n "$sbline" ]; then
        ext=$(echo "$sbline" | awk -F'|' '{print $2}' | tr -d ' ')
        okext=$(echo "$ext" | awk -F, 'NF == 4 && $1 ~ /^-?[0-9]+$/ && $2 ~ /^-?[0-9]+$/ && $3 ~ /^[0-9]+$/ && $4 ~ /^[0-9]+$/ {print "yes"}')
        if [ -n "$okext" ]; then
            sx=$(echo "$ext" | cut -d, -f1); sy=$(echo "$ext" | cut -d, -f2)
            sw=$(echo "$ext" | cut -d, -f3); sh=$(echo "$ext" | cut -d, -f4)
            scx=$((sx + sw / 2)); scy=$((sy + sh / 2))
            log "stop: name-matched button at ($scx,$scy)"
            guest_press click "$scx" "$scy" >> "$EV/driver.log" 2>&1
            STOPMETHOD=stopbtn-name
            if close_activity "$fr" "$fr" "$wid" "$woff"; then return 0; fi
        else
            log "stop: name-matched button has bad extents ($ext) — position fallback"
        fi
    fi
    # candidates into an ARRAY first: a `while read ... done < <(...)` loop
    # feeds the pipe to every ssh inside close_activity, which EATS the
    # remaining lines (calibrate-run lesson: only fallback #1 ever ran).
    # Here-strings below give `read` its own stdin, immune to ssh.
    local -a cands=()
    while read -r scx scy; do cands+=("$scx $scy"); done < <(stop_candidates "$pf")
    i=0
    while [ $i -lt ${#cands[@]} ] && [ $i -lt 3 ]; do
        i=$((i + 1))
        read -r scx scy <<< "${cands[$((i - 1))]}"
        log "stop: position fallback #$i at ($scx,$scy)"
        guest_press click "$scx" "$scy" >> "$EV/driver.log" 2>&1
        STOPMETHOD="posbtn$i"
        if close_activity "$fr" "$fr" "$wid" "$woff"; then return 0; fi
        [ "$(frame_n "$fr")" = "0" ] && { CLOSE_E=$(frame_epoch "$fr"); return 0; }
    done
    return 1
}

close_via_stop() { # close_via_stop FRAME_NAME — calibrate-side wrapper
    local fr=$1 safe_tag
    safe_tag=$(echo "$fr" | tr -c 'a-zA-Z0-9' '-' | cut -c1-30)
    if attempt_stop_close "cal-$safe_tag" "$fr" "" 0; then
        log "closed '$fr' (method=$STOPMETHOD epoch ${CLOSE_E:-?} dialog=$DIALOG)"
        return 0
    fi
    log "close_via_stop: '$fr' survived stop attempts — alt-F4"
    shot "closefail-$(echo "$fr" | tr -c 'a-zA-Z0-9' '-' | cut -c1-24)"
    guest_press key alt+F4 >> "$EV/driver.log" 2>&1
    sleep 3
    [ "$(frame_n "$fr")" = "0" ] && return 0
    return 1
}

cmd_calibrate() {
    log "=== D56 calibrate boot (map ring tiles: click candidate -> frame diff)"
    setup_boot cal || { log "CALIBRATE aborted at setup"; "$VXO" stop >> "$EV/driver.log" 2>&1; return 1; }
    run_as "python3 $TOOLS/d56-atspi.py frames" > "$EV/frames-base.txt" 2>&1
    run_as "python3 $TOOLS/d56-atspi.py extents --budget 2000 --showing" > "$EV/extents-base.txt" 2>&1
    shot ring-base
    log "baseline frames: $(grep -c '^FRAME ' "$EV/frames-base.txt") ($(grep '^FRAME ' "$EV/frames-base.txt" | tr '\n' ' '))"
    # candidates: icon-sized panels/fillers below the toolbar band
    awk '/^EXT / && ($3 == "panel" || $3 == "filler") {
            split($4, c, ",");
            w = c[3]; h = c[4];
            if (w >= 30 && w <= 260 && h >= 30 && h <= 260 && c[2] > 100)
                print int(c[1] + w / 2) "," int(c[2] + h / 2) "," w "x" h
         }' "$EV/extents-base.txt" > "$EV/candidates.txt"
    log "candidates: $(wc -l < "$EV/candidates.txt") tile-sized panels/fillers below y=100"
    : > "$EV/calib-map.tsv"
    local cand cx cy rest frbase cur extra name act t_end new named
    for cand in $(cat "$EV/candidates.txt"); do
        cx=${cand%%,*}; rest=${cand#*,}; cy=${rest%%,*}
        # sort -u BOTH sides of every frames diff: closing an activity leaves
        # a persistent zombie second '<unnamed>' main.pyc frame behind (diag-
        # phantom.sh 2026-12-19: never resolves; jarabe view-stack pop artifact).
        # Identical lines collapse under -u, so the phantom stops contaminating
        # the diff while genuinely new NAMED activity frames still show up.
        frbase=$(grep '^FRAME ' "$EV/frames-base.txt" | sort -u)
        # insurance: nothing may be left open from a previous candidate
        # (sort -u here too: the zombie '<unnamed>' frame must collapse into
        # the baseline's identical line, else every candidate after the first
        # launch is SKIPped — calibrate run 2026-12-19T074853Z proved it)
        cur=$(run_as "python3 $TOOLS/d56-atspi.py frames" | grep '^FRAME ' | sort -u)
        extra=$(comm -13 <(echo "$frbase") <(echo "$cur") | head -1)
        if [ -n "$extra" ]; then
            log "pre-candidate: extra frame present — closing first: $extra"
            if ! close_via_stop "$(echo "$extra" | sed 's/^FRAME //;s/ |.*//')"; then
                log "SKIP candidate ($cx,$cy): extra frame '$extra' would not close — diff would be contaminated"
                printf '%s\t%s\tSKIP\textra-frame-open\n' "$cx" "$cy" >> "$EV/calib-map.tsv"
                continue
            fi
        fi
        guest_press key F3 >> "$EV/driver.log" 2>&1   # always start from Home
        sleep 2
        park_pointer
        guest_press click "$cx" "$cy"
        new=""; t_end=$((SECONDS + 75))
        while [ $SECONDS -lt $t_end ]; do
            cur=$(run_as "python3 $TOOLS/d56-atspi.py frames" | grep '^FRAME ' | sort -u)
            new=$(comm -13 <(echo "$frbase") <(echo "$cur"))
            [ -n "$new" ] && break
            sleep 3
        done
        if [ -z "$new" ]; then
            log "candidate ($cx,$cy): no new frame in 75s — not a launch tile; moving on"
            shot "cand-none-$cx-$cy"
            printf '%s\t%s\tNONE\t\n' "$cx" "$cy" >> "$EV/calib-map.tsv"
            continue
        fi
        # the ATK name lands AFTER the map (first calibrate run saw
        # '<unnamed>' at first poll, 'Calculate Activity' moments later) —
        # wait for a NAMED new frame before matching
        named=""; t_end=$((SECONDS + 45))
        while [ $SECONDS -lt $t_end ]; do
            named=$(echo "$new" | grep -v '<unnamed>' | head -1)
            [ -n "$named" ] && break
            sleep 3
            cur=$(run_as "python3 $TOOLS/d56-atspi.py frames" | grep '^FRAME ' | sort -u)
            new=$(comm -13 <(echo "$frbase") <(echo "$cur"))
            [ -z "$new" ] && break
        done
        if [ -z "$new" ]; then
            log "candidate ($cx,$cy): frame vanished while waiting for its name — treating as NONE"
            shot "cand-gone-$cx-$cy"
            printf '%s\t%s\tNONE\t\n' "$cx" "$cy" >> "$EV/calib-map.tsv"
            continue
        fi
        name=$(echo "${named:-$new}" | head -1 | sed 's/^FRAME //;s/ |.*//')
        act=$(match_act "$name")
        log "TILE ($cx,$cy) -> frame '$name' -> act '$act'"
        printf '%s\t%s\t%s\t%s\n' "$cx" "$cy" "$name" "$act" >> "$EV/calib-map.tsv"
        if [ -n "$act" ]; then
            close_via_stop "$name" || log "close failed for '$name' — next candidate retries via pre-check"
        else
            log "UNMAPPED frame '$name' — attempting close anyway"
            close_via_stop "$name" || log "could not close '$name' (logged for review)"
        fi
        sleep 3
    done
    shot ring-final
    run_as "python3 $TOOLS/d56-atspi.py extents --budget 2000 --showing" > "$EV/extents-final.txt" 2>&1
    {
        printf 'act\tcx\tcy\tframe_name\n'
        # calib-map rows are cx/cy/frame_name/act; the table header (and every
        # reader: do_cycle, validate_table, the missing-check below) is
        # act/cx/cy/frame_name — reorder here so they agree (r1's 9x
        # FAIL-NOICON came from readers never matching a single row).
        # extra-frame-open: SKIP rows from failed pre-candidate closes must
        # not leak in as pseudo-activities.
        awk -F'\t' '!seen[$4]++ && $4 != "" && $4 != "NONE" && $4 != "extra-frame-open" {print $4 "\t" $1 "\t" $2 "\t" $3}' "$EV/calib-map.tsv"
    } > "$D56/d56-icon-table.tsv"
    local mapped missing="" a
    mapped=$(tail -n +2 "$D56/d56-icon-table.tsv" | wc -l)
    for a in $ACT_ORDER; do
        awk -F'\t' -v a="$a" '$1 == a {found = 1} END {exit !found}' "$D56/d56-icon-table.tsv" \
            || missing="$missing $a"
    done
    log "icon table: $mapped activity/activities mapped at $D56/d56-icon-table.tsv"
    [ -n "$missing" ] && log "WARN: no tile mapped for:$missing" || log "all nine activities mapped"
    cat "$D56/d56-icon-table.tsv" >> "$EV/driver.log"
    "$VXO" stop >> "$EV/driver.log" 2>&1
    log "calibrate boot stopped"
}

# subcommands ----------------------------------------------------------------
cmd_explore() {
    log "=== D56 explore boot (pre-inject; validates seed, icons, mechanism)"
    setup_boot explore || { log "EXPLORE aborted at setup"; "$VXO" stop >> "$EV/driver.log" 2>&1; return 1; }
    run_as "python3 $TOOLS/d56-atspi.py tree --budget 5000" > "$EV/home-tree.txt" 2>&1
    log "home tree: $(grep -c '^NODE' "$EV/home-tree.txt") nodes"
    icon_table exp
    local nfind
    nfind=$(grep -c '^FIND ' "$EV/icons-exp.txt" 2>/dev/null)
    log "icon FIND lines total: ${nfind:-0} (named icons; ring tiles are unnamed — see extents/calibrate)"
    local act
    for act in Calculate Terminal Maze; do
        do_cycle 0 "$act" 1 || log "explore cycle $act failed (see above)"
    done
    {
        echo "D56 explore findings ($TS)"
        echo "- seed: $(grep 'seed check' "$EV/driver.log" | tail -1)"
        echo "- icon table: $EV/icons-exp.txt (per-activity FIND lines)"
        echo "- home tree: $EV/home-tree.txt"
        echo "- cycles: Calculate / Terminal / Maze (verbose probes in $EV/probe-*.txt)"
        echo "- summary rows:"; cat "$SUMMARY" 2>/dev/null
        echo "- press log: $EV/press.log"
    } > "$EV/findings.txt"
    log "findings: $EV/findings.txt"
    "$VXO" stop >> "$EV/driver.log" 2>&1
    log "explore boot stopped"
}

cmd_inject() {
    log "=== D56 inject: D35-instrument the seeded copy (VM must be stopped)"
    "$VXO" stop >> "$EV/driver.log" 2>&1 || true
    sleep 2
    pgrep -f "qemu-system-i38[6].*vxo-d5" >/dev/null && { log "FAIL: qemu still running"; return 1; }
    D35_IMG=${D35_IMG:-$VXO_DIR/rootfs.img} D35_SRC=${D35_SRC:-$HOME/d35-inject} \
        sh "$HOME/d35-inject/d35-inject.sh" 2>&1 | tee "$EV/inject.log"
    grep -q "D35 INJECT DONE" "$EV/inject.log" || { log "FAIL: inject did not complete"; return 1; }
    local n
    n=$(/sbin/debugfs -R "cat /etc/init.d/rcS" "$HOME/vxo-d56/rootfs.img" 2>/dev/null | grep -c d35-mark)
    log "verify: rcS d35-mark lines=$n (expect >0)"
    [ "${n:-0}" -gt 0 ] || { log "FAIL: rcS instrumentation not visible"; return 1; }
    log "inject OK"
}

cmd_measure() {
    local R=${2:?measure needs a round number}
    log "=== D56 measure round $R (fresh boot)"
    setup_boot "r$R" || { log "MEASURE r$R aborted at setup"; "$VXO" stop >> "$EV/driver.log" 2>&1; return 1; }
    if watcher_running; then
        log "D35 watcher running; WINLOG base offset $(watcher_offset)"
    else
        log "WARN: D35 watcher NOT running on this boot — check the inject"
    fi
    validate_table "$R"
    local act
    for act in $ACT_ORDER; do
        do_cycle "$R" "$act" 0 || log "cycle $act returned non-zero (row in summary)"
    done
    log "round $R summary:"
    cat "$SUMMARY" 2>/dev/null | tee -a "$EV/driver.log"
    # watcher excerpt for the round (WNEW/WUNMAP lines only)
    as_root "grep -E '^(WNEW|WUNMAP|WATCH-BEGIN|CALIB)' $WINLOG 2>/dev/null" > "$EV/watcher-r$R.txt"
    "$VXO" stop >> "$EV/driver.log" 2>&1
    sleep 2
    pgrep -f "qemu-system-i38[6].*vxo-d5" >/dev/null && log "WARN: qemu residue after stop"
    log "round $R complete: $EV"
}

# safety net: a driver that dies mid-run (set -u, ssh glitch) must not leave
# a qemu VM behind — observed twice in calibrate runs before this trap.
cleanup() {
    local rc=$?
    if pgrep -f "qemu-system-i38[6].*vxo-d5" >/dev/null 2>&1; then
        echo "[trap] driver exiting rc=$rc — stopping leftover qemu" >> "${EV:-/tmp}/driver.log" 2>/dev/null
        "$VXO" stop >> "${EV:-/tmp}/driver.log" 2>&1 || true
    fi
    exit $rc
}
trap cleanup EXIT

case "$CMD" in
    explore)   cmd_explore ;;
    calibrate) cmd_calibrate ;;
    inject)    cmd_inject ;;
    measure)   cmd_measure "$@" ;;
    *) echo "usage: d56-run.sh explore|calibrate|inject|measure N" >&2; exit 2 ;;
esac