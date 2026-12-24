#!/bin/sh
# k26-152-gpio-poll.sh -- A-169 ruling 1: continuous READ-ONLY polling of the
# CS5536 GPIO low bank (OUTPUT_VAL + OUTPUT_ENABLE, 0.2 s target cadence) on
# .152 during the 7.3 (73d61) leg. Port reads ONLY; never writes a register.
# Runs ON THE CARD under busybox ash. Staged to /tmp (tmpfs) -- nothing on the
# card's storage is touched.
#
# Usage: sh k26-152-gpio-poll.sh <duration_seconds> [logfile]
# Line format: <uptime_s> <OUTPUT_VAL_hex8> <OUTPUT_ENABLE_hex8>
#   (one 8-byte port read at the cs5535-gpio base covers both registers:
#    +0x00 OUTPUT_VAL, +0x04 OUTPUT_ENABLE; od -t x4 prints each word as the
#    accepted captures did, so values are directly comparable with
#    workshop/reports/d76-evidence-2026-12-20/sec3-capture-152-control-618.txt)
# Bits that matter: 11 = DCON_LOAD (low = held frame), 14/15 = SMB idle bits
# that diverged between .93 and .152 under 7.3 (A-169).
DUR=${1:-1500}
LOG=${2:-/tmp/k26-gpio-poll.log}

GPIOBASE=$(awk '/[Gg][Pp][Ii][Oo]|cs5535/ {print $1; exit}' /proc/ioports 2>/dev/null | cut -d- -f1)
if [ -z "$GPIOBASE" ] || [ ! -e /dev/port ]; then
  echo "POLLER-FAIL: no gpio base in /proc/ioports or no /dev/port (base='$GPIOBASE')" >> "$LOG"
  exit 1
fi
BASE=$(( 0x$GPIOBASE ))   # ioports prints HEX ranges (1000-10ff), base is hex
START_U=$(cut -d' ' -f1 /proc/uptime)
END=$(( ${START_U%.*} + DUR ))
echo "# poll start: uptime=${START_U}s base=0x$GPIOBASE dur=${DUR}s kernel=$(uname -r) end_uptime=${END}s" >> "$LOG"

while :; do
  up=$(cut -d' ' -f1 /proc/uptime)
  raw=$(dd if=/dev/port bs=1 skip=$BASE count=8 2>/dev/null | od -A n -t x4)
  set -- $raw
  if [ -n "${1:-}" ] && [ -n "${2:-}" ]; then
    echo "$up $1 $2" >> "$LOG"
  else
    echo "$up READ-FAIL" >> "$LOG"
  fi
  [ "${up%.*}" -ge "$END" ] && break
  sleep 0.2   # busybox sleep takes fractions (xweetx-session X_POLL precedent)
done
echo "# poll end: uptime=$(cut -d' ' -f1 /proc/uptime)s lines=$(wc -l < "$LOG")" >> "$LOG"
