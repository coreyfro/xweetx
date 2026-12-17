#!/bin/sh
# 03-k14c-double-resume.sh — D17 step 03 = K14(c): resuming a Journal entry
# twice quickly (second click while the first is still starting) must give no
# `NoneType … activate` in shell.log and open ONE instance. This is the
# sugar3 0008 re-test (the misc.py:287 None-window guard).
#
# Needs a Journal entry to resume: run step 01 first (its Terminal entry is
# used by default), or pass a title needle: O12_RESUME_TITLE="..." sh -s.
# Runs ON THE CARD (root). BusyBox-safe.
EV=${O12_EV:-/root/o12-ev}
T=/root/o12-tools
NEEDLE=${O12_RESUME_TITLE:-terminal}
mkdir -p "$EV" 2>/dev/null
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }
info() { echo "INFO $1 ${2:-}"; }
fbcap() { dd if=/dev/fb0 bs=4320000 count=1 2>/dev/null > "$EV/$1.raw"; }
as_olpc() { su olpc -c "set -a; . $EV/session.env; set +a; $1"; }

# --- stage A: session env + find the shell.log baseline ---
if ! python3 "$T/session_env.py" "$EV/session.env" > "$EV/k14c-session.txt" 2>&1; then
  bad session-env "no live Sugar session"; echo "RESULT 03-k14c pass=$pass fail=$fail"; exit 1
fi
LOGDIR=/home/olpc/.sugar/default/logs
SHELLLOG=$(ls -t "$LOGDIR"/shell.log* 2>/dev/null | head -1)
if [ -z "$SHELLLOG" ]; then
  SHELLLOG=$(find /home/olpc/.sugar -name 'shell.log*' 2>/dev/null | head -1)
fi
if [ -n "$SHELLLOG" ]; then
  base=$(wc -l < "$SHELLLOG")
  info shell-log "$SHELLLOG baseline lines=$base"
else
  base=""
  bad shell-log "no shell.log found under /home/olpc/.sugar (cannot run the NoneType check)"
fi

# --- stage B: locate the entry row ---
# A-93 hardening (run 9): filter phantom INT_MIN rows; open the Journal via
# xshow (its 'Journal' AT-SPI node is a hidden window with phantom geometry
# — clicking it does nothing); Escape any notification popup and re-read the
# row geometry right before clicking (a stale row under a popup stole the
# run-9 double-click).
pick_row() {   # stdin: find_node output; sets rhit = first row-sized real hit
  rhit=""
  while read -r _line; do
    case "$_line" in HIT*) ;; *) continue ;; esac
    set -- $_line
    [ "$2" -lt 0 ] 2>/dev/null && continue
    [ "$3" -lt 0 ] 2>/dev/null && continue
    rhit="$_line"
    break
  done
}
# A-93 (run 10): map the Journal FIRST, unconditionally — clicking a row of
# an UNMAPPED window hits dead frame space (runs 9/10 failure mode), and
# stale extents flip between real coords and INT_MIN, so retry the search
# until a real row shows. The window stays mapped through the click below;
# it is unmaped again after stage D.
jw=$(as_olpc "python3 $T/win_count.py JournalActivity" 2>/dev/null | grep '^WIN' | head -1 | awk '{print $2}')
if [ -n "$jw" ]; then
  as_olpc "python3 $T/xshow.py 0x$jw" >/dev/null 2>&1
  sleep 3
fi
rhit=""
i=0
while [ $i -lt 3 ] && [ -z "$rhit" ]; do
  rh=$(as_olpc "python3 $T/find_node.py '$NEEDLE' --showing" 2>/dev/null)
  echo "$rh" > "$EV/k14c-find-row.txt"
  pick_row <<EOF
$rh
EOF
  i=$((i+1))
  [ -z "$rhit" ] && sleep 4
done
# dismiss any notification popup; keep the first geometry (re-reading costs
# 30-60 s on the polluted tree and adds nothing once the Journal is mapped)
as_olpc "python3 $T/xo-xtest.py key Escape" >/dev/null 2>&1
sleep 1
if [ -z "$rhit" ]; then
  # A-95 rescue: rows unfindable (polluted tree) — reveal the entry via
  # ShowObject (uid recorded by step 01) and double-click the detail view's
  # Resume button instead: same double-activation semantics K14c tests.
  so_uid=$(head -1 "$EV/k14a-resume-uid.txt" 2>/dev/null)
  rescued=""
  if [ -n "$so_uid" ]; then
    info showobject-rescue "revealing $so_uid via ShowObject for the double-Resume"
    as_olpc "gdbus call --session --dest org.laptop.Journal --object-path /org/laptop/Journal --method org.laptop.Journal.ShowObject '$so_uid'" > "$EV/k14c-showobject.txt" 2>&1
    sleep 4
    rbhit=$(as_olpc "python3 $T/find_node.py Resume --showing" 2>/dev/null | grep '^HIT' | awk '$2 >= 0 && $3 >= 0' | head -1)
    echo "Resume button: ${rbhit:-none}" >> "$EV/k14c-showobject.txt"
    if [ -n "$rbhit" ]; then
      set -- $rbhit
      rx=$(( $2 + $4 / 2 )); ry=$(( $3 + $5 / 2 ))
      as_olpc "python3 $T/click_xy.py $rx $ry 1 120 --dclick" > "$EV/k14c-click1.txt" 2>&1
      sleep 1
      as_olpc "python3 $T/click_xy.py $rx $ry 1 120 --dclick" > "$EV/k14c-click2.txt" 2>&1
      rescued=1
      info clicks "double-Resume sent via ShowObject rescue (k14c-click1/2.txt)"
    fi
  fi
  if [ -z "$rescued" ]; then
    bad find-row "no Journal row matching '$NEEDLE' and ShowObject rescue unavailable (k14c-find-row.txt, k14c-showobject.txt)"
    fbcap k14c-err-norow
    [ -n "$jw" ] && as_olpc "python3 $T/xshow.py 0x$jw --hide" >/dev/null 2>&1
    echo "RESULT 03-k14c pass=$pass fail=$fail"; exit 1
  fi
else
set -- $rhit
rx=$(( $2 + $4 / 2 )); ry=$(( $3 + $5 / 2 ))
info row-hit "$rhit (double-clicking $rx,$ry twice, ~1 s apart)"

# --- stage C: the double resume itself ---
fbcap k14c-00-before
as_olpc "python3 $T/click_xy.py $rx $ry 1 120 --dclick" > "$EV/k14c-click1.txt" 2>&1
sleep 1   # the first launch is still starting when the second click lands
as_olpc "python3 $T/click_xy.py $rx $ry 1 120 --dclick" > "$EV/k14c-click2.txt" 2>&1
info clicks "both clicks sent; watching for one window + a clean shell.log"
fi

# --- stage D: wait, then judge ---
i=0; found=""
while [ $i -lt 24 ]; do   # up to ~72 s + sleeps
  sleep 3
  n=$(as_olpc "python3 $T/win_count.py $NEEDLE" 2>/dev/null | grep '^COUNT' | awk '{print $2}')
  [ -n "$n" ] && [ "$n" -ge 1 ] 2>/dev/null && { found=1; break; }
  i=$((i+1))
done
sleep 10   # let any second instance (if the bug were back) finish starting
fbcap k14c-01-after
# restore the Journal's hidden state (kept mapped for the row click above)
if [ -n "$jw" ]; then
  as_olpc "python3 $T/xshow.py 0x$jw --hide" >/dev/null 2>&1
  sleep 1
fi
if [ -n "$found" ]; then
  ok window-appeared "an activity window for '$NEEDLE' is up"
else
  bad window-appeared "no window for '$NEEDLE' within ~72 s"
fi

# single-instance check: exactly one window matching the needle
n2=$(as_olpc "python3 $T/win_count.py $NEEDLE" 2>/dev/null | grep '^COUNT' | awk '{print $2}')
as_olpc "python3 $T/win_count.py $NEEDLE" > "$EV/k14c-wins.txt" 2>&1
if [ "$n2" = "1" ]; then
  ok single-instance "exactly one window matches '$NEEDLE' after the double resume"
else
  bad single-instance "$n2 windows match '$NEEDLE' after the double resume (want 1; k14c-wins.txt)"
fi

# the NoneType check: no NEW 'NoneType' + 'activate' lines since baseline
if [ -n "$base" ] && [ -f "$SHELLLOG" ]; then
  tail -n +"$((base+1))" "$SHELLLOG" > "$EV/k14c-shelllog-new.txt" 2>/dev/null
  # A-93: grep -c prints "0" AND exits 1 on no match — the old
  # `|| echo 0` appended a second zero ("0\n0"), so a CLEAN log could
  # never equal "0" and the check failed falsely (run 8). Plain grep -c
  # already emits the count; only guard against a missing file.
  hits=$(grep -c 'NoneType' "$EV/k14c-shelllog-new.txt" 2>/dev/null); hits=${hits:-0}
  act=$(grep -c 'activate' "$EV/k14c-shelllog-new.txt" 2>/dev/null); act=${act:-0}
  both=$(grep -c 'NoneType.*activate\|activate.*NoneType' "$EV/k14c-shelllog-new.txt" 2>/dev/null); both=${both:-0}
  info log-check "new shell.log lines: NoneType=$hits activate=$act combined=$both"
  if [ "$both" = "0" ]; then
    ok no-noneytype-activate "no 'NoneType … activate' in the new shell.log lines (0008 holding)"
  else
    bad no-noneytype-activate "$both combined NoneType/activate line(s) — 0008 regressed or the crash moved (k14c-shelllog-new.txt)"
  fi
else
  bad no-noneytype-activate "could not run the check (no shell.log baseline)"
fi

echo "RESULT 03-k14c pass=$pass fail=$fail"
[ "$fail" -eq 0 ] || exit 1
exit 0
