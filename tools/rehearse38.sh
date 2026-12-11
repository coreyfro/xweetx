#!/bin/sh
# rehearse38.sh - step-by-step diagnosis of the Paint launch failure
# (devmem boot 1 attempt 2: Calc measured fine, Paint timed out found=None
# twice; stop coords (1120,30) verified ~correct by shot analysis, so the
# F3/Escape sequence between activities is the prime suspect).
# NOT a measurement run -- diagnostic shots at every step, tree checks via
# i38_waitgone, launches via i38_measure. Runs on the card, ~2-4 min.
set -u
XT="chroot /mnt/xosugar-modern env DISPLAY=:0 /usr/bin/python3 /root/xo-xtest.py"
R=/root/rehearse38
mkdir -p "$R"
shot() {
  xwd -root -display :0 -silent -out "$R/$1.xwd" 2>/dev/null
  echo "$(date -u +%T) shot $1 rc=$?"
}
echo "== S0 pre-state $(date -u +%T)"
shot s0-pre
echo "== launch Calculate (605,270)"
python /root/i38_measure.py org.laptop.Calculate 605 270 "$R/calc-t10.xwd" 90 1.0
echo "calc rc=$?"
shot s1-after-calc
echo "== stop click (1120,30) + waitgone"
$XT move 1120 30 >/dev/null 2>&1; sleep 0.5; $XT click 1 >/dev/null 2>&1; sleep 3
python /root/i38_waitgone.py org.laptop.Calculate 10; echo "calc-gone rc=$?"
shot s2-after-stop
echo "== F3 + wait"
$XT key F3 >/dev/null 2>&1; sleep 5
shot s3-after-f3
python /root/i38_waitgone.py org.laptop.Calculate 3; echo "calc-gone2 rc=$?"
echo "== Escape + wait"
$XT key Escape >/dev/null 2>&1; sleep 2
shot s4-after-escape
echo "== launch Paint (437,565)"
python /root/i38_measure.py org.laptop.Paint 437 565 "$R/paint-t10.xwd" 90 1.0
echo "paint rc=$?"
shot s5-after-paint
echo "== stop Paint (1155,30) + waitgone"
$XT move 1155 30 >/dev/null 2>&1; sleep 0.5; $XT click 1 >/dev/null 2>&1; sleep 3
python /root/i38_waitgone.py org.laptop.Paint 10; echo "paint-gone rc=$?"
shot s6-final
echo "== REHEARSAL DONE $(date -u +%T)"