#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# d58-guest-read-pdf.sh — the Read-with-PDF leg, IN THE GUEST (runs as root).
# D58 (A-120). The K15/A-79 recipe from tools/o12-session/steps/04-k15-read-retest.sh,
# VM-adapted (the card's /dev/fb0 capture and the O12 session-env plumbing do not
# apply; the JOURNAL + LAUNCH + RENDER-LOG parts do, unchanged in substance).
#
# Sequence: make_pdf (locally, never from the internet — A-79) -> Gio mime
# pre-check as the session user (fail-closed: a non-application/pdf guess means
# the K15 defect is live on this rootfs — stop) -> journal_add via
# sugar3.datastore in the session env -> dedup confirm (A-93: delta == 1 NEW
# entry) -> journal_open ShowObject(uid) primary, Journal row-click fallback ->
# ReadActivity window + log must be clean (no 'failed to start' / 'Can not load
# document' / Traceback). Prints PASS/FAIL lines; exit 0 on success.
#
# Depends (staged by d58-mem-open-work.sh): /tmp/d58-tools/{session_env.py is
# NOT needed here — the caller provides $ENVF}, make_pdf.py, journal_add.py,
# journal_confirm.py, journal_open.py, find_node.py, click_xy.py, xshow.py,
# xwaitwin.py; $ENVF = the live session env (plain KEY-then-VALUE lines — source with set -a,
# D65 run-2 lesson). Both tool dirs exist: /root/o12-tools (journal_open.py
# hardcodes T=/root/o12-tools) and /tmp/d58-tools (this script's own dir).
T=/tmp/d58-tools
RT=/root/o12-tools
ENVF=${D58_ENVF:-/tmp/.d58-session.env}
EV=/tmp/d58-ev
TITLE="D58 Read re-test"
PDF=/tmp/d58-test.pdf
mkdir -p "$EV" 2>/dev/null

nok=0 fail=0
ok()  { echo "PASS $1 ${2:-}"; nok=$((nok + 1)); }
bad() { echo "FAIL $1 ${2:-}"; fail=$((fail + 1)); }
info(){ echo "INFO $1 ${2:-}"; }
as_olpc() { su - olpc -s /bin/sh -c "set -a; . $ENVF; set +a; $1"; }

# --- stage A: the PDF + the mime pre-check (K15's gate, fail-closed) ----------
python3 "$T/make_pdf.py" "$PDF" > "$EV/d58-mkpdf.txt" 2>&1 || bad mkpdf "$(tail -1 "$EV/d58-mkpdf.txt")"
chmod 644 "$PDF" 2>/dev/null
# the datastore service runs as olpc and must READ the file to copy it into the
# store (A-92: root-600 -> PermissionError in filestore)
as_olpc "python3 -c \"from gi.repository import Gio; print(Gio.content_type_guess('$PDF', None)[0])\"" \
    > "$EV/d58-guess.txt" 2>&1
guess=$(tail -1 "$EV/d58-guess.txt")
if [ "$guess" = "application/pdf" ]; then
    ok mime-detect "Gio answers application/pdf (mime DB live on this rootfs)"
else
    bad mime-detect "Gio answered '$guess' — the K15 defect class is live; Read cannot take a PDF on this rootfs"
    echo "RESULT d58-read-pdf ok=$nok fail=$fail"
    exit 1
fi

# --- stage B: Journal entry (A-79 recipe) + dedup confirm (A-93 delta) -------
as_olpc "python3 $T/journal_confirm.py '$TITLE'" > "$EV/d58-confirm-before.txt" 2>&1
before=$(grep -o 'matching ([^)]*): [0-9]*' "$EV/d58-confirm-before.txt" | awk '{print $NF}'); before=${before:-0}
as_olpc "python3 $T/journal_add.py '$PDF' '$TITLE'" > "$EV/d58-add.txt" 2>&1
uid=$(grep -o 'object_id=[^ ]*' "$EV/d58-add.txt" | head -1 | cut -d= -f2)
[ -n "$uid" ] && ok journal-entry "uid=$uid" || bad journal-entry "$(tail -2 "$EV/d58-add.txt" | tr '\n' ' ')"
sleep 3
as_olpc "python3 $T/journal_confirm.py '$TITLE'" > "$EV/d58-confirm-after.txt" 2>&1
matches=$(grep -o 'matching ([^)]*): [0-9]*' "$EV/d58-confirm-after.txt" | awk '{print $NF}'); matches=${matches:-0}
if [ $(( matches - before )) -eq 1 ]; then
    ok dedup "exactly one NEW matching entry (before=$before after=$matches)"
else
    bad dedup "net $(( matches - before )) new entries (want 1; before=$before after=$matches)"
fi

# --- stage C: open it (ShowObject primary — A-95(b); row-click fallback) ------
launched=""
if [ -n "$uid" ]; then
    jo=$(as_olpc "python3 $RT/journal_open.py '$uid' Read" 2>&1)
    echo "$jo" > "$EV/d58-showobject.txt"
    case "$jo" in *OPENED*) launched="showobject" ;; esac
fi
if [ -z "$launched" ]; then
    info showobject-fallback "ShowObject path unavailable/failed — row-click fallback (K15 step)"
    jw=$(as_olpc "python3 $T/win_count.py JournalActivity" 2>/dev/null | grep '^WIN' | head -1 | awk '{print $2}')
    if [ -n "$jw" ]; then
        as_olpc "python3 $T/xshow.py 0x$jw" > "$EV/d58-journal-open.txt" 2>&1
        sleep 3
    fi
    rhit=""; i=0
    while [ $i -lt 4 ] && [ -z "$rhit" ]; do
        rh=$(as_olpc "python3 $T/find_node.py '$TITLE' --showing" 2>/dev/null)
        echo "$rh" >> "$EV/d58-find-row.txt"
        rhit=$(echo "$rh" | grep '^HIT' | awk '$2 >= 0 && $3 >= 0' | sort -n -k3 | head -1)
        i=$((i + 1))
        [ -z "$rhit" ] && sleep 4
    done
    if [ -n "$rhit" ]; then
        set -- $rhit
        as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) 1 120 --dclick" > "$EV/d58-row-click.txt" 2>&1
        ww=$(as_olpc "python3 $RT/xwaitwin.py 45" 2>&1); wwrc=$?
        echo "$ww" > "$EV/d58-xwaitwin.txt"
        if [ "$wwrc" = 0 ] && echo "$ww" | grep -qi read; then
            launched="rowclick"
        else
            # one more geometry re-read + click (run-10 lesson: stale extents)
            rh2=$(as_olpc "python3 $T/find_node.py '$TITLE' --showing" 2>/dev/null)
            echo "$rh2" >> "$EV/d58-find-row.txt"
            rhit2=$(echo "$rh2" | grep '^HIT' | awk '$2 >= 0 && $3 >= 0' | sort -n -k3 | head -1)
            if [ -n "$rhit2" ]; then
                set -- $rhit2
                as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) 1 120 --dclick" >> "$EV/d58-row-click.txt" 2>&1
                ww=$(as_olpc "python3 $RT/xwaitwin.py 105" 2>&1); wwrc=$?
                echo "$ww" >> "$EV/d58-xwaitwin.txt"
                [ "$wwrc" = 0 ] && echo "$ww" | grep -qi read && launched="rowclick2"
            fi
        fi
        [ -n "$jw" ] && { as_olpc "python3 $T/xshow.py 0x$jw --hide" >/dev/null 2>&1; sleep 1; }
    fi
fi
if [ -n "$launched" ]; then
    ok launched "Read opened via $launched"
else
    bad launched "no Read window within the fallback budget"
    rlf=$(ls -t /home/olpc/.sugar/default/logs/org.laptop.sugar.ReadActivity-*.log 2>/dev/null | head -1)
    [ -n "$rlf" ] && cp "$rlf" "$EV/d58-read-on-fail.log" 2>/dev/null
    echo "RESULT d58-read-pdf ok=$nok fail=$fail"
    exit 1
fi

# --- stage D: it must RENDER (K15's failure was 'Read failed to start.') ------
sleep 20   # VM: the K15 cold launch took ~40 s on the card; TCG is slower — room
LOGDIR=/home/olpc/.sugar/default/logs
rl=$(ls -t "$LOGDIR"/org.laptop.sugar.ReadActivity-*.log 2>/dev/null | head -1)
if [ -n "$rl" ]; then
    cp "$rl" "$EV/d58-read-activity.log" 2>/dev/null
    # run-1 fix: `grep -c` prints "0" AND exits 1 on no match, so `|| echo 0`
    # doubled the value ("0\n0") and the string compare failed -> false FAIL.
    errstart=$(grep -c 'failed to start' "$rl" 2>/dev/null || true); errstart=${errstart:-0}
    cantload=$(grep -c 'Can not load document' "$rl" 2>/dev/null || true); cantload=${cantload:-0}
    tb=$(grep -c 'Traceback' "$rl" 2>/dev/null || true); tb=${tb:-0}
    info read-log "$rl: failed-to-start=$errstart can-not-load=$cantload traceback=$tb"
    if [ "$errstart" = "0" ] && [ "$cantload" = "0" ] && [ "$tb" = "0" ]; then
        ok logs-clean "no error path in Read's log"
    else
        bad logs-clean "Read's log shows an error path (d58-read-activity.log)"
    fi
else
    bad read-log "no ReadActivity log found (window is up though)"
fi
n=$(as_olpc "python3 $T/win_count.py ReadActivity" 2>/dev/null | grep '^COUNT' | awk '{print $2}')
if [ "$n" = "1" ]; then
    ok window-alive "single Read window after settle"
else
    bad window-alive "$n Read windows (want 1)"
fi

echo "RESULT d58-read-pdf ok=$nok fail=$fail"
[ "$fail" -eq 0 ] || exit 1
exit 0