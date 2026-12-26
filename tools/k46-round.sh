#!/bin/bash
# tools/k46-round.sh — K46 launch-round driver v3 (2026-12-25, CRON-1527).
#
# Drives the four K46 activities on .152 (our v0.1 card, Sugar 0.122) with
# real XTEST pointer clicks while `CAM_FPS=15 tools/cam_film.sh 280` records.
# Nothing is written to the card (tmpfs staging only); normal Sugar journal
# entries from the launches are inherent to the rehearsal (K42/K43 did the same).
#
# WHY LIST VIEW, NOT THE RING (A-278 §2a, measured this run): the Home
# "Favorites" ring is RECENTS-ORDERED and reshuffles after every launch — the
# top ring icon was Journal at CRON-1400 and is Calculate now (same pixel,
# different activity). A fixed ring map is therefore NOT stable. The List view
# is the alphabetical activity list (row 1 = Calculate ... row 9 = Write), its
# rows are stable, and the view persists across activity closes. Film uses List.
#
# VERIFIED CLICK MAP (all single clicks via /tmp/k46-tools/click_xy.py):
#   Home must be in LIST view (radio "List view" at 1119,30; re-clicked at start
#   as a no-op guard). Icon-cell centre = (84, row_y + 27):
#     Write        row 9  y=509 -> click (84,536)  [AbiWord;   launch+Stop VERIFIED]
#     Calculate    row 1  y=61  -> click (84,88)   [            launch VERIFIED 15:2x]
#     Paint        row 5  y=285 -> click (84,312)  [Oficina/"Paint Activity";  launch VERIFIED]
#     TurtleBlocks row 8  y=453 -> click (84,480)  [TurtleArt;  launch+Stop VERIFIED]
#
# CLOSE MECHANISM (A-278 §2b — "Stop click ~ (1119,26), or Ctrl+Q. Not sl_stop.py"):
#   - Write / Calculate / TurtleBlocks: single click on the toolbar Stop,
#     (1119,26)  [VERIFIED CRON-1400]. Window must be DRAWN first — the 20 s hold
#     covers launch+draw (K43 medians 8-14 s); clicking Stop before the toolbar
#     exists misses (measured: Stop at ~10 s on a still-launching Calculate missed).
#   - Paint: its window is 1230x900 — 30 px wider than the 1200 px screen — so its
#     toolbar Stop sits OFF-screen and click-to-close is NOT FOUND (CRON-1400).
#     Closed instead with: focus click inside the window (600,450) THEN Ctrl+Q.
#     Ctrl+Q REQUIRES the activity window to hold focus: a fresh launch does not
#     always have it (measured — Ctrl+Q on a just-launched Calculate missed until
#     a click inside gave it focus; with focus it closed in ~1 s). The focus click
#     drops one paint dot on the canvas — harmless for the rehearsal.
#   - Ctrl+Q is delivered by /tmp/k46-tools/ctrlq.py (XTEST: hold Control_L, tap q).
#   - do NOT use sl_stop.py — it SIGTERMs the whole session (jarabe.main).
#
# Cadence follows cam_launches.py's own instructions: "start at Home and touch
# nothing for 2 s; click an activity; when it is drawn, touch nothing for 5 s;
# close it; wait 3 s at Home; next one." The 20 s hold covers launch+draw plus
# >=5 s untouched; after the close is confirmed gone we wait 3 s at Home.
#
# Usage: start the film first (`CAM_FPS=15 tools/cam_film.sh 280 <out>` &),
#        wait ~2 s, then run this script. It logs every step with UTC times and
#        the launched bundle id (from `ps ... -b`) so the film can be cross-checked.
set -u
SSH="ssh -o ConnectTimeout=8 -o BatchMode=yes root@192.168.3.152"
SENV=/tmp/.k46-session.env
TOOLS=/tmp/k46-tools
as_user() { $SSH "su -s /bin/sh olpc -c 'set -a; . $SENV; set +a; python3 $TOOLS/$1'"; }
running() { $SSH "ps w | grep -c '[s]ugar-activity3'" 2>/dev/null | tr -dc '0-9'; }
bundle()  { $SSH "ps w | grep '[s]ugar-activity3' | grep -o -- '-b [^ ]*' | head -1" 2>/dev/null; }
log() { echo "[$(date -u +%H:%M:%S)] $*"; }

poll_gone() {  # poll_gone NAME MAXS — wait until no activity process; log when gone
  local name=$1 max=$2 i n
  for i in $(seq 1 "$max"); do
    sleep 1; n=$(running)
    [ "${n:-1}" -lt 1 ] && { log "$name: gone after ~${i}s"; return 0; }
  done
  return 1
}

close_stop() {  # toolbar Stop, then focus+Ctrl+Q fallback
  local name=$1
  log "$name: toolbar Stop (1119,26)"
  as_user "click_xy.py 1119 26 1 150" >/dev/null 2>&1
  if poll_gone "$name" 15; then log "$name: closed via toolbar Stop"; return 0; fi
  log "$name: Stop missed -> focus(600,450)+Ctrl+Q fallback"
  as_user "click_xy.py 600 450 1 80" >/dev/null 2>&1; sleep 1
  as_user "ctrlq.py" >/dev/null 2>&1
  poll_gone "$name" 12 || log "$name: WARNING still running after Stop+Ctrl+Q"
}

close_ctrlq() {  # Paint: focus click + Ctrl+Q (its Stop is off-screen at 1230 px)
  local name=$1
  log "$name: focus click (600,450) + Ctrl+Q  [Stop off-screen — 1230px window]"
  as_user "click_xy.py 600 450 1 80" >/dev/null 2>&1; sleep 1
  as_user "ctrlq.py" >/dev/null 2>&1
  poll_gone "$name" 15 || log "$name: WARNING still running after Ctrl+Q"
}

round() {  # round NAME X Y closefn — launch, log bundle, hold to 30 s, close, settle
  local name=$1 x=$2 y=$3 closefn=$4 b t0 elapsed remain i
  log "$name: click icon cell ($x,$y)"
  as_user "click_xy.py $x $y 1 120" >/dev/null 2>&1
  t0=$(date +%s); b=""
  for i in $(seq 1 10); do sleep 1; b=$(bundle); [ -n "$b" ] && break; done
  if [ -n "$b" ]; then log "$name: launched ${b} (~$(( $(date +%s) - t0 ))s after click)"
  else log "$name: WARNING no bundle seen in 10s (launch may have failed)"; fi
  elapsed=$(( $(date +%s) - t0 )); remain=$(( 30 - elapsed ))
  [ "$remain" -gt 0 ] && { log "$name: holding ${remain}s more (drawn + >=5s untouched)"; sleep "$remain"; }
  "$closefn" "$name"
  sleep 3  # settle at Home (>=3 s before the next launch)
}

log "K46 round v3 start (order per K46: Write, Calculate, Paint, TurtleBlocks)"
# Guard: ensure LIST view (radio at 1119,30; no-op if already there).
as_user "click_xy.py 1119 30 1 120" >/dev/null 2>&1; sleep 2
# Park the pointer neutral + 2 s untouched (cam_launches: start at Home, touch nothing).
as_user "xo-xtest.py move 600 30" >/dev/null 2>&1; sleep 2

round Write        84 536 close_stop
round Calculate    84 88  close_stop
round Paint        84 312 close_ctrlq
round TurtleBlocks 84 480 close_stop
log "K46 round v3 done"