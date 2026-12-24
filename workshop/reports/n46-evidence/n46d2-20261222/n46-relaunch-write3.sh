#!/bin/sh
# N46 (d) B-join relaunch — matches A's WORKING Write env (/proc/4496/environ).
# Fix vs n46-relaunch-write2.sh: per-aid SUGAR_ACTIVITY_ROOT + cwd = bundle dir.
AID=n46_wr1_1797944223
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
rm -f /tmp/n46-write-f.log
setsid sugar-activity3 -b org.laptop.Write -a $AID </dev/null >/tmp/n46-write-f.log 2>&1 &"
su -s /bin/sh olpc -c "$CMD"
echo LAUNCH-ISSUED
