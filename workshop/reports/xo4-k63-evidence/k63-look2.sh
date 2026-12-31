#!/bin/sh
# K63 run 3: hear.py unchanged, with the A-414 §5 look (same logic as
# a414-watch.sh, outputs renamed k63-*). Read-only except the two output
# files under /root.
date
echo "hear.py sum: $(sha256sum /usr/bin/hear.py)"
ST=/proc/asound/card0/pcm0p/sub0/status
# start hear.py unchanged
python3 /usr/bin/hear.py plughw:0,0 > /root/k63-look2-hear.txt 2>&1 &
HPID=$!
# poll pcm0p status every 0.1 s until RUNNING, max 20 s (A-414 §5)
i=0
RUN=no
while [ $i -lt 200 ]; do
  if grep -q RUNNING "$ST" 2>/dev/null; then RUN=yes; break; fi
  sleep 0.1
  i=$((i+1))
done
echo "watch: RUNNING=$RUN after $i x 0.1 s"
{
  echo "=== pcm0p status (at look) ==="; cat "$ST" 2>/dev/null
  echo "=== pcm0c status (at look) ==="; cat /proc/asound/card0/pcm0c/sub0/status 2>/dev/null
  echo "=== clk_summary: sspa/audio/sys_clk (at look) ==="
  grep -E "sspa|audio|sys_clk" /sys/kernel/debug/clk/clk_summary 2>/dev/null
  echo "=== interrupts t0 ==="; cat /proc/interrupts 2>/dev/null
  sleep 0.5
  echo "=== interrupts t1 (+0.5 s) ==="; cat /proc/interrupts 2>/dev/null
  echo "=== regmap 0-001a registers (at look) ==="
  cat /sys/kernel/debug/regmap/0-001a/registers 2>/dev/null || echo "(not present)"
} > /root/k63-look2-look.txt 2>&1
wait $HPID; RC=$?
echo "hear rc=$RC"
echo "--- hear.py output ---"
cat /root/k63-look2-hear.txt
date
