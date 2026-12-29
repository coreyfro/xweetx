#!/bin/sh
A=$1; BID=$2; AID=$3; AROOT=$4; ACT_DIR=$5; shift 5
XARGS="$*"
mkdir -p "$AROOT/instance" "$AROOT/data" "$AROOT/tmp"
cd "$ACT_DIR" || exit 9
export SUGAR_BUNDLE_PATH="$ACT_DIR"
export SUGAR_BUNDLE_ID="$BID"
export SUGAR_ACTIVITY_ROOT="$AROOT"
rm -f "/tmp/n60/rc-$A.txt"
/usr/bin/sugar-activity3 $XARGS -b "$BID" -a "$AID" > "/tmp/n60/launch-$A.log" 2>&1
echo $? > "/tmp/n60/rc-$A.txt"
