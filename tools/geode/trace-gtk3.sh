#!/bin/bash
# usage: run.sh DEPTH  -> trace/xtrace-DEPTH.log
D=$1; N=$((90+D)); out=$PWD/xtrace-$D.log
Xvfb :$N -screen 0 1200x900x$D -nolisten tcp >/dev/null 2>&1 & XV=$!
sleep 2
export DISPLAY=:$N
xtrace -n -d :$N -D :$((N+100)) -o $out -k >/dev/null 2>&1 &
XT=$!; sleep 1
DISPLAY=:$((N+100)) GDK_BACKEND=x11 NO_AT_BRIDGE=1 timeout 40 gtk3-widget-factory >/dev/null 2>&1 &
sleep 8
W=$(DISPLAY=:$((N+100)) xdotool search --name "Widget Factory" | head -1)
for p in 2 3 1 2; do DISPLAY=:$((N+100)) xdotool mousemove --window $W 400 300 click 1; DISPLAY=:$((N+100)) xdotool key --window $W ctrl+Page_Down 2>/dev/null; sleep 2; done
DISPLAY=:$((N+100)) xdotool mousemove --window $W 200 150 click 1 type "Hello XO sixteen bit"; sleep 2
for y in 100 200 300 400 500; do DISPLAY=:$((N+100)) xdotool mousemove --window $W 300 $y; sleep 0.5; done
sleep 4; kill $XT $XV 2>/dev/null; wait 2>/dev/null
