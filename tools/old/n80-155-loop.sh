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
G="ssh -n -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=$KH -o ConnectTimeout=15 -p $P root@127.0.0.1"
DETAIL=${TSV%.tsv}.detail.log

# Resumable: an existing TSV is kept (append) and its locales are skipped, so a
# VM restart + re-run continues where the guard stopped.
if [ -s $TSV ]; then
    echo "$(date -u +%H:%M:%S) RESUME: $TSV exists ($(wc -l < $TSV) lines); done locales will be skipped" >> $DETAIL
else
    printf 'loc\tjarabe_lang\tjarabe_language\tcalc_lang\tcalc_language\twindow\tseconds\ttb_calc\ttb_shell\ttb_known\twm_fail\tlocale_warn\tverdict\tnote\n' > $TSV
    : > $DETAIL
fi

# sanity: the runner must be on the guest AND non-empty (an empty file makes
# every locale "succeed" with no output and burns the third)
$G "test -s /home/olpc/n70/p155run.sh" || { echo "p155run.sh missing/empty on guest $P" | tee -a $DETAIL; exit 1; }

TO="timeout 420"
command -v timeout >/dev/null 2>&1 || TO=""

while read -r LOC; do
    [ -n "$LOC" ] || continue
    LOCB=${LOC%.utf8}   # the TSV loc column is the bare name (p155run normalises)
    # skip locales already in the TSV (resume after an abort)
    if awk -F'\t' -v l="$LOCB" '$1==l{found=1} END{exit !found}' $TSV 2>/dev/null; then
        echo "$(date -u +%H:%M:%S) skip $LOC (already in TSV)" >> $DETAIL
        continue
    fi
    AVAIL=$(free -m | awk '/Mem:/{print $7}')
    if [ "$AVAIL" -lt 5000 ]; then
        echo "$(date -u +%H:%M:%S) ABORT: smarty available ${AVAIL}MB < 5000MB" | tee -a $DETAIL
        break
    fi
    OUTLINE=$($TO $G "sh /home/olpc/n70/p155run.sh $LOC $P" 2>>$DETAIL)
    RC=$?
    if [ $RC -ne 0 ] || [ -z "$OUTLINE" ]; then
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$LOCB" "" "" "" "" "" "" "" "" "" "" "" "SSH-FAIL" "rc=$RC" >> $TSV
        echo "$(date -u +%H:%M:%S) $LOC: rc=$RC outline='${OUTLINE}'" >> $DETAIL
        continue
    fi
    echo "$OUTLINE" >> $TSV
    # guest memory guard (the 256 MB guest is the binding constraint, A-320 §2)
    GAVAIL=$($G "free -k | awk '/Mem/{print int(\$7/1024)\"MB\"}'" 2>/dev/null)
    GAVAIL_KB=$($G "free -k | awk '/Mem/{print \$7}'" 2>/dev/null)
    echo "$(date -u +%H:%M:%S) $LOC done: avail=${GAVAIL:-?} smarty_avail=${AVAIL}MB" >> $DETAIL
    if [ -n "$GAVAIL_KB" ] && [ "$GAVAIL_KB" -lt 51200 ] 2>/dev/null; then
        echo "$(date -u +%H:%M:%S) guest available ${GAVAIL_KB}KB < 50MB: rebooting the guest (its home stays)" | tee -a $DETAIL
        $G "sync; reboot" 2>/dev/null
        sleep 10; UP=no; n=0
        while [ $n -lt 36 ]; do
            $G "ps -eo args | grep -q '[j]arabe.main'" 2>/dev/null && { UP=yes; break; }
            sleep 5; n=$((n+1))
        done
        [ $UP = yes ] || { echo "$(date -u +%H:%M:%S) ABORT: guest did not come back in 3 min" | tee -a $DETAIL; break; }
        sleep 20
    fi
done < $LIST
echo "$(date -u +%H:%M:%S) loop finished for $LIST" >> $DETAIL
