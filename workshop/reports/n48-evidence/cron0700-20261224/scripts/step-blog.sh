#!/bin/sh
# c0700: read B's shell.log + Chat log tails (invite window)
echo '=== B shell.log (last 40) ==='
tail -40 /home/olpc/.sugar/default/logs/shell.log 2>/dev/null
echo '=== B Chat log (last 25) ==='
tail -25 /home/olpc/.sugar/default/logs/org.laptop.Chat-1.log 2>/dev/null
