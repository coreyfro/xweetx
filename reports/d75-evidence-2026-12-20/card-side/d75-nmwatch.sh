#!/bin/sh
while true; do
  echo "=== $(date +%s) $(date -u +%H:%M:%S)"
  nmcli -t dev show 2>/dev/null | grep -E "DEVICE|STATE|CONNECTION|TYPE" | head -6
  nmcli -t -f NAME,TYPE,DEVICE con show --active 2>/dev/null
  sleep 2
done
