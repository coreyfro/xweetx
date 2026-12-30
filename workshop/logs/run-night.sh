#!/bin/bash
# Overnight chain for the XO-4 bench, per A-398: K54 (20 restarts) then
# K57 (one activity per minute until 07:00). K57 runs only if K54 finished
# all 20 -- a restart not back within ten minutes ends the night (A-397/398).
# Logs stay on the Pi. homewatch (S05homewatch) is removed after K54 per A-398.
# NOTE: the "home s" column restarts.py prints is BROKEN on this machine --
# /dev/fb0 is the frozen firmware console, not the surface Xorg scans out, so
# it reads ~31 s every boot. The other columns (ping wifi battery inputs sound
# waiting pstore new) are valid. See the status entry for the evidence.
# Started unattended by cron 2026-12-29 ~22:20 PST.
set -o pipefail
cd /home/user/Build/Personal/xweetx || exit 1
mkdir -p workshop/logs/k54
echo "=== K54 (20 restarts) start $(date '+%F %T %Z') ==="
python3 tools/xo4-lab/restarts.py 20 workshop/logs/k54 2>&1 | tee workshop/logs/k54-table.log
rc=${PIPESTATUS[0]}
echo "=== K54 exit $rc $(date '+%F %T %Z') ==="
if [ "$rc" -ne 0 ]; then
  echo "K54 did not complete (rc=$rc); per A-398 the night ends here, K57 skipped."
  exit "$rc"
fi
ssh -o BatchMode=yes -o ConnectTimeout=10 root@192.168.3.53 'rm -f /etc/init.d/S05homewatch' 2>/dev/null \
  && echo "S05homewatch removed from the XO (A-398: delete afterwards)." \
  || echo "note: could not remove S05homewatch (board unreachable); remove it by hand."
echo "=== K57 (activity hammer until 07:00) start $(date '+%F %T %Z') ==="
python3 tools/xo4-lab/night.py 07:00 workshop/logs/k57-night.txt 2>&1 | tee workshop/logs/k57-console.log
echo "=== K57 exit $? $(date '+%F %T %Z') ==="