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
T=$(mktemp -d)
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
conf "$T/good-ts xweetx" "$T/good desktop"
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

# --- N65: the zygote watcher ships executable and compiles ---
# The launcher's watcher block is guarded on /usr/bin/sugar-zygote-watch,
# which a Pi test run does not have, so the block is skipped here; this keeps
# the shipped file itself honest (a syntax error would silently kill the
# zygote's deferred start). The behavioural proof (deferred start, time to
# Home, hit/miss) is the N65 VM proof, not this harness.
W="$EXT/package/sugar-zygote/sugar-zygote-watch"
if [ -f "$W" ]; then
  check "sugar-zygote-watch is executable" "[ -x '$W' ]"
  if command -v python3 >/dev/null 2>&1; then
    cp "$W" "$T/watch-check.py"
    check "sugar-zygote-watch compiles" "python3 -m py_compile '$T/watch-check.py'"
  else
    echo "note: no python3 on PATH; compile check skipped"
  fi
else
  echo "note: sugar-zygote-watch not in tree; watcher checks skipped"
fi

rm -rf "$T"
[ $fail = 0 ] && echo PASS || echo FAIL
exit $fail