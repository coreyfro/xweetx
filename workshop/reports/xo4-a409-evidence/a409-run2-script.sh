#!/bin/sh
# A-409 run 2: hear.py in background; clk/pcm capture at +1.2 s (inside the
# 3 s tone window); then hear.py's full output. Numbers only, nothing recorded.
python3 /usr/bin/hear.py plughw:0,0 > /tmp/a409-hear-run2.txt 2>&1 &
HPID=$!
sleep 1.2
echo "=CLK-SUMMARY="
grep -E "sspa|audio|i2s" /sys/kernel/debug/clk/clk_summary
echo "=PCM0P-STATUS="
cat /proc/asound/card0/pcm0p/sub0/status
echo "=PCM0P-HW="
cat /proc/asound/card0/pcm0p/sub0/hw_params
wait $HPID
echo "=RUN2-HEAR-OUTPUT="
cat /tmp/a409-hear-run2.txt
