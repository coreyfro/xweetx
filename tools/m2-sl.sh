#!/bin/sh
# m2-sl.sh BUNDLE DBUS_ADDR [TREE] [SUGAR_VERSION] [MODE] [USER] — detached sugar-launch (A-1 method).
# MODE=chroot (default): runs inside an xo-sugar-chroot tree on our test card as uid 1000
#   via python setuid (no setpriv in the stock trees). TREE picks /mnt/xosugar-<TREE>.
# MODE=native: real stock device (M2b .65) — runs sugar-launch natively as USER (default
#   olpc) via su, no chroot. Exercise on the first real M2b run (chroot-proven 2026-12-11).
# Injects SUGAR_VERSION/SUGAR_BUNDLE_ID/SUGAR_BUNDLE_VERSION: sugar3's
# activityfactory.get_environment() omits the version vars and Paint's telemetry.py
# KeyErrors without them (stock1311, 2026-12-11). SUGAR_BUNDLE_VERSION auto-read from
# the bundle's activity/activity.info. Trailing & is REQUIRED (without it the ssh
# channel attaches to the activity and polling deadlocks — v3 lesson).
# Usage: /root/m2-sl.sh org.laptop.Oficina 'unix:abstract=/tmp/dbus-XXXX,guid=...' [stock1311] [0.112] [chroot] [olpc]
B=$1; A=$2; T=${3:-stock1311}; SV=${4:-}; MODE=${5:-chroot}; U=${6:-olpc}
LOGDIR="${M2SL_LOGDIR:-/root}"
[ -z "$SV" ] && case "$T" in stock1311) SV=0.112;; stock113) SV=0.94.1;; *) SV=unknown;; esac
if [ "$MODE" = chroot ]; then
  R=/mnt/xosugar-$T
  INFO=$(grep -l "bundle_id = $B" $R/home/olpc/Activities/*/activity/activity.info 2>/dev/null | head -1)
  BV=$(grep "^activity_version" "$INFO" 2>/dev/null | cut -d= -f2 | tr -d ' ')
  [ -z "$BV" ] && BV=0
  chroot $R /usr/bin/python -c 'import os,sys
os.setgid(1000); os.setuid(1000); os.chdir("/")
env = dict(os.environ)
env["DISPLAY"]=":0"; env["DBUS_SESSION_BUS_ADDRESS"]=sys.argv[1]
env["HOME"]="/home/olpc"; env["USER"]="olpc"
env["SUGAR_VERSION"]=sys.argv[3]; env["SUGAR_BUNDLE_ID"]=sys.argv[2]
env["SUGAR_BUNDLE_VERSION"]=sys.argv[4]
os.execve("/usr/bin/sugar-launch", ["sugar-launch", sys.argv[2]], env)' "$A" "$B" "$SV" "$BV" >"$LOGDIR/m2-sl-$B.log" 2>&1 </dev/null &
else
  # native: find the bundle's activity.info for the version, then su to the session user
  INFO=$(find /home -maxdepth 4 -path "*Activities/*/activity/activity.info" 2>/dev/null | while read f; do grep -q "bundle_id = $B" "$f" 2>/dev/null && echo "$f" && break; done | head -1)
  BV=$(grep "^activity_version" "$INFO" 2>/dev/null | cut -d= -f2 | tr -d ' ')
  [ -z "$BV" ] && BV=0
  su "$U" -c "cd; export DISPLAY=:0; export DBUS_SESSION_BUS_ADDRESS='$A'; export SUGAR_VERSION='$SV'; export SUGAR_BUNDLE_ID='$B'; export SUGAR_BUNDLE_VERSION='$BV'; exec sugar-launch '$B'" >"$LOGDIR/m2-sl-$B.log" 2>&1 </dev/null &
fi