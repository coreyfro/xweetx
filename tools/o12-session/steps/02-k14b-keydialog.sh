#!/bin/sh
# 02-k14b-keydialog.sh — D17 step 02a = K14(b) first half: the Key Dialog
# self-close test (sugar3 0007: the agent gives up at ~110 s, answers
# UserCanceled, closes the dialog) + the join failing cleanly, then the SECOND
# join opened and left waiting for the key.
#
# REQUIRES (Pi side, before this runs): tools/robot-ap-up.sh — throwaway AP
# "robot-ap" up on the Pi's wlan0 (A-19/A-26 rules; psk lives ONLY in
# /root/.o12-robotap-psk on the Pi, mode 600). The psk is NEVER stored on the
# card; run-session.sh pipes it into xo-xtest's stdin mode at the WAIT-FOR-KEY
# pause (this script exits 42 there).
#
# Runs ON THE CARD (root): ssh root@192.168.3.152 'sh -s' < 02-k14b-keydialog.sh
# sa.log discipline (A-26): the SecretAgent capture may carry the passphrase;
# it is written 600, read out as metadata ONLY (counts + value lengths, never
# values), then overwritten+deleted here at the end of the FIRST-join half.
# BusyBox-safe. Depends on: step 00 PASS, tools synced, session up.
EV=${O12_EV:-/root/o12-ev}
T=/root/o12-tools
SSID=${O12_SSID:-robot-ap}
mkdir -p "$EV" 2>/dev/null
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }
info() { echo "INFO $1 ${2:-}"; }
fbcap() { dd if=/dev/fb0 bs=4320000 count=1 2>/dev/null > "$EV/$1.raw"; }
as_olpc() { su olpc -c "set -a; . $EV/session.env; set +a; $1"; }
wipe() { [ -f "$1" ] && { dd if=/dev/urandom of="$1" bs=64 count=64 conv=notrunc 2>/dev/null; rm -f "$1"; }; }

# --- stage A: session env + clean slate ---
if ! python3 "$T/session_env.py" "$EV/session.env" > "$EV/k14b-session.txt" 2>&1; then
  bad session-env "no live Sugar session"; echo "RESULT 02-k14b pass=$pass fail=$fail"; exit 1
fi
nmcli con show 2>/dev/null | grep -i "$SSID" | cut -d: -f1 | while read -r c; do
  [ -n "$c" ] && nmcli con delete "$c" >/dev/null 2>&1 && info cleanup "deleted stale connection '$c'"
done
nmcli -t -f DEVICE,STATE device > "$EV/k14b-nm-before.txt" 2>&1
info nm-before "$(tr '\n' ';' < "$EV/k14b-nm-before.txt")"
fbcap k14b-00-before

# --- stage B: SecretAgent capture (metadata-only readout later) ---
SA=$EV/sa.log
( umask 077; dbus-monitor --system "interface='org.freedesktop.NetworkManager.SecretAgent'" > "$SA" 2>&1 ) &
SAPID=$!
sleep 1
info sa-capture "dbus-monitor pid=$SAPID -> $SA (600; never leaves the card except shredded metadata)"

# --- stage C: open Neighborhood, click the SSID, reach the dialog ---
w0=$(as_olpc "python3 $T/win_count.py" 2>/dev/null | grep '^COUNT' | awk '{print $2}')
info win-baseline "$w0"
nh=$(as_olpc "python3 $T/find_node.py Neighborhood" 2>/dev/null)
echo "$nh" > "$EV/k14b-find-neighborhood.txt"
# A-95: F1 = Neighborhood/zoom_mesh via jarabe's globally-grabbed keyhandler
# (verified live: the mesh view with device icons opens; there is no toolbar
# button and no AT-SPI 'Neighborhood' node to click). F3 first normalises
# from whatever view we're in (F1 may toggle).
as_olpc "python3 $T/xo-xtest.py key F3" >/dev/null 2>&1
sleep 1
as_olpc "python3 $T/xo-xtest.py key F1" > "$EV/k14b-nh-click.txt" 2>&1
sleep 3
info neighborhood "F3+F1 sent; mesh view expected (fb k14b-01-neighborhood below)"
fbcap k14b-01-neighborhood
sh=$(as_olpc "python3 $T/find_node.py $SSID" 2>/dev/null)
echo "$sh" > "$EV/k14b-find-ssid.txt"
shhit=$(echo "$sh" | grep '^HIT' | head -1)
if [ -z "$shhit" ]; then
  bad find-ssid "no node named ~'$SSID' in Neighborhood (is robot-ap up? k14b-find-ssid.txt)"
  fbcap k14b-err-nossid
  kill $SAPID 2>/dev/null; wipe "$SA"
  echo "RESULT 02-k14b pass=$pass fail=$fail"; exit 1
fi
set -- $shhit
as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) 1 120 --dclick" > "$EV/k14b-ssid-click.txt" 2>&1
sleep 2
ch=$(as_olpc "python3 $T/find_node.py Connect" 2>/dev/null)
echo "$ch" > "$EV/k14b-find-connect.txt"
chit=$(echo "$ch" | grep '^HIT' | head -1)
if [ -n "$chit" ]; then
  set -- $chit
  as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) 1 150" > "$EV/k14b-connect-click.txt" 2>&1
fi
info connect-click "${chit:-none-found (SSID click may have started the connect itself)}"

# --- stage D: wait for the Key Dialog window (count > baseline) ---
tdialog=""; i=0
while [ $i -lt 12 ]; do
  sleep 3
  n=$(as_olpc "python3 $T/win_count.py" 2>/dev/null | grep '^COUNT' | awk '{print $2}')
  if [ -n "$n" ] && [ "$n" -gt "$w0" ] 2>/dev/null; then
    tdialog=$(date +%s); break
  fi
  i=$((i+1))
done
if [ -n "$tdialog" ]; then
  ok dialog-shown "window count rose above baseline ($w0 -> ${n:-?}) after the connect stage"
else
  bad dialog-shown "no new window within ~30 s of the connect stage"
fi
fbcap k14b-02-dialog

# --- stage E: hands off — the dialog must close ITSELF (~110 s, 0007) ---
tclose=""; elapsed=""
: > "$EV/k14b-nm-timeline.txt"
i=0
while [ $i -lt 44 ]; do   # 44 x 5 s = 220 s ceiling
  sleep 5
  el=$(( $(date +%s) - tdialog ))
  nmcli -t -f DEVICE,STATE device >> "$EV/k14b-nm-timeline.txt" 2>&1
  echo "--- t=${el}s" >> "$EV/k14b-nm-timeline.txt"
  n=$(as_olpc "python3 $T/win_count.py" 2>/dev/null | grep '^COUNT' | awk '{print $2}')
  if [ -n "$n" ] && [ "$n" -le "$w0" ] 2>/dev/null; then
    tclose=$(date +%s); elapsed=$(( tclose - tdialog )); break
  fi
  [ $((i % 4)) -eq 0 ] && fbcap "k14b-wait-${el}s"
  i=$((i+1))
done
if [ -n "$elapsed" ]; then
  if [ "$elapsed" -ge 90 ] && [ "$elapsed" -le 160 ]; then
    ok self-close "dialog closed by itself after ${elapsed}s (0007 fires at 110 s; accept 90-160)"
  else
    bad self-close "dialog closed after ${elapsed}s — outside the 90-160 s window around 110 s"
  fi
else
  bad self-close "dialog still present after 220 s — 0007 did NOT fire (this is the K11 failure mode)"
  fbcap k14b-err-noautoclose
fi

# --- stage F: the join failed cleanly ---
nmcli -t -f DEVICE,STATE device > "$EV/k14b-nm-after-fail.txt" 2>&1
if [ "$(grep -Ec 'associated|activated' "$EV/k14b-nm-after-fail.txt" 2>/dev/null || echo 0)" = "0" ]; then
  ok clean-fail "no device left associated/activated after the abandoned join"
else
  bad clean-fail "a device is still associated/activated after the abandoned join (k14b-nm-after-fail.txt)"
fi
# sa.log metadata readout (NEVER the values): counts + psk presence/length only
{
  echo "sa.log metadata readout $(date -u +%FT%TZ)"
  echo "getsecrets_calls=$(grep -c GetSecrets "$SA" 2>/dev/null || echo 0)"
  echo "reply_methods=$(grep -c 'Reply' "$SA" 2>/dev/null || echo 0)"
  echo "error_methods=$(grep -c 'Error' "$SA" 2>/dev/null || echo 0)"
  echo "psk_mentions=$(grep -c psk "$SA" 2>/dev/null || echo 0)"
} > "$EV/k14b-sa-summary-first.txt" 2>&1
cat "$EV/k14b-sa-summary-first.txt"
kill $SAPID 2>/dev/null
wipe "$SA"   # A-26: shred after readout (the second-join capture restarts below)

# --- stage G: second join — open the dialog, then WAIT FOR THE KEY ---
nmcli con show 2>/dev/null | grep -i "$SSID" | cut -d: -f1 | while read -r c; do
  [ -n "$c" ] && nmcli con delete "$c" >/dev/null 2>&1
done
w1=$(as_olpc "python3 $T/win_count.py" 2>/dev/null | grep '^COUNT' | awk '{print $2}')
# A-95: same F3+F1 route as stage C
as_olpc "python3 $T/xo-xtest.py key F3" >/dev/null 2>&1
sleep 1
as_olpc "python3 $T/xo-xtest.py key F1" >/dev/null 2>&1
sleep 3
sh=$(as_olpc "python3 $T/find_node.py $SSID" 2>/dev/null)
shhit=$(echo "$sh" | grep '^HIT' | head -1)
if [ -z "$shhit" ]; then
  bad second-join-open "SSID node not found for the second join"
  echo "RESULT 02-k14b pass=$pass fail=$fail"; exit 1
fi
set -- $shhit
as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) 1 120 --dclick" >/dev/null 2>&1
sleep 2
ch=$(as_olpc "python3 $T/find_node.py Connect" 2>/dev/null)
chit=$(echo "$ch" | grep '^HIT' | head -1)
[ -n "$chit" ] && { set -- $chit; as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) 1 150" >/dev/null 2>&1; }
i=0; d2=""
while [ $i -lt 12 ]; do
  sleep 3
  n=$(as_olpc "python3 $T/win_count.py" 2>/dev/null | grep '^COUNT' | awk '{print $2}')
  [ -n "$n" ] && [ "$n" -gt "$w1" ] 2>/dev/null && { d2=1; break; }
  i=$((i+1))
done
if [ -z "$d2" ]; then
  bad second-join-open "no dialog window for the second join"
  fbcap k14b-err-secondjoin
else
  ok second-join-open "Key Dialog open again; key field expected focused"
fi
fbcap k14b-03-second-join

# Restart the SecretAgent capture for the second join (keyed reply happens now)
( umask 077; dbus-monitor --system "interface='org.freedesktop.NetworkManager.SecretAgent'" > "$SA" 2>&1 ) &
echo $! > "$EV/sa-pid"
info sa-capture-2 "second capture running (pid file $EV/sa-pid); 02v reads metadata then shreds"

echo "WAIT-FOR-KEY: the Pi now pipes the throwaway psk into xo-xtest type - plus key Return (see run-session.sh), then runs 02v-join-verify.sh"
echo "RESULT 02-k14b pass=$pass fail=$fail"
exit 42
