#!/bin/bash
# refburst.sh — warm-restart reference burst with the LOCKED camera (Instruction 40, item 4).
# Triggers `reboot` on the card, then grabs one still per cam_grab.sh call (~2 s apart;
# measured 2.04 s median on the 2026-12-12 burst) for $1 seconds (default 210; boot-to-wizard
# took ~62 s on that burst — ample margin).
# Frames -> scratch dir (never the repo); timeline.log carries UTC epochs.
# First use: refburst-20261212T040915Z -> 103 grabs, 0 failures; refs filed to
# ~/Build/Apps/artifacts/cam/refs/ (see its README.md for stages + MAD matrix).
set -u
STAMP=$(date -u +%Y%m%dT%H%M%SZ)
SCRATCH="$HOME/.hermes/cache/scratch/refburst-$STAMP"
mkdir -p "$SCRATCH"
LOG="$SCRATCH/timeline.log"
CARD="root@192.168.3.152"
DUR="${1:-210}"

T0=$(date -u +%s.%N)
echo "$T0 REBOOT-TRIGGER" >> "$LOG"
ssh -o ConnectTimeout=8 -o BatchMode=yes "$CARD" 'reboot' >> "$LOG" 2>&1 &
SSHPID=$!

END=$(( $(date +%s) + DUR ))
i=0
while [ "$(date +%s)" -lt "$END" ]; do
  i=$((i+1))
  TS=$(date -u +%s.%N)
  OUT="$SCRATCH/burst-$(printf '%03d' "$i").png"
  if bash "$HOME/Build/Personal/xweetx/tools/cam_grab.sh" "$OUT" >> "$LOG" 2>&1; then
    echo "$TS GRAB $i OK" >> "$LOG"
  else
    echo "$TS GRAB $i FAIL rc=$?" >> "$LOG"
  fi
done
wait "$SSHPID" 2>/dev/null
echo "$T0 BURST-END grabs=$i" >> "$LOG"
echo "BURST-DONE dir=$SCRATCH grabs=$i"