#!/bin/sh
# K37 acoustic loopback, one run. usage: sh k37-loop.sh <tag>
# Records 6 s from hw:0, plays the test WAV 1 s in, reports both rc's.
TAG=$1
cd /tmp || exit 1
arecord -D hw:0 -t wav -f S16_LE -r 16000 -c 2 -d 6 k37-$TAG.wav &
RP=$!
sleep 1
aplay -q k37-test.wav
echo "aplay rc=$?"
wait $RP
echo "arecord rc=$?"
ls -la k37-$TAG.wav
