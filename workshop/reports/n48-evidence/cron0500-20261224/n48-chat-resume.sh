#!/bin/sh
# cron-0500: resume A's Chat on the LIVE chat-room aid (standard per-bundle env,
# D58 shape). No deletes; fresh log name.
AID=n46_n48ca2_1798044666
BUNDLE=/usr/share/sugar/activities/Chat.activity
LOG=/tmp/cron0500-chat-a1.log
[ -d "$BUNDLE" ] || { echo "NO-BUNDLE"; exit 9; }
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
touch "$LOG"; chown olpc:olpc "$LOG"
CMD="cd $BUNDLE || exit 9
set -a
. /tmp/.d67-session.env
set +a
export SUGAR_BUNDLE_PATH=$BUNDLE
export SUGAR_BUNDLE_ID=org.laptop.Chat
export SUGAR_ACTIVITY_ROOT=/home/olpc/.sugar/default/org.laptop.Chat
setsid python3 /usr/bin/sugar-activity3 activity.Chat -b org.laptop.Chat -a $AID </dev/null >$LOG 2>&1 &"
su -s /bin/sh olpc -c "$CMD"
echo LAUNCH-ISSUED
sleep 14
echo "--- chat processes on A ---"
ps w | grep '[p]ython3.*org.laptop.Chat' | head -3