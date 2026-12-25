#!/bin/sh
# exp-stop.sh — N68 Xorg-crash isolation: launch one activity (stock or
# zygote), wait for its window, TERM it, then report whether Xorg survived.
# usage: exp-stop.sh stock|zygote
D=/tmp/n68
MODE=${1:-stock}
A=Calculate
ACT_DIR=/usr/share/sugar/activities/Calculate.activity
BID=org.laptop.Calculate
AID=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
AROOT=$D/aroot/exp-$MODE
rm -rf "$AROOT"; mkdir -p "$AROOT"
rm -f $D/xlt-exp.out $D/exp.log $D/exp-watch.out

XORG_PID=""
for p in /proc/[0-9]*; do
    [ "$(cat $p/comm 2>/dev/null)" = "Xorg" ] && { XORG_PID=${p#/proc/}; break; }
done
echo "Xorg pid before: $XORG_PID"

cd /home/olpc
set -a; . $D/session.env; set +a
nohup python3 $D/xlaunchtime.py $BID 90 > $D/xlt-exp.out 2>&1 </dev/null &
sleep 2

cd "$ACT_DIR"
export SUGAR_BUNDLE_PATH="$ACT_DIR" SUGAR_BUNDLE_ID="$BID" SUGAR_ACTIVITY_ROOT="$AROOT"
if [ "$MODE" = zygote ]; then
    export SUGAR_ZYGOTE_SOCKET=$D/zygote.sock
    nohup python3 $D/sugar-activity3 -b "$BID" -a "$AID" > $D/exp.log 2>&1 </dev/null &
else
    nohup /usr/bin/sugar-activity3 -b "$BID" -a "$AID" > $D/exp.log 2>&1 </dev/null &
fi
CPID=$!
echo "launched $MODE pid $CPID"

i=0; M=""
while [ $i -lt 60 ]; do
    M=$(grep -E '^(MAPPED|TIMEOUT)' $D/xlt-exp.out 2>/dev/null | head -1)
    [ -n "$M" ] && break
    sleep 2; i=$((i+1))
done
echo "window: ${M:-none}"

kill -TERM $CPID 2>/dev/null
echo "TERM sent to $CPID"
i=0
while [ $i -lt 30 ]; do
    kill -0 $CPID 2>/dev/null || break
    sleep 1; i=$((i+1))
done
if kill -0 $CPID 2>/dev/null; then echo "activity: still alive after 30s"; else echo "activity: exited"; fi
sleep 3

# watchdog X probe: xwintree list under an 8s kill-switch
( python3 $D/xwintree.py list > $D/exp-watch.out 2>&1 ) &
WP=$!
i=0
while [ $i -lt 8 ]; do
    kill -0 $WP 2>/dev/null || break
    sleep 1; i=$((i+1))
done
if kill -0 $WP 2>/dev/null; then
    kill -9 $WP 2>/dev/null
    echo "X probe: HUNG (no reply in 8s)"
fi
echo "X probe output: $(head -3 $D/exp-watch.out 2>/dev/null | tr '\n' ' ')"
NEW_PID=""
for p in /proc/[0-9]*; do
    [ "$(cat $p/comm 2>/dev/null)" = "Xorg" ] && { NEW_PID=${p#/proc/}; break; }
done
echo "Xorg pid after: ${NEW_PID:-GONE} (was $XORG_PID)"
tail -2 /tmp/Xorg.0.0.log 2>/dev/null | grep -i "segfault\|fatal\|error" && echo "XORG LOG: crash marker present" || echo "XORG LOG: no crash marker in tail"