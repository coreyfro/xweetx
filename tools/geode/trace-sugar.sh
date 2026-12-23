#!/bin/bash
# usage: sugar.sh DEPTH -> sugar-DEPTH.log (xtrace of a scripted Sugar 0.121 session, run as user olpc)
# Needs: Xvfb, xtrace, xdotool, imagemagick, sugar-session (Ubuntu 24.04 ships Sugar 0.121 for Python 3.12),
# a user "olpc", and /home/olpc/bin/python3 -> python3.12 when the system python3 is newer.
D=$1; N=$((60+D)); T=$((N+100)); here=$PWD; out=$here/sugar-$D.log  # outputs go to the current directory
Xvfb :$N -screen 0 1200x900x$D -nolisten tcp -ac >/dev/null 2>&1 & XV=$!; sleep 2
(umask 000; exec xtrace -n -d :$N -D :$T -o $out -k >/dev/null 2>&1) & XT=$!; sleep 1
rm -rf /home/olpc/.sugar /home/olpc/.config/dconf
sudo -u olpc env -i PATH=/home/olpc/bin:/usr/bin:/bin HOME=/home/olpc DISPLAY=:$T LANG=C.UTF-8 dbus-run-session -- bash -c '
 gsettings set org.sugarlabs.user nick "xo"
 gsettings set org.sugarlabs.user color "#FF2B34,#005FE4"
 timeout 190 sugar >$HOME/sugar.out 2>&1 &
 sleep 35; for i in 1 2 3; do xdotool mousemove 1136 860 click 1; sleep 4; done; xdotool mousemove 1047 430 click 1; sleep 2; xdotool mousemove 1136 860 click 1; sleep 25; import -window root /home/olpc/shot1.png
 k(){ xdotool key $1; sleep ${2:-4}; }
 k F6; k F6; k F1 6; k F3 5; k ctrl+2 5; k ctrl+1 5
 xdotool mousemove 600 450; sleep 3; xdotool mousemove 650 300; sleep 3; xdotool mousemove 500 600; sleep 3
 xdotool mousemove 600 450 click 3; sleep 4; xdotool key Escape; sleep 2
 k F5 6; import -window root /home/olpc/shot2.png; k F3 5; sleep 5
 tail -8 $HOME/sugar.out
' > $here/sugar-$D.out 2>&1
kill $XT $XV 2>/dev/null; pkill -f "xtrace -n -d :$N" 2>/dev/null; wait 2>/dev/null; rm -f /tmp/.X11-unix/X$T
