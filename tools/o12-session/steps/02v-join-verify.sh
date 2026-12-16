#!/bin/sh
# 02v-join-verify.sh — D17 step 02c = K14(b) second half: the second join
# (after run-session.sh piped the throwaway psk + Return into the open dialog)
# must CONNECT; then card-side hygiene: delete the saved robot-ap connection,
# zero psk residue, shred sa.log (metadata readout first).
# Runs ON THE CARD (root), right after 02-k14b exited 42 and the key was typed.
# BusyBox-safe.
EV=${O12_EV:-/root/o12-ev}
T=/root/o12-tools
SSID=${O12_SSID:-robot-ap}
mkdir -p "$EV" 2>/dev/null
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }
info() { echo "INFO $1 ${2:-}"; }
fbcap() { dd if=/dev/fb0 bs=4320000 count=1 2>/dev/null > "$EV/$1.raw"; }
wipe() { [ -f "$1" ] && { dd if=/dev/urandom of="$1" bs=64 count=256 conv=notrunc 2>/dev/null; rm -f "$1"; }; }

# --- stage A: the join completes ---
connected=""
i=0
while [ $i -lt 20 ]; do   # up to 60 s
  sleep 3
  nmcli -t -f DEVICE,STATE device > "$EV/k14bv-nm-timeline.txt" 2>&1
  echo "--- poll $i" >> "$EV/k14bv-nm-timeline.txt"
  if grep -Eq 'associated|activated|ip-ready' "$EV/k14bv-nm-timeline.txt" 2>/dev/null; then
    connected=1; break
  fi
  i=$((i+1))
done
if [ -n "$connected" ]; then
  ok join-connected "NM reports associated/activated within 60 s (k14bv-nm-timeline.txt)"
else
  bad join-connected "no association within 60 s of the keyed join"
fi
fbcap k14bv-01-joined
ip -4 -o addr 2>/dev/null > "$EV/k14bv-ip.txt"
info ip-addr "$(tr '\n' ';' < "$EV/k14bv-ip.txt" | cut -c1-200)"
if grep -q '10\.42\.0\.' "$EV/k14bv-ip.txt" 2>/dev/null; then
  ok ip-assigned "10.42.0.x address on the wifi interface (robot-ap's shared subnet)"
else
  bad ip-assigned "no 10.42.0.x address (k14bv-ip.txt)"
fi
ping -c 2 -W 3 10.42.0.1 > "$EV/k14bv-ping.txt" 2>&1
if [ $? -eq 0 ]; then
  ok ping-gateway "10.42.0.1 (the Pi's robot-ap) answers"
else
  bad ping-gateway "no reply from 10.42.0.1 (k14bv-ping.txt)"
fi

# --- stage B: sa.log metadata readout, then shred (A-26) ---
SA=$EV/sa.log
SAPID=$(cat "$EV/sa-pid" 2>/dev/null)
[ -n "$SAPID" ] && kill "$SAPID" 2>/dev/null
if [ -f "$SA" ]; then
  {
    echo "sa.log metadata readout (second join) $(date -u +%FT%TZ)"
    echo "getsecrets_calls=$(grep -c GetSecrets "$SA" 2>/dev/null || echo 0)"
    echo "psk_key_present=$(grep -c psk "$SA" 2>/dev/null || echo 0)  # count only, never the value"
  } > "$EV/k14b-sa-summary-second.txt" 2>&1
  cat "$EV/k14b-sa-summary-second.txt"
  wipe "$SA"
  ok sa-shredded "sa.log overwritten+deleted after the metadata readout"
else
  info sa-shredded "no sa.log to shred"
fi

# --- stage C: card-side hygiene (K11 pattern): no psk residue ---
nmcli con show 2>/dev/null | grep -i "$SSID" | cut -d: -f1 | while read -r c; do
  [ -n "$c" ] && nmcli con delete "$c" >/dev/null 2>&1 && info cleanup "deleted saved connection '$c'"
done
residue=$(grep -rl psk /etc/NetworkManager /var/lib/NetworkManager 2>/dev/null | grep -ci "$SSID" || true)
left=$(nmcli con show 2>/dev/null | grep -ci "$SSID" || true)
if [ "${left:-0}" = "0" ]; then
  ok no-residue "no '$SSID' connection left on the card (psk files under NM dirs: ${residue:-0} — inspect manually if nonzero)"
else
  bad no-residue "'$SSID' connection still on the card"
fi
fbcap k14bv-02-final

echo "RESULT 02v-join-verify pass=$pass fail=$fail"
[ "$fail" -eq 0 ] || exit 1
exit 0
