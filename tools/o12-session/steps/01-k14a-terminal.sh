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
# A-95/run-11: pre-LAUNCH uid anchor for stage F's ShowObject diff — Sugar
# auto-saves the Terminal journal entry DURING the run (observed in run 11),
# so the anchor must predate the launch, not the close.
as_olpc "python3 $T/journal_confirm.py ''" 2>/dev/null \
  | grep -oE '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' \
  | sort -u > "$EV/k14a-uids-prelaunch.txt"
info ds-baseline "total objects before: ${ds_before:-?}"

# --- stage B: launch Terminal from the View ---
# This image family's Favorites ring exposes UNNAMED icons in AT-SPI (A-92
# finding), so switch the Frame to List view (named rows) before searching.
lv=$(as_olpc "python3 $T/ensure_list_view.py Terminal 20" 2>&1)
echo "$lv" > "$EV/k14a-listview.txt"
info list-view "$(echo "$lv" | tr '\n' ';')"
hits=$(as_olpc "python3 $T/find_node.py Terminal --showing" 2>"$EV/k14a-find.err")
echo "$hits" > "$EV/k14a-find-icon.txt"
# A-93 (run 10): the hidden Journal window leaves stale row nodes in the
# AT-SPI tree (648-wide "X Activity" rows, sometimes with real coords).
# List-view activity rows are narrow (~294) — prefer those, real coords
# only; fall back to any real-coord hit.
hit=$(echo "$hits" | grep '^HIT' | awk '$2 >= 0 && $3 >= 0 && $4 <= 400' | head -1)
[ -z "$hit" ] && hit=$(echo "$hits" | grep '^HIT' | awk '$2 >= 0 && $3 >= 0' | head -1)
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
# A-93 (run 9 fb proof): Terminal can be the CURRENT activity (toolbar
# highlighted) while X input focus sits elsewhere — XTEST keys then vanish,
# and xfocus.py's XSetInputFocus gets BadMatch on this image (runs 8+9).
# Fix: click inside the window body (WM click-to-focus), type, verify the
# marker, retry once. No XSetInputFocus anywhere.
rm -f /tmp/o12-k14a-marker
whit=$(as_olpc "python3 $T/find_node.py 'Terminal Activity' --showing" 2>/dev/null | grep '^HIT' \
  | awk '$2 >= 0 && $3 >= 0 && $4 >= 1000 && $5 >= 700' | head -1)
if [ -n "$whit" ]; then
  set -- $whit
  as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) 1 120" \
    > "$EV/k14a-focus.txt" 2>&1
  sleep 1
else
  info focus "no fullscreen 'Terminal Activity' node found; typing without click-focus"
fi
type_command() {
  as_olpc "python3 $T/xo-xtest.py type 'touch /tmp/o12-k14a-marker'" >> "$EV/k14a-type.txt" 2>&1
  sleep 1
  as_olpc "python3 $T/xo-xtest.py key Return" >> "$EV/k14a-type.txt" 2>&1
  sleep 3
}
type_command
if [ ! -f /tmp/o12-k14a-marker ] && [ -n "$whit" ]; then
  info focus-retry "marker absent after click+type; clicking again and re-typing"
  set -- $whit
  as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) 1 120" \
    >> "$EV/k14a-focus.txt" 2>&1
  sleep 1
  type_command
fi
if [ -f /tmp/o12-k14a-marker ]; then
  ok command "shell executed 'touch /tmp/o12-k14a-marker' (file exists)"
else
  bad command "marker file absent after typing the command (k14a-type.txt + fb)"
fi
fbcap k14a-02-after-command

# --- stage D: close (Journal-saving) ---
# A-95/run-11 lesson: Sugar AUTO-SAVES the Terminal journal entry BEFORE the
# close action (observed: the run's uids were already in a pre-close capture),
# so the "new entry" set-diff must be anchored at a PRE-LAUNCH capture
# (k14a-uids-prelaunch.txt, taken in stage A) — not here.
stophits=$(as_olpc "python3 $T/find_node.py Stop --showing" 2>/dev/null)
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
# A-95 (b): primary path = D-Bus ShowObject(uid) on the entry THIS run just
# created — uid = post-close set minus the pre-close set captured in stage D
# (ordering-independent). journal_open.py waits for a direct resume or clicks
# the detail view's Resume button, then re-hides the Journal window. The
# A-93 xshow row-click path below stays as fallback/resilience.
so_uid=""
so_cnt=""
# A-95/run-11 fixes: (1) anchor = PRE-LAUNCH uid capture (stage A) — Sugar
# auto-saves the entry before close, so a pre-close anchor misses it;
# (2) set-diff in python3 — the card's busybox has NO `comm` (run 11's diff
# died silently with count=0); (3) uuid extraction via grep -oE works on
# busybox (verified) but python slicing is bulletproof.
if [ -f "$EV/k14a-ds-after.txt" ] && [ -f "$EV/k14a-uids-prelaunch.txt" ]; then
  so_diff=$(python3 - <<'PYEOF'
import re
U = r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'
after = re.findall(U, open('/root/o12-ev/k14a-ds-after.txt').read())
pre = set(re.findall(U, open('/root/o12-ev/k14a-uids-prelaunch.txt').read()))
new = [u for u in after if u not in pre]   # preserve find order (newest first)
print(len(new))
if new:
    print(new[0])
PYEOF
) 2>/dev/null
  so_cnt=$(echo "$so_diff" | head -1 | tr -d ' ')
  so_uid=$(echo "$so_diff" | sed -n 2p)
fi
opened=""
if [ -n "$so_uid" ]; then
  info show-uid "exactly one new uid: $so_uid"
  jo=$(as_olpc "python3 $T/journal_open.py '$so_uid' Terminal" 2>&1)
  echo "$jo" > "$EV/k14a-showobject.txt"
  case "$jo" in *OPENED*) opened=1 ;; esac
  [ -n "$opened" ] && printf '%s\n' "$so_uid" > "$EV/k14a-resume-uid.txt"
else
  info show-uid "new-uid count=${so_cnt:-?} (want exactly 1) — ShowObject path skipped"
fi
if [ -n "$opened" ]; then
  ok resume "Terminal resumed via ShowObject (k14a-showobject.txt)"
else
  info showobject-fallback "using the xshow row-click path"
  # A-93 (run 9 + live probe): this jarabe frame has NO Journal toolbar
  # button — the Journal lives in a HIDDEN window whose AT-SPI rows only
  # materialise once it is mapped (clicking its phantom 0,0,570,124 geometry
  # does nothing; run 9 found zero rows). Map it with xshow.py (XMapRaised —
  # XSetInputFocus BadMatches on this image and is not needed), find the row,
  # double-click, then restore the hidden state.
  jw=$(as_olpc "python3 $T/win_count.py JournalActivity" 2>/dev/null | grep '^WIN' | head -1 | awk '{print $2}')
if [ -n "$jw" ]; then
  as_olpc "python3 $T/xshow.py 0x$jw" > "$EV/k14a-journal-open.txt" 2>&1
  info journal-open "mapped Journal window 0x$jw (xshow)"
  sleep 2
else
  info journal-open "no Journal window id found; assuming Journal view already visible"
fi
rh=$(as_olpc "python3 $T/find_node.py '$title' --showing" 2>/dev/null)
echo "$rh" > "$EV/k14a-find-row.txt"
# A-93: a ~1200x900 'frame' HIT named after the title is the still-open
# activity window itself, not a Journal row — skip fullscreen-sized hits.
rhit=""
while read -r _line; do
  case "$_line" in HIT*) ;; *) continue ;; esac
  set -- $_line
  # phantom/offscreen rows report INT_MIN-ish coords; the activity window
  # itself is fullscreen — neither is a Journal row.
  [ "$2" -lt 0 ] 2>/dev/null && continue
  [ "$3" -lt 0 ] 2>/dev/null && continue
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
# restore the Journal's hidden state so later steps see a clean frame
if [ -n "$jw" ]; then
  as_olpc "python3 $T/xshow.py 0x$jw --hide" >> "$EV/k14a-journal-open.txt" 2>&1
  sleep 1
fi
fi
fbcap k14a-04-resumed

echo "RESULT 01-k14a pass=$pass fail=$fail"
[ "$fail" -eq 0 ] || exit 1
exit 0
