# O12 Owner Hand-Test — K14 resume path + K14b mesh (post-run-11, A-95 timebox)

Date: 2026-12-16 (run 11 complete). Per A-95: run 10 + run 11 were the last
automated runs; these four checks finish with ~5 minutes of human eyes/keyboard
and resolve everything the harness could not.

## Why hand tests (run 11 diagnosis, one paragraph)

Run 11 proved the D-Bus transport works (ShowObject returns rc=0) and dclick
launches DO register on list-view rows (step 01 launched Terminal). But the
card's **AT-SPI registry degraded mid-session**: journal rows stopped being
reported even when their window was mapped (`find_row` = CENSUS-only, zero
hits), the Resume button vanished from the tree after a successful ShowObject,
and list-view rows stopped appearing after the F1 mesh view. Three harness
bugs also compounded: the card's busybox has **no `comm`** (uid set-diff died
silently), **Sugar auto-saves the Terminal journal entry before close** (the
pre-close anchor missed the new uid), and step 02 leaves the frame on the mesh
view (K16's list-view hunt started from there). All three are fixed in tree
(commit following this doc); the AT-SPI degradation is platform-level and is
what the hand tests route around (human eyes need no accessibility tree).

## H1 — ShowObject → detail view → activation (THE key check)

On the Pi:

```sh
ssh root@192.168.3.152
su olpc -c "set -a; . /root/o12-ev/session.env; set +a; \
  gdbus call --session --dest org.laptop.Journal --object-path /org/laptop/Journal \
  --method org.laptop.Journal.ShowObject 'c44af202-e2b4-4938-b7d7-078e047f729c'"
```

(that uid = run 11's Terminal Activity entry; any Journal uid works — list
them with `journal_confirm.py ''` as olpc)

Watch the card screen and record:

1. Does a Journal **detail view** appear for that entry? (yes/no, what it shows)
2. Press **Return/Enter** on the keyboard — does the activity open (Resume)?
3. If not, click the **Resume** button by hand — does it open?

Result decides the future harness path: detail+Return → journal_open's new
return-key layer; detail+manual-Resume → Resume-click layer; no detail at all
→ ShowObject doesn't reveal UI and K14c needs a different trigger entirely.

## H2 — F1 mesh + robot-ap visibility

1. Ensure robot-ap is up: `ssh pi@192.168.3.116 '/home/pi/Build/scripts/robot-ap-up.sh'`
   (it was up during run 11; may still be).
2. On the card press **F1** (or run `xo-xtest.py key F1` as olpc).
3. In the Neighborhood view: **is a robot-ap icon visible?** Labeled?
   Roughly where on screen (left/right/top/bottom)?

AT-SPI reports zero nodes named 'robot-ap' (run 11 evidence
`k14b-01-neighborhood.raw`) — if your eyes see it, the harness can reach it
by geometry or by a future ShowObject-style D-Bus call instead.

## H3 — K14c double-resume race (the 0008 bug)

1. Open the Journal (F6 → frame → Journal icon, or H1's ShowObject).
2. Pick a Terminal entry and **double-activate it fast** (double-click, or
   click Resume twice quickly — whichever the UI allows).
3. Record: one window? two windows? a NoneType error dialog (0008)?

This is the exact K14c question. Note: harness double-clicks on JOURNAL rows
were never verified (rows invisible to AT-SPI); list-row dclicks DO work
(run 11 step 01), so your manual double-click is the ground truth here.

## H4 — (optional) Sugar restart for the AT-SPI registry

The mid-session registry degradation may clear with a jarabe restart. There is
**no supervisor** on the card; if you restart it and it fails to come back,
the card is headless until a power cycle. Only do this if H1–H3 leave questions
open AND you're prepared to be physical. Command shape (untested): kill the
jarabe pid, then start it as olpc with the DISPLAY/XAUTHORITY/DBUS values from
`/root/o12-ev/session.env`.

## Run 11 scorecard (context)

| Step | Result | Note |
|---|---|---|
| 00 identity | 7/0 ✓ | |
| 00b intro | 2/0 ✓ | |
| 01 K14a | 5/1 | launch ✓ (dclick), command ✓, journal-entry ✓ (+2), close ✓ (sl_stop fallback); resume ✗ (uid plumbing dead: no `comm` + pre-close anchor) |
| 02 K14b | 0/1 | F1 mesh opened ✓ (fb evidence), robot-ap icon not AT-SPI-visible → H2 |
| 02v join | 1/3 | cascade of 02 |
| 03 K14c | 0/1 | find-row ✗ (AT-SPI blind) + rescue unavailable (01's uid never written) → H3 |
| 04 K15 retest | 3/1 | mime ✓ entry ✓ **dedup ✓** (192039d fix live-verified); launched ✗ (ShowObject rc=0, Resume not AT-SPI-visible) → H1 |
| 05 K16 | 0/9 | all NOTFOUND — frame left on mesh by step 02; rows invisible → fixed via F4-first ensure_list_view |
| 06 cleanup | 5/0 ✓ | |

Fixes committed alongside this doc (for run 12 / architect, NOT run without
owner sign-off per the timebox): pre-launch uid anchor + python set-diff in
step 01; Return-key activation layer in journal_open.py; F4-keys-first in
ensure_list_view.py.