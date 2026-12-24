#!/bin/sh
# 05-k16-timed-launches.sh — D17 step 05 = K16: are "launches need 2 attempts"
# and the 10-25 s slow launches real for a person, or harness artefacts? One
# clean human-style launch per activity from the View (double-click the icon,
# NO Journal), timed click -> activity window (py/k16_launch_one.py).
#
# The nine v0.1 activities (sugar-v02chat.fragment): Calculate, Chat, Maze,
# Memorize, Paint, TurtleBlocks (turtleart installs under this name, D11 F6),
# Terminal, Read, Write. A name the View does not carry is recorded
# NOTFOUND (data for the architect, not a crash). Between launches the previous
# activity is stopped (Stop button, sl_stop.py fallback) so each launch starts
# from the View.
#
# Runs ON THE CARD (root). BusyBox-safe. Depends on: step 00 PASS, tools synced.
EV=${O12_EV:-/root/o12-ev}
T=/root/o12-tools
mkdir -p "$EV" 2>/dev/null
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }
info() { echo "INFO $1 ${2:-}"; }
fbcap() { dd if=/dev/fb0 bs=4320000 count=1 2>/dev/null > "$EV/$1.raw"; }
as_olpc() { su olpc -c "set -a; . $EV/session.env; set +a; $1"; }

if ! python3 "$T/session_env.py" "$EV/session.env" > "$EV/k16-session.txt" 2>&1; then
  bad session-env "no live Sugar session"; echo "RESULT 05-k16 pass=$pass fail=$fail"; exit 1
fi

# name -> bundle map from the installed activity.info files (evidence + the
# window-match cross-check; launches themselves are name-driven)
# NOTE: this card family ships activities under /usr/share/sugar/activities
{
  for d in /usr/share/sugar/activities/*.activity /usr/share/activities/*.activity; do
    [ -d "$d" ] || continue
    echo "== $(basename "$d")"
    grep -E '^(Name|ACTIVITY_ID|Bundle|XO|Website)=' "$d/activity.info" 2>/dev/null | head -6
  done
} > "$EV/k16-activity-map.txt" 2>&1
info activity-map "$(ls /usr/share/sugar/activities/ /usr/share/activities/ 2>/dev/null | tr '\n' ' ')"

CSV=$EV/k16-results.csv
echo "name,click_epoch,window_epoch,elapsed_s,bundle,aid" > "$CSV"

stop_open() {
  # stop whatever activity window is open so the next launch starts from the View
  # A-93: the old "org.laptop" needle also matched the ALWAYS-open Journal
  # window (bundle=org.laptop.JournalActivity), so this never saw "clean"
  # (run 8: stop-fallback on all nine launches). Count only real activity
  # windows: WIN lines whose bundle is not the Journal's.
  wins() { as_olpc "python3 $T/win_count.py org.laptop" 2>/dev/null | grep '^WIN' | grep -v 'bundle=org\.laptop\.JournalActivity'; }
  n=$(wins | grep -c '^WIN')
  [ -z "$n" ] && return 0
  [ "$n" = "0" ] && return 0
  # first attempt: the frame's Stop button (user-realistic path).
  # A-93: DOUBLE-click — a single XTEST click on Stop was a proven no-op
  # (run 8 fb + manual repro: single click left the window up, --dclick
  # closed it, COUNT 2->1).
  st=$(as_olpc "python3 $T/find_node.py Stop" 2>/dev/null | grep '^HIT' | head -1)
  if [ -n "$st" ]; then
    set -- $st
    as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) 1 150 --dclick" >/dev/null 2>&1
  fi
  i=0
  while [ $i -lt 8 ]; do
    sleep 3
    n2=$(wins | grep -c '^WIN')
    [ "$n2" = "0" ] && return 0
    i=$((i+1))
  done
  # second attempt (A-93: the toolbar Stop click can silently no-op — run 8
  # fb evidence): WM_DELETE_WINDOW per open window via sl_stop.py, the
  # Journal-saving close path Sugar uses internally.
  info stop-fallback "Stop click did not clear the window(s); sending WM_DELETE per window"
  wins | while read -r _wline; do
    b=$(echo "$_wline" | sed -n 's/.*bundle=\([^ ]*\).*/\1/p')
    [ -n "$b" ] && as_olpc "python3 $T/sl_stop.py $b 10" >> "$EV/k16-stop.txt" 2>&1
  done
  i=0
  while [ $i -lt 8 ]; do
    sleep 3
    n3=$(wins | grep -c '^WIN')
    [ "$n3" = "0" ] && return 0
    i=$((i+1))
  done
  info stop-stuck "activity window(s) STILL up after both stop paths; leaving them (next launch records what happens)"
}

for NAME in Calculate Chat Maze Memorize Paint TurtleBlocks Terminal Read Write; do
  stop_open
  sleep 2
  # Favorites-ring icons are UNNAMED in AT-SPI on this image family (A-92);
  # List view rows are named. One toggle click, then the row double-click.
  as_olpc "python3 $T/ensure_list_view.py $NAME 20" >> "$EV/k16-listview.log" 2>&1
  line=$(as_olpc "python3 $T/k16_launch_one.py $NAME 150" 2>>"$EV/k16-launch-one.err")
  echo "$line" >> "$EV/k16-launch-one.log"
  fbcap "k16-after-$NAME"
  case "$line" in
    # failure shapes FIRST: K16,NAME,,,,CODE is 6 fields; success is 7
    # (the old 5-comma success pattern swallowed ,,,,NOTFOUND as a PASS)
    K16,$NAME,,,,TIMEOUT)
      bad "launch-$NAME" "no activity window within 150 s of the click (TIMEOUT — a real 'needs a second attempt' data point)"
      echo "$NAME,,,,,TIMEOUT" >> "$CSV"
      ;;
    K16,$NAME,,,,NOTFOUND)
      bad "launch-$NAME" "no View icon named ~'$NAME' to double-click (NOTFOUND — data for the architect, not a crash)"
      echo "$NAME,,,,,NOTFOUND" >> "$CSV"
      ;;
    K16,$NAME,,,,NODISPLAY)
      bad "launch-$NAME" "no DISPLAY for the driver (NODISPLAY)"
      echo "$NAME,,,,,NODISPLAY" >> "$CSV"
      ;;
    K16,$NAME,*,*,*,*,*)
      elapsed=$(echo "$line" | awk -F, '{print $5}')
      ok "launch-$NAME" "opened on the first attempt in ${elapsed}s ($line)"
      echo "$NAME,$(echo "$line" | awk -F, '{print $3}'),$(echo "$line" | awk -F, '{print $4}'),$(echo "$line" | awk -F, '{print $5}'),$(echo "$line" | awk -F, '{print $6}'),$(echo "$line" | awk -F, '{print $7}')" >> "$CSV"
      ;;
    *)
      bad "launch-$NAME" "unexpected driver output: $line"
      echo "$NAME,,,,,$line" >> "$CSV"
      ;;
  esac
  sleep 3
done

fbcap k16-01-final
info csv "$(cat "$CSV" | tr '\n' ';')"
echo "RESULT 05-k16 pass=$pass fail=$fail"
echo "NOTE: the CSV's elapsed column IS the K16 answer (human-style click->window, per activity); compare against the harness-era 10-25 s figures in workshop/reports/d1-* and K10/K11."
[ "$fail" -eq 0 ] || exit 1
exit 0
