#!/bin/sh
# D112 install: put usb-net-watch on the bench XO-1 (.152) and start it.
#
# Run from the repo on the Pi (agent). Uses SSH pipes only -- dropbear on the XO
# has no scp (HERMES-START). Every file it replaces is kept beside it as .orig.
#
# PRECONDITIONS (this is a card change on .152, so the owner-lock rules apply):
#   1. Take the lock this session holds:   ssh root@192.168.3.152 /usr/sbin/xo-lock take hermes --ttl 900
#      (release when done:                 ssh root@192.168.3.152 /usr/sbin/xo-lock release hermes)
#   2. This script re-runs tools/owner-check.py and ABORTS if the owner is logged in.
#
# Usage:  sh tools/d112/install-d112.sh
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
WATCH_SRC="$REPO/tools/d112/usb-net-watch.sh"
XO=root@192.168.3.152
DST=/usr/local/sbin/usb-net-watch
INITD=/etc/init.d/S91usb-net-watch

say(){ printf '%s\n' "$*"; }
fail(){ printf 'INSTALL-FAIL: %s\n' "$*" >&2; exit 1; }

[ -f "$WATCH_SRC" ] || fail "missing $WATCH_SRC"
sh -n "$WATCH_SRC" || fail "watcher fails sh -n"

# --- 0. owner-check gate ----------------------------------------------------
say "== owner-check (abort if the owner is on the machine) =="
if [ -f "$REPO/tools/owner-check.py" ]; then
    oc=$(ssh -o ConnectTimeout=6 "$XO" python3 - < "$REPO/tools/owner-check.py" 2>&1); rc=$?
    say "$oc"
    [ "$rc" = "0" ] || fail "owner-check exit $rc -- NOT installing (see output above)"
else
    say "(tools/owner-check.py not found -- skipping; take the lock by hand)"
fi

# --- 1. copy the watcher (pipe; verify sha256 both ends) --------------------
say "== copy watcher to $DST (keep old as .orig) =="
ssh -o ConnectTimeout=6 "$XO" "mkdir -p /usr/local/sbin" || fail "mkdir /usr/local/sbin"
ssh -o ConnectTimeout=6 "$XO" "[ -f $DST ] && cp -p $DST $DST.orig || true"
ssh -o ConnectTimeout=6 "$XO" "cat > $DST" < "$WATCH_SRC" || fail "copy watcher"
ssh -o ConnectTimeout=6 "$XO" "chmod 755 $DST"
src_sha=$(sha256sum "$WATCH_SRC" | awk '{print $1}')
dst_sha=$(ssh -o ConnectTimeout=6 "$XO" "sha256sum $DST 2>/dev/null || sha256sum $DST" | awk '{print $1}')
[ "$src_sha" = "$dst_sha" ] || fail "sha256 mismatch src=$src_sha dst=$dst_sha"
say "   watcher sha256 ok ($src_sha)"

# --- 2. init.d hook (keep old as .orig) -------------------------------------
say "== init.d hook $INITD (keep old as .orig) =="
ssh -o ConnectTimeout=6 "$XO" "[ -f $INITD ] && cp -p $INITD $INITD.orig || true"
ssh -o ConnectTimeout=6 "$XO" "cat > $INITD" <<'INITEOF' || fail "copy init.d hook"
#!/bin/sh
# S91usb-net-watch -- D112: keep the bench XO-1's USB Ethernet up by itself.
# Source of truth: xweetx repo tools/d112/usb-net-watch.sh. Not for Wi-Fi.
DAEMON=/usr/local/sbin/usb-net-watch
PIDFILE=/run/usb-net-watch.pid
case "$1" in
  start)
    [ -x "$DAEMON" ] || exit 0
    if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
        echo "usb-net-watch already running (pid $(cat "$PIDFILE"))"; exit 0
    fi
    nohup "$DAEMON" --daemon >/dev/null 2>&1 &
    echo $! > "$PIDFILE"
    ;;
  stop)
    [ -f "$PIDFILE" ] && { kill "$(cat "$PIDFILE")" 2>/dev/null; rm -f "$PIDFILE"; }
    ;;
  *)
    echo "usage: $0 {start|stop}"; exit 1
    ;;
esac
INITEOF
ssh -o ConnectTimeout=6 "$XO" "chmod 755 $INITD"

# --- 3. start now + verify --------------------------------------------------
say "== start the daemon and verify =="
ssh -o ConnectTimeout=6 "$XO" "$INITD start" || fail "init.d start"
sleep 2
ssh -o ConnectTimeout=6 "$XO" "$DST --show" || fail "watcher --show after start"
say "== installed. It is dormant until the NIC had carrier and loses it for 60s. =="
say "   log on .152: /var/log/usb-net-watch.log   (also syslog, tag usb-net-watch)"
say "   remember to release the lock when you are done."