#!/bin/sh
# rr.sh N — guest-side: launch Write through the (already-running) zygote,
# bracketed by xlaunchtime. Run as the session user. D100/N67/N65 tool.
N=$1
D=/tmp/d100
ACT=/usr/share/sugar/activities/Write.activity
BID=org.laptop.AbiWordActivity
AID=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
rm -rf $D/aroot-rr$N 2>/dev/null
mkdir -p $D/aroot-rr$N
cd /home/olpc || exit 1
set -a
. $D/session.env
set +a
nohup python3 $D/xlaunchtime.py $BID 90 > $D/xlt-rr$N.out 2>&1 </dev/null &
sleep 6
cd "$ACT" || exit 1
export SUGAR_BUNDLE_PATH=$ACT
export SUGAR_BUNDLE_ID=$BID
export SUGAR_ACTIVITY_ROOT=$D/aroot-rr$N
export SUGAR_ZYGOTE_SOCKET=$D/zygote.sock
nohup python3 $D/sugar-activity3 AbiWordActivity.AbiWordActivity \
    -b $BID -a $AID > $D/launch-rr$N.log 2>&1 </dev/null &
echo "rr$N launched aid=$AID"
