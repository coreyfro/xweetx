#!/bin/sh
# 04-k15-read-retest.sh — D17 step 04 = the K15 Read re-test with a real PDF
# (A-79 recipe + A-82's shared-mime-info fix): on the N17 image Read MUST
# render now. K15 on the old card failed with "Read failed to start." because
# the image had no mime database; N17 adds it (mime.cache compiled).
#
# Sequence: Gio mime pre-check (fail-closed early) -> build a small PDF locally
# (never from the internet, A-79) -> Journal entry via sugar3.datastore in the
# session env -> dedup confirm -> open from the Journal (AT-SPI row, dclick)
# -> window + logs must be clean -> fb evidence for the render verdict.
# Runs ON THE CARD (root). BusyBox-safe. Depends on: step 00 PASS, tools synced.
EV=${O12_EV:-/root/o12-ev}
T=/root/o12-tools
TITLE="O12 Read re-test"
mkdir -p "$EV" 2>/dev/null
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }
info() { echo "INFO $1 ${2:-}"; }
fbcap() { dd if=/dev/fb0 bs=4320000 count=1 2>/dev/null > "$EV/$1.raw"; }
as_olpc() { su olpc -c "set -a; . $EV/session.env; set +a; $1"; }

# --- stage A: session env + the mime pre-check (the N17 fix, fail-closed) ---
if ! python3 "$T/session_env.py" "$EV/session.env" > "$EV/k15rt-session.txt" 2>&1; then
  bad session-env "no live Sugar session"; echo "RESULT 04-k15rt pass=$pass fail=$fail"; exit 1
fi
python3 "$T/make_pdf.py" /tmp/o12-test.pdf > "$EV/k15rt-mkpdf.txt" 2>&1
# the Journal datastore service runs as olpc and must READ the file to copy it
# into the store (A-92 finding: root-600 -> PermissionError in filestore)
chmod 644 /tmp/o12-test.pdf 2>/dev/null
info pdf "$(cat "$EV/k15rt-mkpdf.txt")"
as_olpc "python3 -c \"from gi.repository import Gio; print(Gio.content_type_guess('/tmp/o12-test.pdf', None)[0])\"" \
  > "$EV/k15rt-guess.txt" 2>&1
guess=$(tail -1 "$EV/k15rt-guess.txt")
if [ "$guess" = "application/pdf" ]; then
  ok mime-detect "Gio answers application/pdf for the test PDF (N17 fix live)"
else
  bad mime-detect "Gio answered '$guess' — the K15 defect is NOT fixed on this card; stop and check the image identity"
  echo "RESULT 04-k15rt pass=$pass fail=$fail"; exit 1
fi

# --- stage B: Journal entry (A-79 recipe) + dedup confirm ---
# A-93: delta-based dedup — the journal still holds "O12 Read re-test"
# rows from earlier interrupted runs, so an absolute "want 1" fails on
# stale bench noise (run 8). What matters is that THIS journal_add call
# created exactly one new matching entry.
as_olpc "python3 $T/journal_confirm.py 'O12 Read re-test'" > "$EV/k15rt-confirm-before.txt" 2>&1
before=$(grep -o 'matching ([^)]*): [0-9]*' "$EV/k15rt-confirm-before.txt" | awk '{print $NF}'); before=${before:-0}
as_olpc "python3 $T/journal_add.py /tmp/o12-test.pdf '$TITLE'" > "$EV/k15rt-add.txt" 2>&1
cat "$EV/k15rt-add.txt"
uid=$(grep -o 'object_id=[^ ]*' "$EV/k15rt-add.txt" | head -1 | cut -d= -f2)
[ -n "$uid" ] && ok journal-entry "entry written uid=$uid" || bad journal-entry "no object_id in journal_add output"
sleep 3
as_olpc "python3 $T/journal_confirm.py 'O12 Read re-test'" > "$EV/k15rt-confirm.txt" 2>&1
matches=$(grep -o 'matching ([^)]*): [0-9]*' "$EV/k15rt-confirm.txt" | awk '{print $NF}'); matches=${matches:-0}
if [ $(( matches - before )) -eq 1 ]; then
  ok dedup "exactly one NEW matching Journal entry (before=$before after=$matches)"
else
  bad dedup "net $(( matches - before )) new matching entries (want 1; before=$before after=$matches; k15rt-confirm*.txt)"
fi

# --- stage C: open it from the Journal ---
fbcap k15rt-00-before
# A-95 (b): primary path — ShowObject on the uid THIS run's journal_add
# created. journal_open.py waits for the window or clicks the detail view's
# Resume, then re-hides the Journal. Row-click below stays as fallback.
launched_so=""
if [ -n "$uid" ]; then
  jo=$(as_olpc "python3 $T/journal_open.py '$uid' Read" 2>&1)
  echo "$jo" > "$EV/k15rt-showobject.txt"
  case "$jo" in *OPENED*) launched_so=1 ;; esac
fi
if [ -n "$launched_so" ]; then
  ok launched "Read opened via ShowObject (k15rt-showobject.txt)"
else
  info showobject-fallback "ShowObject path unavailable/failed — using row-click"
  # A-93 (run 10): map the Journal first; stale extents flip between real
  # coords and INT_MIN, so retry the search until a real row shows; prefer the
  # topmost row (newest entry = this run's). If no window opens, re-read the
  # geometry and click again (run 10 clicked a stale duplicate and nothing
  # happened).
  jw=$(as_olpc "python3 $T/win_count.py JournalActivity" 2>/dev/null | grep '^WIN' | head -1 | awk '{print $2}')
if [ -n "$jw" ]; then
  as_olpc "python3 $T/xshow.py 0x$jw" > "$EV/k15rt-journal-open.txt" 2>&1
  sleep 3
fi
rhit=""
i=0
while [ $i -lt 4 ] && [ -z "$rhit" ]; do
  rh=$(as_olpc "python3 $T/find_node.py 'O12 Read re-test' --showing" 2>/dev/null)
  echo "$rh" > "$EV/k15rt-find-row.txt"
  rhit=$(echo "$rh" | grep '^HIT' | awk '$2 >= 0 && $3 >= 0' | sort -n -k3 | head -1)
  i=$((i+1))
  [ -z "$rhit" ] && sleep 4
done
if [ -z "$rhit" ]; then
  bad find-row "Journal row not found (k15rt-find-row.txt)"
  fbcap k15rt-err-norow
  [ -n "$jw" ] && as_olpc "python3 $T/xshow.py 0x$jw --hide" >/dev/null 2>&1
  echo "RESULT 04-k15rt pass=$pass fail=$fail"; exit 1
fi
set -- $rhit
as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) 1 120 --dclick" > "$EV/k15rt-row-click.txt" 2>&1
ww=$(as_olpc "python3 $T/xwaitwin.py 45" 2>&1); wwrc=$?
if [ $wwrc -ne 0 ] || ! echo "$ww" | grep -qi read; then
  info relaunch "no Read window in 45 s; re-reading geometry and clicking topmost row again"
  rh2=$(as_olpc "python3 $T/find_node.py 'O12 Read re-test' --showing" 2>/dev/null)
  echo "$rh2" >> "$EV/k15rt-find-row.txt"
  rhit2=$(echo "$rh2" | grep '^HIT' | awk '$2 >= 0 && $3 >= 0' | sort -n -k3 | head -1)
  if [ -n "$rhit2" ]; then
    set -- $rhit2
    as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) 1 120 --dclick" >> "$EV/k15rt-row-click.txt" 2>&1
    ww=$(as_olpc "python3 $T/xwaitwin.py 105" 2>&1); wwrc=$?
  fi
fi
echo "$ww" > "$EV/k15rt-xwaitwin.txt"
[ -n "$jw" ] && { as_olpc "python3 $T/xshow.py 0x$jw --hide" >> "$EV/k15rt-journal-open.txt" 2>&1; sleep 1; }
if [ $wwrc -eq 0 ] && echo "$ww" | grep -qi read; then
  ok launched "ReadActivity window appeared: $ww"
else
  bad launched "no Read window within ~150 s (rc=$wwrc: $ww)"
  fbcap k15rt-err-launch
  # capture Read's log even on failure — "Read failed to start" is K15's
  # signature and must not be lost just because no window appeared
  rlf=$(ls -t /home/olpc/.sugar/default/logs/org.laptop.sugar.ReadActivity-*.log 2>/dev/null | head -1)
  if [ -n "$rlf" ]; then
    cp "$rlf" "$EV/k15rt-read-activity-on-fail.log" 2>/dev/null
    info read-log-on-fail "$rlf (copied)"
  fi
  echo "RESULT 04-k15rt pass=$pass fail=$fail"; exit 1
fi
fi

# --- stage D: it must RENDER (K15's failure was 'Read failed to start.') ---
sleep 60   # K15's cold launch took ~40 s; give it room
LOGDIR=/home/olpc/.sugar/default/logs
rl=$(ls -t "$LOGDIR"/org.laptop.sugar.ReadActivity-*.log 2>/dev/null | head -1)
if [ -n "$rl" ]; then
  cp "$rl" "$EV/k15rt-read-activity.log" 2>/dev/null
  errstart=$(grep -c 'failed to start' "$rl" 2>/dev/null || echo 0)
  cantload=$(grep -c 'Can not load document' "$rl" 2>/dev/null || echo 0)
  tb=$(grep -c 'Traceback' "$rl" 2>/dev/null || echo 0)
  info read-log "$rl: failed-to-start=$errstart can-not-load=$cantload traceback=$tb"
  if [ "$errstart" = "0" ] && [ "$cantload" = "0" ] && [ "$tb" = "0" ]; then
    ok logs-clean "no 'failed to start' / 'Can not load document' / Traceback in Read's log"
  else
    bad logs-clean "Read's log still shows the K15 error path (k15rt-read-activity.log)"
  fi
else
  bad read-log "no ReadActivity log found (window is up though — check manually)"
fi
n=$(as_olpc "python3 $T/win_count.py read" 2>/dev/null | grep '^COUNT' | awk '{print $2}')
if [ "$n" = "1" ]; then
  ok window-alive "Read window still up 60 s after launch (single instance)"
else
  bad window-alive "$n Read windows after 60 s (want 1)"
fi
fbcap k15rt-01-render   # the render verdict itself: architect reads this PNG

echo "RESULT 04-k15rt pass=$pass fail=$fail"
echo "NOTE: k15rt-01-render.raw is the visual proof — decode with tools/fb2png.py; K15's failure left an orphaned 'Read failed to start' screen, a rendered page looks nothing like it."
[ "$fail" -eq 0 ] || exit 1
exit 0
