#!/bin/sh
# test-xweetx-session.sh [SHELL] -- exercise board/common/rootfs-overlay/usr/bin/xweetx-session with fake sessions
# (scripts that run for a while or fail at once), a fake home and a fake X socket. Exit 0 = PASS.
set -u
SH=${1:-sh}
EXT=$(cd "$(dirname "$0")/.." && pwd)
X=$EXT/board/common/rootfs-overlay/usr/bin/xweetx-session
T=$(mktemp -d)
fail=0
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
mkdir -p "$T/home/.config/xweetx" "$T/x"
python3 -c "import socket,sys; s=socket.socket(socket.AF_UNIX); s.bind(sys.argv[1])" "$T/x/X0"   # a socket file
# fake sessions: "good" runs 2 s and records itself; "bad" fails at once
printf '#!/bin/sh\necho "$1 ran" >> %s/ran\nsleep 2\n' "$T" > "$T/good"; printf '#!/bin/sh\necho "$1 failed" >> %s/ran\nexit 3\n' "$T" > "$T/bad"
chmod +x "$T/good" "$T/bad"
conf() {   # conf XWEETX_CMD DESKTOP_CMD
  printf 'SESSION_xweetx="%s"\nSESSION_desktop="%s"\nFAIL_SECONDS=1\nX_WAIT=2\nXWEETX_DISPLAY=:0\n' "$1" "$2" > "$T/default"
}
run() {   # run MAX_RUNS: the launcher with this test's settings
  rm -f "$T/ran"
  sed "s|/etc/default/xweetx-session|$T/default|g" "$X" > "$T/launcher"
  XWEETX_TEST_RUNAS=env XWEETX_TEST_HOME=$T/home XWEETX_TEST_XSOCK_DIR=$T/x XWEETX_TEST_MAX_RUNS=$1 \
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
rm -f "$T/x/X0"; conf "$T/good xweetx" "$T/good desktop"; run 1
check "no X server: no session, a clear message"   '[ ! -e "$T/ran" ] && grep -q "no X server on :0" "$T/out"'

rm -rf "$T"
[ $fail = 0 ] && echo PASS || echo FAIL
exit $fail
