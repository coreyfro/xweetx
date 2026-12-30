#!/bin/sh
# A-412 §5 / A-410 §4 run 2, session A (first login): start hear.py in the
# background, write its PID for the second session's capture.
date
nohup python3 /usr/bin/hear.py plughw:0,0 > /root/a412-run2.txt 2>&1 &
echo $! > /root/a412-run2.pid
cat /root/a412-run2.pid
