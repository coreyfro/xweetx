#!/bin/sh
# A-412 §5 / A-410 §4 run 3 on the real XO-4; then the dmesg tail (the
# per-run -121 / set_sysclk lines, for comparison with A-409 §6).
date
python3 /usr/bin/hear.py plughw:0,0 > /root/a412-run3.txt 2>&1 &
HPID=$!
( sleep 90; kill $HPID 2>/dev/null ) &
WPID=$!
wait $HPID; RC=$?
kill $WPID 2>/dev/null
echo "run3 rc=$RC"
dmesg | tail -40 > /root/a412-dmesg-tail.txt
echo "dmesg tail saved"
date
