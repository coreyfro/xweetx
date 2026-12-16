#!/bin/sh
# 01-k14a-terminal.sh — D17 step 01 = K14(a): Terminal launches, takes a
# command, survives a close and a Journal resume with terminalrc present
# (A-78/A-79 recipe; the Terminal 0002 readfp fix is what this re-tests).
# Runs ON THE CARD (root): ssh root@192.168.3.152 'sh -s' < 01-k14a-terminal.sh
# Depends on: step 00 PASS, tools synced, Sugar session up. BusyBox-safe.
EV=${O12_EV:-/root/o12-ev}
T=/root/o12-tools
mkdir -p "$EV" 2>/dev/null
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }
info() { echo "INFO $1 ${2:-}"; }
fbcap() { dd if=/dev/fb0 bs=4320000 count=1 2>/dev/null > "$EV/$1.raw"; }
as_olpc() { su olpc -c "set -a; . $EV/session.env; set +a; $1"; }

# --- stage A: session env + baselines ---
if ! python3 "$T/session_env.py" "$EV/session.env" > "$EV/k14a-session.txt" 2>&1; then
  bad session-env "no live Sugar session (cat k14a-session.txt)"; tail -3 "$EV/k14a-session.txt"
  echo "RESULT 01-k14a pass=$pass fail=$fail"; exit 1
fi
ok session-env "$(head -1 "$EV/k14a-session.txt")"
fbcap k14a-00-before
as_olpc "python3 $T/journal_confirm.py __no_such_needle__" > "$EV/k14a-ds-before.txt" 2>&1
ds_before=$(grep '^total journal objects' "$EV/k14a-ds-before.txt" | awk '{print $4}')
info ds-baseline "total objects before: ${ds_before:-?}"

# --- stage B: launch Terminal from the View ---
# This image family's Favorites ring exposes UNNAMED icons in AT-SPI (A-92
# finding), so switch the Frame to List view (named rows) before searching.
lv=$(as_olpc "python3 $T/ensure_list_view.py Terminal 20" 2>&1)
echo "$lv" > "$EV/k14a-listview.txt"
info list-view "$(echo "$lv" | tr '\n' ';')"
hits=$(as_olpc "python3 $T/find_node.py Terminal" 2>"$EV/k14a-find.err")
echo "$hits" > "$EV/k14a-find-icon.txt"
hit=$(echo "$hits" | grep '^HIT' | head -1)
if [ -z "$hit" ]; then
  bad find-icon "no Atspi node named ~'Terminal' in the View (evidence: k14a-find-icon.txt)"; fbcap k14a-err-nofind
  echo "RESULT 01-k14a pass=$pass fail=$fail"; exit 1
fi
set -- $hit
# fields: HIT x y w h role name -> $1=HIT $2=x $3=y $4=w $5=h (geometry-first, A-92)
cx=$(( $2 + $4 / 2 )); cy=$(( $3 + $5 / 2 ))
info icon-hit "$hit (clicking $cx,$cy)"
as_olpc "python3 $T/click_xy.py $cx $cy 1 120 --dclick" > "$EV/k14a-click.txt" 2>&1
ww=$(as_olpc "python3 $T/xwaitwin.py 120" 2>&1); wwrc=$?
echo "$ww" > "$EV/k14a-xwaitwin.txt"
if [ $wwrc -eq 0 ] && echo "$ww" | grep -qi terminal; then
  ok launch "Terminal window appeared: $ww"
  bundle=$(echo "$ww" | awk '{print $4}')
else
  bad launch "no Terminal window within 120 s (xwaitwin rc=$wwrc: $ww)"
  fbcap k14a-err-launch
  ls -t /home/olpc/.sugar/default/logs/ 2>/dev/null | head -5 > "$EV/k14a-logs-list.txt"
  echo "RESULT 01-k14a pass=$pass fail=$fail"; exit 1
fi
sleep 3; fbcap k14a-01-launched

# --- stage C: take a command ---
# A-93: XTEST keys go to the window holding X input focus. After a List-view
# launch the focus can still sit on the Frame, so force it onto the Terminal
# window first (xfocus.py, proven in cron-1030) — without this the typed
# command vanishes and the marker never appears (run 7 evidence).
rm -f /tmp/o12-k14a-marker
wid=$(echo "$ww" | awk '/^FOUND/{print $3; exit}')
if [ -n "$wid" ]; then
  as_olpc "python3 $T/xfocus.py 0x$wid" > "$EV/k14a-focus.txt" 2>&1
  sleep 1
else
  info focus "no window id from xwaitwin; typing without forced focus"
fi
as_olpc "python3 $T/xo-xtest.py type 'touch /tmp/o12-k14a-marker'" > "$EV/k14a-type.txt" 2>&1
sleep 1
as_olpc "python3 $T/xo-xtest.py key Return" >> "$EV/k14a-type.txt" 2>&1
sleep 3
if [ -f /tmp/o12-k14a-marker ]; then
  ok command "shell executed 'touch /tmp/o12-k14a-marker' (file exists)"
else
  bad command "marker file absent after typing the command (k14a-type.txt + fb)"
fi
fbcap k14a-02-after-command

# --- stage D: close (Journal-saving) ---
stophits=$(as_olpc "python3 $T/find_node.py Stop" 2>/dev/null)
echo "$stophits" > "$EV/k14a-find-stop.txt"
stophit=$(echo "$stophits" | grep '^HIT' | head -1)
if [ -n "$stophit" ]; then
  set -- $stophit
  sx=$(( $2 + $4 / 2 )); sy=$(( $3 + $5 / 2 ))
  info stop-click "$stophit (clicking $sx,$sy — A-93: DOUBLE-click; a single
  XTEST click on the toolbar Stop was a proven no-op twice, run 8 + manual
  repro, while --dclick closed the window)"
  as_olpc "python3 $T/click_xy.py $sx $sy 1 150 --dclick" > "$EV/k14a-stop.txt" 2>&1
else
  info stop-click "no 'Stop' node found; falling back to sl_stop.py WM_DELETE"
  as_olpc "python3 $T/sl_stop.py $bundle 20" > "$EV/k14a-stop.txt" 2>&1
fi
closed=0
poll_closed() {
  local i=0 n
  while [ $i -lt 8 ]; do
    sleep 3
    n=$(as_olpc "python3 $T/win_count.py terminal" 2>/dev/null | grep '^COUNT' | awk '{print $2}')
    [ "$n" = "0" ] && return 0
    i=$((i+1))
  done
  return 1
}
if poll_closed; then
  closed=1
  info closed-path "Stop-button click closed it"
else
  # A-93 (run 8 evidence: fb shows the cursor ON the Stop button with its
  # tooltip, yet the activity survived 24 s of polling): the toolbar click
  # can silently no-op. Fall back to sl_stop.py's WM_DELETE_WINDOW — the
  # same Journal-saving close path Sugar uses internally — then re-poll.
  info stop-fallback "Stop click did not close it; trying sl_stop.py WM_DELETE on $bundle"
  as_olpc "python3 $T/sl_stop.py $bundle 20" >> "$EV/k14a-stop.txt" 2>&1
  if poll_closed; then
    closed=1
    info closed-path "sl_stop.py WM_DELETE closed it"
  fi
fi
if [ $closed = 1 ]; then
  ok closed "Terminal window gone after close action"
else
  bad closed "Terminal window still present after close attempts (win_count evidence)"
fi
fbcap k14a-03-after-close
sleep 3

# --- stage E: the saved Journal entry (terminalrc) ---
as_olpc "python3 $T/journal_confirm.py terminal" > "$EV/k14a-ds-after.txt" 2>&1
ds_after=$(grep '^total journal objects' "$EV/k14a-ds-after.txt" | awk '{print $4}')
new=$(( ${ds_after:-0} - ${ds_before:-0} ))
if [ "$new" -ge 1 ] 2>/dev/null; then
  ok journal-entry "$new new object(s) after close (metadata in k14a-ds-after.txt)"
else
  bad journal-entry "no new Journal object after close (before=$ds_before after=$ds_after)"
fi
title=$(grep "title" "$EV/k14a-ds-after.txt" | tail -1 | sed "s/.*: '//;s/'.*//")
[ -z "$title" ] && title="Terminal"
info saved-title "$title"

# --- stage F: resume from the Journal ---
jh=$(as_olpc "python3 $T/find_node.py Journal" 2>/dev/null)
echo "$jh" > "$EV/k14a-find-journal.txt"
jhit=$(echo "$jh" | grep '^HIT' | head -1)
if [ -n "$jhit" ]; then
  set -- $jhit
  jx=$(( $2 + $4 / 2 )); jy=$(( $3 + $5 / 2 ))
  as_olpc "python3 $T/click_xy.py $jx $jy 1 150" > "$EV/k14a-journal-open.txt" 2>&1
  sleep 3
else
  info journal-open "no 'Journal' node found; assuming Journal view already visible"
fi
rh=$(as_olpc "python3 $T/find_node.py '$title'" 2>/dev/null)
echo "$rh" > "$EV/k14a-find-row.txt"
# A-93: a ~1200x900 'frame' HIT named after the title is the still-open
# activity window itself, not a Journal row — skip fullscreen-sized hits.
rhit=""
while read -r _line; do
  case "$_line" in HIT*) ;; *) continue ;; esac
  set -- $_line
  [ "$4" -ge 1000 ] && [ "$5" -ge 700 ] && continue
  rhit="$_line"
  break
done <<EOF
$rh
EOF
if [ -z "$rhit" ]; then
  bad resume-row "Journal row for '$title' not found (k14a-find-row.txt)"
  fbcap k14a-err-norow
else
  set -- $rhit
  rx=$(( $2 + $4 / 2 )); ry=$(( $3 + $5 / 2 ))
  as_olpc "python3 $T/click_xy.py $rx $ry 1 120 --dclick" > "$EV/k14a-resume-click.txt" 2>&1
  ww2=$(as_olpc "python3 $T/xwaitwin.py 120" 2>&1); ww2rc=$?
  echo "$ww2" > "$EV/k14a-resume-xwaitwin.txt"
  if [ $ww2rc -eq 0 ] && echo "$ww2" | grep -qi terminal; then
    ok resume "Terminal resumed from Journal: $ww2"
  else
    bad resume "resume window not seen (rc=$ww2rc: $ww2)"
  fi
fi
fbcap k14a-04-resumed

echo "RESULT 01-k14a pass=$pass fail=$fail"
[ "$fail" -eq 0 ] || exit 1
exit 0
