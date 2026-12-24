#!/bin/sh
# n46-launch-write-aid.sh <AID> — launch Write with the per-aid env shape
# (matches A's working pid-4496 environ; proven in n46d2 run for B's join).
AID="$1"
if [ -z "$AID" ]; then echo "usage: $0 <AID>"; exit 2; fi
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env
mkdir -p /tmp/$AID
chown olpc:olpc /tmp/$AID
CMD="cd /usr/share/sugar/activities/Write.activity || exit 9
set -a
. /tmp/.d67-session.env
set +a
export SUGAR_BUNDLE_PATH=/usr/share/sugar/activities/Write.activity
export SUGAR_BUNDLE_ID=org.laptop.Write
export SUGAR_ACTIVITY_ROOT=/tmp/$AID
rm -f /tmp/n46-write-$AID.log
setsid sugar-activity3 -b org.laptop.Write -a $AID </dev/null >/tmp/n46-write-$AID.log 2>&1 &"
su -s /bin/sh olpc -c "$CMD"
echo "LAUNCH-ISSUED aid=$AID"
