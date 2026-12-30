#!/bin/sh
# A-412 §5 / A-410 §4 run 1 on the real XO-4 (new hear.py, PCM 204).
# hear.py's output to its own file; 90 s watchdog (143 = killed = hung).
date
python3 /usr/bin/hear.py plughw:0,0 > /root/a412-run1.txt 2>&1 &
HPID=$!
( sleep 90; kill $HPID 2>/dev/null ) &
WPID=$!
wait $HPID; RC=$?
kill $WPID 2>/dev/null
echo "run1 rc=$RC"
date
