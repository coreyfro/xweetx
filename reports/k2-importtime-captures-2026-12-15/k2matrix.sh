#!/bin/sh
# K2 matrix: 3 with / 3 without, interleaved per rep, patched traceback shadowed from /tmp/p (tmpfs)
ACT=/usr/share/sugar/activities/Calculate.activity
uptime
for n in 1 2 3; do
  PYTHONPATH=/tmp/p:$ACT python3 -X importtime -c 'import calculate' > /tmp/k2-calc-with-$n.txt 2>&1
  echo "calc-with-$n rc=$?"
  PYTHONPATH=$ACT python3 -X importtime -c 'import calculate' > /tmp/k2-calc-without-$n.txt 2>&1
  echo "calc-without-$n rc=$?"
  PYTHONPATH=/tmp/p python3 -X importtime /tmp/k2j.py > /tmp/k2-jarabe-with-$n.txt 2>&1
  echo "jarabe-with-$n rc=$?"
  python3 -X importtime /tmp/k2j.py > /tmp/k2-jarabe-without-$n.txt 2>&1
  echo "jarabe-without-$n rc=$?"
done
uptime
ls -la /tmp/k2-*.txt