#!/bin/sh
# test-xweetx-session.sh [SHELL] -- exercise board/common/rootfs-overlay/usr/bin/xweetx-session
# with fake sessions (scripts that run for a while or fail at once), a fake home
# and a FAKE xset on PATH controlling when "X" answers. Exit 0 = PASS.
#
# D76 era (2026-12-20): the launcher no longer waits for the X SOCKET FILE --
# it waits until X ANSWERS a real client probe (`xset q`, per-probe watchdog).
# The fake xset stands in for the server: it exits 0 once $FAKEX_READY exists,
# else 1 (display down); the hang variant sleeps forever, which exercises the
# X_PROBE_TIMEOUT watchdog (a half-initialised X accepts but never replies).
# The socket-existence fallback branch (xset not installed) is NOT covered
# here: forcing it needs a stripped PATH; it is a one-line logged fallback.
#
# Run under both shells the target carries:
#   sh scripts/test-xweetx-session.sh
#   busybox ash scripts/test-xweetx-session.sh
set -u
SH=${1:-sh}
EXT=$(cd "$(dirname "$0")/.." && pwd)
X=$EXT/board/common/rootfs-overlay/usr/bin/xweetx-session
# One copy at a time: two would take each other's pretend Sugar for their own.
LOCK=/tmp/test-xweetx-session.lock
mkdir "$LOCK" 2>/dev/null || { echo "another copy is running (if not: rmdir $LOCK)"; exit 77; }
T=$(mktemp -d)
sw=
trap 'rmdir "$LOCK"; [ -z "$sw" ] || kill "$sw" 2>/dev/null' EXIT
trap 'exit 1' INT TERM
fail=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
mkdir -p "$T/home/.config/xweetx" "$T/x" "$T/fakebin"

# fake xset: ready iff $FAKEX_READY exists
printf '#!/bin/sh\n[ -f "$FAKEX_READY" ] && exit 0\nexit 1\n' > "$T/fakebin/xset"
chmod +x "$T/fakebin/xset"

# fake sessions: "good" runs 2 s and records itself; "good-ts" also records the
# start epoch (for the late-X ordering check); "bad" fails at once
printf '#!/bin/sh\necho "$1 ran" >> %s/ran\nsleep 2\n' "$T" > "$T/good"
printf '#!/bin/sh\necho "$1 ran $(date +%%s)" >> %s/ran\nsleep 2\n' "$T" > "$T/good-ts"
printf '#!/bin/sh\necho "$1 failed" >> %s/ran\nexit 3\n' "$T" > "$T/bad"
chmod +x "$T/good" "$T/good-ts" "$T/bad"
conf() {   # conf XWEETX_CMD DESKTOP_CMD [extra /etc/default lines]
  printf 'SESSION_xweetx="%s"\nSESSION_desktop="%s"\nFAIL_SECONDS=1\nX_WAIT=2\nXWEETX_DISPLAY=:0\n%s\n' "$1" "$2" "${3:-}" > "$T/default"
}
run() {   # run MAX_RUNS [down]: the launcher; X answers unless "down"
  rm -f "$T/ran"
  if [ "${2:-up}" = down ]; then rm -f "$T/x/READY"; else touch "$T/x/READY"; fi
  sed "s|/etc/default/xweetx-session|$T/default|g" "$X" > "$T/launcher"
  PATH="$T/fakebin:$PATH" FAKEX_READY="$T/x/READY" XWEETX_TEST_RUNAS=env \
    XWEETX_TEST_HOME=$T/home XWEETX_TEST_XSOCK_DIR=$T/x XWEETX_TEST_MAX_RUNS=$1 \
    $SH "$T/launcher" > "$T/out" 2>&1
}

conf "$T/good xweetx" "$T/good desktop"; rm -f "$T/home/.config/xweetx/session"
run 1
check "no choice file: the xweetx session"         '[ "$(cat "$T/ran")" = "xweetx ran" ]'
echo desktop > "$T/home/.config/xweetx/session"; run 1
check "choice desktop: the desktop session"        '[ "$(cat "$T/ran")" = "desktop ran" ]'
echo nonsense > "$T/home/.config/xweetx/session"; run 1
check "unknown choice: the default"                '[ "$(cat "$T/ran")" = "xweetx ran" ]'

printf '#!/bin/sh\necho "$LANG" > %s/ran\nsleep 2\n' "$T" > "$T/tell-lang"; chmod +x "$T/tell-lang"
conf "$T/tell-lang" "$T/good desktop"; echo LANG=es_UY.utf8 > "$T/language"; export XWEETX_TEST_LANGFILE="$T/language"; run 1
check "the laptop's own language reaches the session" '[ "$(cat "$T/ran")" = "es_UY.utf8" ]'
unset XWEETX_TEST_LANGFILE

# switching: the session writes the other choice, ends; the next run must be the other one
printf '#!/bin/sh\necho "$1 ran" >> %s/ran\necho desktop > %s/home/.config/xweetx/session\nsleep 2\n' "$T" "$T" > "$T/switcher"
chmod +x "$T/switcher"; conf "$T/switcher xweetx" "$T/good desktop"; echo xweetx > "$T/home/.config/xweetx/session"
run 2
check "switch: xweetx writes desktop, desktop follows" '[ "$(tr "\n" " " < "$T/ran")" = "xweetx ran desktop ran " ]'

conf "$T/bad xweetx" "$T/good desktop"; echo xweetx > "$T/home/.config/xweetx/session"; run 1
check "xweetx fails fast: fallback to desktop"     '[ "$(tr "\n" " " < "$T/ran")" = "xweetx failed desktop ran " ] && grep -q "falling back to the desktop" "$T/out"'
conf "$T/bad xweetx" "$T/bad desktop"; run 0
check "both fail: gives up after 3 rounds"         'grep -q "giving up" "$T/out" && [ "$(grep -c failed "$T/ran")" = 6 ]'
conf "$T/good xweetx" "/nonexistent/e16"; echo desktop > "$T/home/.config/xweetx/session"; run 1
check "desktop not installed: xweetx instead"      '[ "$(cat "$T/ran")" = "xweetx ran" ] && grep -q "desktop session not installed" "$T/out"'

# --- D76: the X-answer wait ---
# (the earlier tests leave the choice file at "desktop"; pin it back)
echo xweetx > "$T/home/.config/xweetx/session"
# 1) X answers LATE: the fake xset refuses until $T/x/READY appears ~1.5 s in;
#    the launcher must hold the session until then and log the wait.
rm -f "$T/x/READY" "$T/ran"
( sleep 1.5; date +%s > "$T/touched"; touch "$T/x/READY" ) &
toucher=$!
conf "$T/good-ts xweetx" "$T/good desktop" "X_WAIT=10"
sed "s|/etc/default/xweetx-session|$T/default|g" "$X" > "$T/launcher"
PATH="$T/fakebin:$PATH" FAKEX_READY="$T/x/READY" XWEETX_TEST_RUNAS=env \
  XWEETX_TEST_HOME=$T/home XWEETX_TEST_XSOCK_DIR=$T/x XWEETX_TEST_MAX_RUNS=1 \
  $SH "$T/launcher" > "$T/out" 2>&1
wait $toucher
check "X late: session starts only after X answers, wait logged" \
  '[ -f "$T/ran" ] && grep -q "answered on :0 after" "$T/out" && [ "$(cut -d" " -f3 "$T/ran")" -ge "$(cat "$T/touched")" ]'

# 2) X NEVER answers: after X_WAIT the launcher logs it and CARRIES ON (session
#    attempted anyway -- the session loop has its own fail-fast handling).
conf "$T/good xweetx" "$T/good desktop"
run 1 down
check "X never answers: carry-on after X_WAIT, session attempted" \
  '[ -f "$T/ran" ] && grep -q "did not answer on :0 within 2s" "$T/out" && grep -q "starting the session anyway" "$T/out"'

# 3) Half-initialised X: the probe HANGS; the per-probe watchdog
#    (X_PROBE_TIMEOUT=1) plus the X_WAIT=2 deadline must keep the launcher from
#    hanging. Without the watchdog this run never finishes; with it, ~4-5 s.
printf '#!/bin/sh\nsleep 300\n' > "$T/fakebin/xset"
conf "$T/good xweetx" "$T/good desktop" "X_PROBE_TIMEOUT=1"
t_start=$(date +%s)
run 1
t_end=$(date +%s)
check "hung probe: watchdog + deadline keep the launcher moving (<8 s)" \
  '[ $((t_end - t_start)) -lt 8 ] && grep -q "did not answer on :0" "$T/out"'
# restore the marker-controlled fake (the test may be sourced/extended)
printf '#!/bin/sh\n[ -f "$FAKEX_READY" ] && exit 0\nexit 1\n' > "$T/fakebin/xset"
chmod +x "$T/fakebin/xset"

# --- N65: the zygote starts after Home, once per Sugar session, with jarabe's environment ---
# a fake /proc/stat: busy, then waiting for the card (which must not count as quiet), then idle
stat_writer() { # BUSY_S CARD_S
  k=0; b=0; w=0; i=0
  while [ -d "$T" ]; do
    if [ $k -lt $(($1 * 5)) ]; then b=$((b + 20)); elif [ $k -lt $((($1 + $2) * 5)) ]; then w=$((w + 20)); else i=$((i + 20)); fi
    echo "cpu $b 0 0 $i $w 0 0 0 0 0" > "$T/stat.new" && mv "$T/stat.new" "$T/stat"
    k=$((k + 1)); sleep 0.2
  done
}
W="$EXT/package/sugar-zygote/sugar-zygote-watch"
check "sugar-zygote-watch is executable" "[ -x '$W' ]"
printf '#!/bin/sh\n{ echo "pid=$$ LANG=$LANG SECRET=${SECRET:-none} nice=$(nice)"; cut -d. -f1 /proc/uptime; } >> %s/zy\nwhile [ -e "$0" ]; do sleep 1; done\n' "$T" > "$T/zygote-fake"
printf '#!/bin/sh\nsleep "$2"\n' > "$T/jarabe.main"
printf '#!/bin/sh\nexport LANG="es_AR.utf8" SECRET=1\n%s x "$1"\n' "$T/jarabe.main" > "$T/sugar-fake"
printf '#!/bin/sh\nexport SUGAR_ZYGOTE_SPELL=1 SUGAR_ZYGOTE_STARTER=%s SUGAR_ZYGOTE_STAT=%s SUGAR_ZYGOTE_LIMIT=${LIM:-60}\nexec %s %s\n' \
  "$T/zygote-fake" "$T/stat" "$SH" "$W" > "$T/zygote-watch"
chmod +x "$T/zygote-fake" "$T/jarabe.main" "$T/sugar-fake" "$T/zygote-watch"
export XWEETX_TEST_ZWATCH="$T/zygote-watch"
echo xweetx > "$T/home/.config/xweetx/session"; rm -f "$T/home/.sugar-zygote.log"
stat_writer 2 3 & sw=$!
sleep 0.3; t_start=$(cut -d. -f1 /proc/uptime)
conf "$T/sugar-fake 9" "$T/good desktop"; run 1
check "zygote: starts only after busy and card-waiting are over (>=5 s)" '[ "$(sed -n 2p "$T/zy")" -ge $((t_start + 5)) ]'
check "zygote: jarabe's language, nothing else of its environment, normal priority" 'grep -q "LANG=es_AR.utf8 SECRET=none nice=$(nice)" "$T/zy"'
zp=$(sed -n "1s/pid=\([0-9]*\).*/\1/p" "$T/zy")
check "zygote: the watcher became the zygote, nothing left behind" '[ -n "$zp" ] && kill -0 $zp && grep -q zygote-fake /proc/$zp/cmdline && [ "$(grep -c "watch uptime=.*jarabe-up" "$T/home/.sugar-zygote.log")" = 1 ]'
kill "$zp" 2>/dev/null
rm -f "$T/zy"; conf "$T/sugar-fake 5" "$T/good desktop"; run 2
check "zygote: a new one for each session, the old one ended" '[ "$(grep -c pid= "$T/zy")" = 2 ] && ! kill -0 "$(sed -n "1s/pid=\([0-9]*\).*/\1/p" "$T/zy")" 2>/dev/null'
kill "$(sed -n "3s/pid=\([0-9]*\).*/\1/p" "$T/zy")" 2>/dev/null
kill $sw; wait $sw 2>/dev/null
rm -f "$T/zy"; stat_writer 99 0 & sw=$!
sleep 0.3; LIM=3; export LIM; conf "$T/sugar-fake 7" "$T/good desktop"; run 1
check "zygote: never quiet: starts at the time limit" 'grep -q "starting anyway" "$T/home/.sugar-zygote.log" && [ -s "$T/zy" ]'
kill "$(sed -n "1s/pid=\([0-9]*\).*/\1/p" "$T/zy")" 2>/dev/null
rm -f "$T/zy"; LIM=60; conf "$T/sugar-fake 3" "$T/good desktop"; run 1; sleep 2
check "zygote: the session ends first: no zygote" '[ ! -e "$T/zy" ] && grep -q "jarabe-gone" "$T/home/.sugar-zygote.log"'
kill $sw 2>/dev/null; wait $sw 2>/dev/null; sw=

# --- K67: the X server is protected when memory runs out, and comes back if it was stopped ---
mkdir -p "$T/proc/41"; echo 41 > "$T/xorg.pid"
printf '#!/bin/sh\necho "$1" >> %s/xinit.log\nmkdir -p %s/proc/42; echo 42 > %s/xorg.pid\n' "$T" "$T" "$T" > "$T/S40xorg"
chmod +x "$T/S40xorg"
unset XWEETX_TEST_ZWATCH
export XWEETX_TEST_XPIDFILE="$T/xorg.pid" XWEETX_TEST_XINIT="$T/S40xorg" XWEETX_TEST_XPROC="$T/proc"
conf "$T/good xweetx" "$T/good desktop"; run 1
check "X alive: protected, not restarted" '[ "$(cat "$T/proc/41/oom_score_adj")" = -500 ] && [ ! -e "$T/xinit.log" ]'
printf '#!/bin/sh\necho "$1 ran" >> %s/ran\nrm -rf %s/proc/41\nsleep 2\n' "$T" "$T" > "$T/x-dies"; chmod +x "$T/x-dies"
conf "$T/x-dies xweetx" "$T/good desktop"; run 2
check "X stopped during a session: started again once, protected, and the session is back" \
  '[ "$(cat "$T/xinit.log")" = restart ] && [ "$(cat "$T/proc/42/oom_score_adj")" = -500 ] && [ "$(grep -c "xweetx ran" "$T/ran")" = 2 ]'
rm -f "$T/xorg.pid" "$T/xinit.log"; conf "$T/good xweetx" "$T/good desktop"; run 1
check "no X of ours: left alone" '[ ! -e "$T/xinit.log" ] && ! grep -q "X server" "$T/out"'

# --- N76: a window manager that outlived its Sugar goes before the next session starts; others stay ---
# ("metacity" here is a copy of the shell that only waits: its process has the right name)
cp /bin/sh "$T/metacity"
DISPLAY=:0 "$T/metacity" -c 'while :; do sleep 1; done' & wm_ours=$!
DISPLAY=:78 "$T/metacity" -c 'while :; do sleep 1; done' & wm_other=$!
sleep 0.3
conf "$T/good xweetx" "$T/good desktop"; run 1
check "window manager: a leftover is ended, another screen's is not" \
  '! kill -0 $wm_ours 2>/dev/null && kill -0 $wm_other 2>/dev/null && [ "$(grep -c "left over" "$T/out")" = 1 ]'
kill $wm_ours $wm_other 2>/dev/null

rm -rf "$T"
[ $fail = 0 ] && echo PASS || echo FAIL
exit $fail