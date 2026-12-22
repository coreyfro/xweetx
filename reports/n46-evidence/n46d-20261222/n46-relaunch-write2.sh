#!/bin/sh
# relaunch Write on THIS guest, n46-launch.sh shape verbatim, fixed aid.
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env
CMD="cd /home/olpc || exit 9
set -a
. /tmp/.d67-session.env
set +a
export SUGAR_BUNDLE_PATH=/usr/share/sugar/activities/Write.activity
export SUGAR_BUNDLE_ID=org.laptop.Write
export SUGAR_ACTIVITY_ROOT=/tmp
rm -f /tmp/n46-write-e.log
setsid sugar-activity3 -b org.laptop.Write -a n46_wr1_1797944223 </dev/null >/tmp/n46-write-e.log 2>&1 &"
su -s /bin/sh olpc -c "$CMD"
echo LAUNCH-ISSUED
