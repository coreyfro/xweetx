#!/bin/sh
# fbdev_pair.sh -- Instruction 38 lean fbdev pair: Calculate x3 + Paint x3 under the
# fbdev X driver (devmem kernel). Mirrors i38_boot.sh's per-activity sequence exactly
# (pre-clean, waitgone, measure+one retry, toolbar stop-click, waitgone, F3/Escape).
# Lean rules honored: no capture loops, no HTTP server, nothing interactive on the
# serial console during timed steps; one xwd per measured run + one final.
# usage: sh /root/fbdev_pair.sh   (logs to the USB drive; safe to detach)
D=/mnt/xosugar-drive/i38/fbdev-pair
mkdir -p "$D"
LOG="$D/pair.log"
exec >>"$LOG" 2>&1
XT="chroot /mnt/xosugar-modern env DISPLAY=:0 /usr/bin/python3 /root/xo-xtest.py"

echo "== fbdev pair start $(date -u '+%F %T') UTC"
# --- self-document the driver state (post-conf-swap, pre-measurement) ---
XLOG=$(ls /var/log/Xorg.0.*log 2>/dev/null | head -1)
echo "== Xorg log: $XLOG"
grep -iE "fbdev|geode|depth of root|Virtual screen|frame buffer" "$XLOG" 2>/dev/null | head -8
xwd -root -display :0 -silent -out /tmp/fbdev-check.xwd 2>/dev/null && ls -la /tmp/fbdev-check.xwd
rm -f /tmp/fbdev-check.xwd

run_activity() {
  BUNDLE="$1"; IX="$2"; IY="$3"; TAG="$4"; STOPX="$5"
  echo "== $TAG pre-clean $(date -u +%T)"
  $XT key Escape >/dev/null 2>&1; sleep 2
  python /root/i38_waitgone.py "$BUNDLE" 3 >/dev/null 2>&1 || echo "== WARN: $TAG windows present before launch"
  echo "== $TAG launch $(date -u +%T)"
  python /root/i38_measure.py "$BUNDLE" "$IX" "$IY" "$D/$TAG.xwd" 150 1.0 > "$D/$TAG.txt" 2>&1
  RC=$?; cat "$D/$TAG.txt"
  if [ $RC -ne 0 ]; then
    echo "== $TAG failed (rc=$RC): F3 + Escape, one retry"
    $XT key F3 >/dev/null 2>&1; sleep 5; $XT key Escape >/dev/null 2>&1; sleep 2
    python /root/i38_measure.py "$BUNDLE" "$IX" "$IY" "$D/$TAG-retry.xwd" 150 1.0 > "$D/$TAG-retry.txt" 2>&1
    RC=$?; cat "$D/$TAG-retry.txt"
  fi
  echo "== $TAG stop $(date -u +%T)"
  sleep 2; $XT move "$STOPX" 30 >/dev/null 2>&1; sleep 0.5; $XT click 1 >/dev/null 2>&1; sleep 3
  python /root/i38_waitgone.py "$BUNDLE" 15 || echo "== WARN: $TAG window still present after stop click"
  $XT key F3 >/dev/null 2>&1; sleep 5
  $XT key Escape >/dev/null 2>&1; sleep 2
  echo "== $TAG rc=$RC"
  sleep 3
}

# Calculate: icon 605,270; stop button 1120,30
run_activity org.laptop.Calculate 605 270 calc1 1120
run_activity org.laptop.Calculate 605 270 calc2 1120
run_activity org.laptop.Calculate 605 270 calc3 1120
# Paint (Oficina): icon 437,565; stop button 1155,30
run_activity org.laptop.Oficina 437 565 paint1 1155
run_activity org.laptop.Oficina 437 565 paint2 1155
run_activity org.laptop.Oficina 437 565 paint3 1155

xwd -root -display :0 -silent -out "$D/final.xwd" 2>/dev/null
echo "== fbdev pair end $(date -u '+%F %T') UTC"