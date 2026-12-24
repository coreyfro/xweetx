#!/bin/sh
# n46-shot.sh <a|b> <out.ppm> — screendump via QEMU monitor. NEVER sends quit.
V="$1"; OUT="$2"
case "$V" in
  a) S="$HOME/n46-vm-a/run/mon.sock" ;;
  b) S="$HOME/n46-vm-b/run/mon.sock" ;;
  *) echo "usage: $0 a|b out.ppm"; exit 2 ;;
esac
{ sleep 0.4; echo "screendump $OUT"; sleep 1.2; } | timeout 8 socat - UNIX-CONNECT:"$S" >/dev/null 2>&1
ls -la "$OUT" 2>&1
