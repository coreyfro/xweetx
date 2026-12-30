#!/bin/sh
# A-412 §5 / A-410 §4 run 2, session B (second login): one second after the
# start, capture both PCM streams' status, /proc/interrupts twice with half a
# second between, and the audio lines of clk_summary. Then wait for hear.py
# (killed at 90 s if it hangs). Numbers only; nothing recorded from the mic.
HPID=$(cat /root/a412-run2.pid)
sleep 1
{
echo "=DATE="; date
echo "=PCM0P-STATUS="; cat /proc/asound/card0/pcm0p/sub0/status
echo "=PCM0C-STATUS="; cat /proc/asound/card0/pcm0c/sub0/status
echo "=INTERRUPTS-1="; cat /proc/interrupts
sleep 0.5
echo "=INTERRUPTS-2="; cat /proc/interrupts
echo "=CLK-SUMMARY-AUDIO="; grep -E "sspa|audio|i2s" /sys/kernel/debug/clk/clk_summary
} > /root/a412-run2-capture.txt 2>&1
echo "capture done"
date
N=0
while kill -0 $HPID 2>/dev/null; do
  N=$((N+1))
  if [ $N -ge 88 ]; then kill $HPID 2>/dev/null; break; fi
  sleep 1
done
echo "run2 wait done"
date
