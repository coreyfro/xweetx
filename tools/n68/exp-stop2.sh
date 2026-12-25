#!/bin/sh
# exp-stop2.sh — N68 Xorg-crash repro: launch via zygote, MAPPED, TERM,
# then IMMEDIATELY query the dead window id (xwintree has <winid>), the way
# the nine-phase wgone did. Reports whether Xorg survives.
# usage: exp-stop2.sh zygote|stock
D=/tmp/n68
MODE=${1:-zygote}
ACT_DIR=/usr/share/sugar/activities/Calculate.activity
BID=org.laptop.Calculate
AID=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
AROOT=$D/aroot/exp2-$MODE
rm -rf "$AROOT"; mkdir -p "$AROOT"
rm -f $D/xlt-exp2.out $D/exp2.log $D/exp2-watch.out

XORG_PID=""
for p in /proc/[0-9]*; do
    [ "$(cat $p/comm 2>/dev/null)" = "Xorg" ] && { XORG_PID=${p#/proc/}; break; }
done
echo "Xorg pid before: $XORG_PID"

cd /home/olpc
set -a; . $D/session.env; set +a
nohup python3 $D/xlaunchtime.py $BID 90 > $D/xlt-exp2.out 2>&1 </dev/null &
sleep 2
cd "$ACT_DIR"
export SUGAR_BUNDLE_PATH="$ACT_DIR" SUGAR_BUNDLE_ID="$BID" SUGAR_ACTIVITY_ROOT="$AROOT"
if [ "$MODE" = zygote ]; then
    export SUGAR_ZYGOTE_SOCKET=$D/zygote.sock
    nohup python3 $D/sugar-activity3 -b "$BID" -a "$AID" > $D/exp2.log 2>&1 </dev/null &
else
    nohup /usr/bin/sugar-activity3 -b "$BID" -a "$AID" > $D/exp2.log 2>&1 </dev/null &
fi
CPID=$!
echo "launched $MODE pid $CPID"

i=0; M=""; WIN=""
while [ $i -lt 60 ]; do
    M=$(grep -E '^(MAPPED|TIMEOUT)' $D/xlt-exp2.out 2>/dev/null | head -1)
    [ -n "$M" ] && break
    sleep 2; i=$((i+1))
done
WIN=$(printf '%s' "$M" | awk '{print $3}')
echo "window: ${M:-none} (id ${WIN:-?})"

kill -TERM $CPID 2>/dev/null
echo "TERM sent"
i=0
while [ $i -lt 30 ]; do
    kill -0 $CPID 2>/dev/null || break
    sleep 1; i=$((i+1))
done
echo "activity exited; querying has $WIN NOW"

# immediate specific-window query (the nine-phase wgone pattern), 6s watchdog
( python3 $D/xwintree.py has "$WIN" > $D/exp2-watch.out 2>&1 ) &
WP=$!
i=0
while [ $i -lt 6 ]; do
    kill -0 $WP 2>/dev/null || break
    sleep 1; i=$((i+1))
done
if kill -0 $WP 2>/dev/null; then
    kill -9 $WP 2>/dev/null
    echo "has-query: HUNG (no reply in 6s)"
else
    echo "has-query: replied $(cat $D/exp2-watch.out 2>/dev/null | head -1)"
fi

NEW_PID=""
for p in /proc/[0-9]*; do
    [ "$(cat $p/comm 2>/dev/null)" = "Xorg" ] && { NEW_PID=${p#/proc/}; break; }
done
echo "Xorg pid after: ${NEW_PID:-GONE} (was $XORG_PID)"
tail -2 /tmp/Xorg.0.0.log 2>/dev/null | grep -i "segfault\|fatal" && echo "XORG LOG: crash marker present" || echo "XORG LOG: no crash marker"