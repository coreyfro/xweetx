#!/bin/sh
# p155run.sh — N70 Part D: one locale end-to-end on a kvm VM (A-332 §3–§5).
# Runs as ROOT in the guest. Usage: sh /home/olpc/n70/p155run.sh <loc> <tag>
#   <loc> = locale without .utf8 (e.g. hi_IN); <tag> = unique file tag (port).
#
# Per locale: write .i18n (olpc:olpc) -> empty the logs -> restart the session
# (kill jarabe AND the stale metacity — a stale WM makes the new session's
# metacity crash-loop on "already has a window manager") -> wait for a STABLE
# new jarabe (same pid 10 s straight; xweetx-session may cycle the e16
# fallback first, so one transient jarabe is not enough) -> launch Calculate
# with the SESSION's LANG/LANGUAGE + dbus read from that jarabe's
# /proc/PID/environ (the A-332 §3 trap; re-read after the stability wait, and
# check the bus socket exists — a stale bus caused a false traceback on the
# first proof attempt) -> detect the window (xwaitwin.py) -> check tracebacks
# + locale warnings -> print ONE TSV row (detail on stderr) -> kill Calculate.
#
# Verdict (A-332 §4 + §5): PASS needs both LANGs equal to the wanted locale,
# the window up, no traceback in Calculate's output, no traceback in shell.log
# outside the known environmental Telepathy restart family, no "locale not
# supported" warning, AND the locale must exist in the image's `locale -a`
# (the xx_XX proof: an invalid locale gets NO signal from the session — it
# silently falls back to English — so the script itself must catch it).
LOC=$1
TAG=$2
# the roster may carry the .utf8 suffix (locale -a names); normalise so the
# suffix is added exactly once (km_KH.utf8 and km_KH both -> km_KH.utf8)
LOC=${LOC%.utf8}
[ -n "$LOC" ] && [ -n "$TAG" ] || { echo "usage: p155run.sh <loc> <tag>" >&2; exit 2; }
I18N=/home/olpc/.i18n
LOGS=/home/olpc/.sugar/default/logs
OUT=/tmp/p155-$TAG
WALL=/tmp/p155-wall-$TAG.txt
CALC_DIR=/usr/share/sugar/activities/Calculate.activity

jarabe_pid() { ps -eo pid,args | grep "[j]arabe.main" | awk '{print $1}' | head -1; }
metacity_pids() { ps -eo pid,args | grep "[m]etacity --no-force-fullscreen" | awk '{print $1}'; }
read_bus() { tr '\0' '\n' < /proc/$1/environ | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p' | head -1; }
read_lang() { tr '\0' '\n' < /proc/$1/environ | sed -n 's/^LANG=//p' | head -1; }
read_lang_u() { tr '\0' '\n' < /proc/$1/environ | sed -n 's/^LANGUAGE=//p' | head -1; }
bus_socket() { echo "$1" | sed -n 's/^unix:path=\([^,]*\).*/\1/p'; }

# tb_judge known FILE: how many tracebacks are the restart burst.
# tb_judge other FILE: the last line and last code line of each one that is not.
tb_judge() {
    awk -v want="$1" '
      function done() {
        if (!inb) return
        if (blk ~ /Telepathy|buddy\.py|neighborhood\.py|salut/ && last ~ /DBusException|org\.freedesktop\.DBus\.Error/) known++
        else if (want == "other") print "OTHER traceback: " last "  <- " frame
        inb = 0
      }
      /^Traceback \(most recent call last\):/ { done(); inb = 1; blk = ""; last = "(cut off)"; frame = ""; next }
      inb && /^[ \t]/ { blk = blk $0 "\n"; if ($0 ~ /File "/) frame = $0; next }
      inb && /^$/ { next }
      inb { last = $0; blk = blk $0; done() }
      END { done(); if (want == "known") print known + 0 }
    ' "$2" 2>/dev/null
}

# 0. kill stray activity processes from a previous round (bound the 256 MB)
for P in $(ps -eo pid,args | grep "[C]alculate.activity" | awk '{print $1}'); do kill $P 2>/dev/null; done
for P in $(ps -eo pid,args | grep "[s]ugar-activity3" | awk '{print $1}'); do kill $P 2>/dev/null; done

# 1. .i18n: shell assignments (B7/Method lessons), owned olpc:olpc 644
printf 'LANG="%s.utf8"\nLANGUAGE="%s.utf8"\n' "$LOC" "$LOC" > $I18N
chown olpc:olpc $I18N
chmod 644 $I18N

# 2. empty this boot's logs (A-310 §2)
rm -f $LOGS/*.log 2>/dev/null

# 3. restart the session: kill jarabe AND metacity (stale metacity => the new
#    session's WM crash-loops on "Screen 0 ... already has a window manager")
# The old session's buses outlive it (dbus-launch waits for X, not for Sugar) and
# eat ~2.4 MB per round: note them now, stop exactly those once the new one stands.
OLDBUS=$(ps -eo pid,user,args | awk '$2 == "olpc" && /[d]bus-(launch|daemon)/ {print $1}')
OLDJP=$(jarabe_pid)
[ -n "$OLDJP" ] && kill $OLDJP
for P in $(metacity_pids); do kill $P 2>/dev/null; done

# 4. wait for a STABLE new jarabe: same pid 10 s straight (xweetx-session may
#    run the e16 fallback / a second sugar start first). Cap 180 s.
NEWJP=""
i=0; stable=0; last=""
while [ $i -lt 180 ]; do
    sleep 1; i=$((i+1))
    P=$(jarabe_pid)
    if [ -n "$P" ] && [ "$P" != "$OLDJP" ]; then
        if [ "$P" = "$last" ]; then
            stable=$((stable+1))
            if [ $stable -ge 10 ]; then NEWJP=$P; break; fi
        else
            last=$P; stable=0
        fi
    else
        last=""; stable=0
    fi
done
if [ -z "$NEWJP" ]; then
    printf '%s\t\t\t\t\tno\t\t0\t0\t0\t0\tFAIL\tno-stable-jarabe-180s\n' "$LOC"
    echo "detail: no stable new jarabe within 180 s (old=$OLDJP last=$last)" >&2
    exit 1
fi

for P in $OLDBUS; do kill $P 2>/dev/null; done

# 5. the session's locale + bus from the STABLE jarabe (A-332 §3); verify the
#    bus socket exists (a stale bus from a cycled session caused a false
#    traceback on the first proof attempt)
JLANG=$(read_lang $NEWJP)
JLANGU=$(read_lang_u $NEWJP)
BUS=$(read_bus $NEWJP)
BSOCK=$(bus_socket "$BUS")
if [ -z "$BSOCK" ] || [ ! -S "$BSOCK" ]; then
    # one re-read: the session may have cycled again just now
    P2=$(jarabe_pid)
    if [ -n "$P2" ] && [ "$P2" != "$NEWJP" ]; then
        NEWJP=$P2; JLANG=$(read_lang $NEWJP); JLANGU=$(read_lang_u $NEWJP)
        BUS=$(read_bus $NEWJP); BSOCK=$(bus_socket "$BUS")
    fi
fi
if [ -z "$BSOCK" ] || [ ! -S "$BSOCK" ]; then
    printf '%s\t%s\t%s\t\t\tno\t\t0\t0\t0\t0\tFAIL\tdbus-socket-missing\n' "$LOC" "$JLANG" "$JLANGU"
    echo "detail: bus socket missing after re-read (jarabe=$NEWJP bus=$BUS)" >&2
    exit 1
fi

# 6. let the session settle so the shell's own windows (hidden Journal) are in
#    xwaitwin's baseline, then start the watcher FIRST (it baselines, then waits
#    for a NEW non-launcher activity window), as olpc on :0.
sleep 20
rm -f $OUT-win.txt
setsid su olpc -s /bin/sh -c "DISPLAY=:0 python3 /home/olpc/n70/xwaitwin.py 90 > $OUT-win.txt 2>&1" </dev/null >/dev/null 2>&1 &
sleep 2

# 7. launch Calculate detached WITH the session's LANG/LANGUAGE + bus, output
#    kept (A-332 §4: a direct start may not write the usual log). The trailing
#    & inside the su command is what keeps su from blocking on the activity.
date +%s.%N > $WALL
su olpc -s /bin/sh -c "DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=$BUS LANG=$JLANG LANGUAGE=$JLANGU setsid sh -c 'exec sugar-activity3 $CALC_DIR > $OUT-calc.txt 2>&1' </dev/null >/dev/null 2>&1 &"

# 8. wait for the window; seconds = FOUND epoch - guest WALL at launch
WINRES="TIMEOUT"
i=0
while [ $i -lt 100 ]; do
    if [ -s $OUT-win.txt ]; then WINRES=$(cat $OUT-win.txt); break; fi
    sleep 1; i=$((i+1))
done
WALLT=$(cut -d. -f1 $WALL 2>/dev/null)
WIN=no; WINSEC=""; NOTE=""
case "$WINRES" in
FOUND\ *)
    FPOCH=$(echo "$WINRES" | awk '{print $2}')
    FBUN=$(echo "$WINRES" | awk '{print $4}')
    WINSEC=$(awk "BEGIN{printf \"%.1f\", $FPOCH - $WALLT}" 2>/dev/null)
    if [ "$FBUN" = "org.laptop.Calculate" ]; then
        WIN=yes
    else
        NOTE="wrong-window:$FBUN"; WINSEC=""
    fi
    ;;
esac
sleep 3   # let the activity settle before the log checks

# 9. Calculate's own environ (proves the SSH-locale trap is closed)
CPID=$(ps -eo pid,args | grep "[C]alculate.activity" | awk '{print $1}' | head -1)
CLANG=""; CLANGU=""
if [ -n "$CPID" ]; then
    CLANG=$(read_lang $CPID)
    CLANGU=$(read_lang_u $CPID)
fi

# 10. checks: tracebacks (Calculate output + shell.log since this start) and
#     "locale not supported"-class warnings; jarabe still alive? guest memory?
TBC=$(grep -c Traceback $OUT-calc.txt 2>/dev/null); TBC=${TBC:-0}
TBS=$(grep -c Traceback $LOGS/shell.log 2>/dev/null); TBS=${TBS:-0}
# "known" family (A-333 §2): the restart burst on this offline image — Telepathy
# connection errors from jarabe's buddy/neighborhood model (buddy.py, neighborhood.py,
# salut; GetInterfaces/SetProperties on Telepathy interfaces; DBusException or a
# RuntimeError wrapping one). Every session restart produces a few; they are NOT
# locale/activity failures and do not fail a row. Every OTHER traceback still does.
# NOTE: A-333 named buddy.py:151 + DBusException; the observed burst also includes
# buddy.py:181, neighborhood.py:225 and RuntimeError wrappers of the same DBus error —
# all the same offline-VM restart noise, so the family is matched as a whole (flagged
# in the report for the architect).
# A traceback counts as known only if its OWN block names one of them AND its own
# last line is a D-Bus error (A-334): a wrong format string in buddy.py, or a later
# log line that says "salut", must still fail the row. The rest goes to stderr.
TBKNOWN=$(tb_judge known $LOGS/shell.log); TBKNOWN=${TBKNOWN:-0}
WMF=$(grep -c "window manager did fail" $LOGS/shell.log 2>/dev/null); WMF=${WMF:-0}
WARN=$(cat $OUT-calc.txt $LOGS/shell.log 2>/dev/null | grep -ciE "locale not supported|cannot change locale"); WARN=${WARN:-0}
JAIVE=$(jarabe_pid); [ -n "$JAIVE" ] || TBS="jarabe-dead"
GAVAIL=$(free -k | awk '/Mem/{print $7}')

# 11. verdict (A-332 §4 + §5 gate): both LANGs equal the wanted one, window up,
#     no traceback in Calculate output, no shell.log traceback outside the
#     environmental family, no locale warning, locale exists in locale -a.
V=PASS
[ "$JLANG" = "$LOC.utf8" ] || V=FAIL
[ "$CLANG" = "$LOC.utf8" ] || V=FAIL
[ "$WIN" = yes ] || V=FAIL
[ "$TBC" = 0 ] || V=FAIL
[ "$JAIVE" ] || V=FAIL
[ "$WARN" = 0 ] || V=FAIL
if ! locale -a | grep -qix "$JLANG"; then
    V=FAIL
    [ -n "$NOTE" ] && NOTE="$NOTE;"
    NOTE="${NOTE}locale-not-in-locale-a"
fi
if [ "$TBS" != "jarabe-dead" ]; then
    TBLOCALE=$((TBS - TBKNOWN)); [ "$TBLOCALE" -gt 0 ] 2>/dev/null || TBLOCALE=0
    [ "$TBLOCALE" = 0 ] || V=FAIL
else
    TBLOCALE=$TBS
fi

# 12. the TSV row (script-written, A-332 §4 + A-333 §2: tb_known is its own column)
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$LOC" "$JLANG" "$JLANGU" "$CLANG" "$CLANGU" "$WIN" "$WINSEC" "$TBC" "$TBS" "$TBKNOWN" "$WMF" "$WARN" "$V" "$NOTE"
echo "detail: jarabe=$NEWJP jlang=$JLANG jlang=$JLANGU clang=$CLANG clangu=$CLANGU win=$WIN/$WINSEC tb=$TBC/$TBS(known $TBKNOWN) wm=$WMF warn=$WARN avail_kb=$GAVAIL note=$NOTE" >&2

tb_judge other $LOGS/shell.log >&2

# 13. cleanup: close Calculate (checks are already done)
[ -n "$CPID" ] && kill $CPID 2>/dev/null
for P in $(ps -eo pid,args | grep "[s]ugar-activity3" | awk '{print $1}'); do kill $P 2>/dev/null; done
exit 0
