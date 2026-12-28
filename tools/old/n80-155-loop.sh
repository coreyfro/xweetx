#!/bin/bash
# n80-155-loop.sh — drive the 155-locale loop on ONE VM (A-332 §6).
# Usage: n80-155-loop.sh <port> <workdir> <third-file> <tsv-out>
# One locale per call: writes .i18n, restarts the session, launches Calculate
# with the session's LANG/LANGUAGE (the A-332 §3 trap), checks window +
# tracebacks + warnings, appends ONE script-written TSV row. The row columns
# are fixed by p155run.sh, not by hand.
# Safety (A-320 §2): stops if smarty available memory drops under 5 GB, and if
# the guest's available memory drops under 50 MB (the guest would OOM); a
# per-locale timeout keeps a frozen guest from stalling the loop.
set -u
P=$1
W=$2
LIST=$3
TSV=$4
S155=$HOME/n80-155
KH=$HOME/$W/known_hosts
G="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=$KH -o ConnectTimeout=15 -p $P root@127.0.0.1"
DETAIL=${TSV%.tsv}.detail.log

echo -e "loc\tjarabe_lang\tjarabe_language\tcalc_lang\tcalc_language\twindow\tseconds\ttb_calc\ttb_shell\ttb_shell_env\twm_fail\tlocale_warn\tverdict\tnote" > $TSV
: > $DETAIL

# sanity: the runner must be on the guest
$G "test -f /home/olpc/n70/p155run.sh" || { echo "p155run.sh not staged on guest $P" | tee -a $DETAIL; exit 1; }

TO="timeout 420"
command -v timeout >/dev/null 2>&1 || TO=""

while read -r LOC; do
    [ -n "$LOC" ] || continue
    AVAIL=$(free -m | awk '/Mem:/{print $7}')
    if [ "$AVAIL" -lt 5000 ]; then
        echo "$(date -u +%H:%M:%S) ABORT: smarty available ${AVAIL}MB < 5000MB" | tee -a $DETAIL
        break
    fi
    OUTLINE=$($TO $G "sh /home/olpc/n70/p155run.sh $LOC $P" 2>>$DETAIL)
    RC=$?
    if [ $RC -ne 0 ] || [ -z "$OUTLINE" ]; then
        echo -e "$LOC\t\t\t\t\tssh-or-runner-failed\trc=$RC\t\t\t\t\t\t" >> $TSV
        echo "$(date -u +%H:%M:%S) $LOC: rc=$RC outline='${OUTLINE}'" >> $DETAIL
        continue
    fi
    echo "$OUTLINE" >> $TSV
    # guest memory guard (the 256 MB guest is the binding constraint, A-320 §2)
    GAVAIL=$($G "free -k | awk '/Mem/{print int(\$7/1024)\"MB\"}'" 2>/dev/null)
    GAVAIL_KB=$($G "free -k | awk '/Mem/{print \$7}'" 2>/dev/null)
    echo "$(date -u +%H:%M:%S) $LOC done: avail=${GAVAIL:-?} smarty_avail=${AVAIL}MB" >> $DETAIL
    if [ -n "$GAVAIL_KB" ] && [ "$GAVAIL_KB" -lt 51200 ] 2>/dev/null; then
        echo "$(date -u +%H:%M:%S) ABORT: guest available ${GAVAIL_KB}KB < 50MB — restart this VM before continuing" | tee -a $DETAIL
        break
    fi
done < $LIST
echo "$(date -u +%H:%M:%S) loop finished for $LIST" >> $DETAIL