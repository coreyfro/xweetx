# v0.1 smoke sweep — v02chat card on .152 (A-51 CARD lane, 2026-12-14)

## Result

**8/9 activities PASS. 1 FAIL (Read) — root-caused to a build-config gap with a one-line fix,
committed while the fix was still cheap (f04bb39).** The sweep finished the item the previous
run had prepared but not completed (its loop log + pass2 log were the starting point; pass3
ran this run). Card left at rest: home view, no activity windows, lock released.

Card: `beetx-v02chat-xo1.img` (sha c89aaf11…4aff5a), boot 4d5dc54e (up since 01:27 PST,
no reboot mid-run), load ~0.02, syslog running (`/var/lib/xo-log/messages`).

## Method

Server-side evidence through the XTEST harness placed on the card by the earlier runs
(`/home/olpc/xo-xtest.py`, `xwaitwin.py`, `xclose.py`); per activity: search field (170,36) →
thorough clear → type name → Return → `xwaitwin` FOUND → CTRL-q → `xclose` NOWINDOW +
proc-count 0 + the activity's own log ending "Normal successful completion". No camera this
round (A-51 camera refs already [x]; server-side evidence suffices for launch/close — the
camera-pixel calibration method stays queued for the C3+ on-screen acceptance table).

## Scorecard

| Activity | Launch | Close verified | Activity log | Verdict |
|---|---|---|---|---|
| Calculate | ✓ (pass-1 era) | not separately | "Normal successful completion, pid 927" | PASS |
| Chat | ✓ FOUND | ✓ NOWINDOW + proc 0 | Normal, pid 1184 | PASS |
| Maze | ✓ FOUND | ✓ | Normal, pid 1231 | PASS |
| Paint | ✓ FOUND | ✓ | Normal, pid 1279 | PASS |
| Read | ✗ crash | — | `ModuleNotFoundError: No module named 'sqlite3'` | **FAIL (bug)** |
| Terminal | ✓ (pass-2 era) | not separately | "Normal successful completion, pid 1529" | PASS |
| TurtleBlocks | ✓ FOUND (pass3) | ✓ | Normal, pid 1983 | PASS |
| Write | ✓ FOUND (pass3) | ✓ (this run) | Normal, pid 2066 | PASS |
| Memorize | ✓ FOUND (this run) | ✓ (this run) | Normal, pid 2158 | PASS |

All 9 activity directories present (`/usr/share/sugar/activities/`: Calculate, Chat, Maze,
Memorize, Paint, Read, Terminal, TurtleBlocks, Write).

## The Read failure (the one real defect found)

Traceback (ReadActivity-1.log): `sugar-activity3` → `readactivity.py:69` →
`from readdb import BookmarkManager` → `readdb.py:22` → `import sqlite3` →
**ModuleNotFoundError**. Root cause: python3 was built without `BR2_PACKAGE_PYTHON3_SQLITE`
(the symbol exists in the tree; it is in no defconfig and no fragment — the import probe never
caught it because sqlite3 was not on its list). This is the SECOND Read wall on this image
family: the first was `sugar3/network.py`'s SimpleHTTPServer import on py3.14 (fixed by A-37
1c0b3ef, which IS in this card's build — the sqlite3 wall is what lies behind it).

**Fix committed (f04bb39):** `BR2_PACKAGE_PYTHON3_SQLITE=y` in `sugar-v02chat.fragment` and
`sugar-v02.fragment` (verified to survive olddefconfig, pulling `BR2_PACKAGE_SQLITE` along),
plus `import sqlite3` added to build.sh's shared import probe so this class of gap cannot slip
through again. Dry-run verified; the written card is NOT changed by this — the fix lands in the
next v02chat/v02 rebuild (architect's sequencing per A-33; the xo4v02 build restarted at 04:36
with the fix, attempt 2).

## Harness lessons (for the C3+ acceptance table)

1. **Stale search-field state degrades launches.** The previous run's loop passed chat/maze/
   paint, then read/terminal/turtleblocks/write all LAUNCH-FAILed — the frame's search field
   stops accepting clean queries after a few consecutive launches. From a clean home view with
   the stronger clear (15× BackSpace, pass3 recipe), turtleblocks and write launched fine.
   The C3+ run must use the pass3 recipe (or verify search-field state before each launch) or
   it will misreport launch failures as activity failures.
2. **xo-lock usage:** `xo-lock take NAME [REASON] [--ttl MINUTES]` — a positional TTL number is
   absorbed into the reason and the 240-min default applies (hit this mid-run; retook correctly
   at 40).
3. shell.log's `set_active() failed: DBus Error.NoReply` lines right after CTRL-q closes are a
   benign close race (three occurrences recorded, none correlated with a failed activity).
4. Calculate and Terminal PASSes rest on activity-log evidence only (their window-close step was
   not separately verified in-loop); re-verify with the full recipe during C3+ if the table
   wants uniform evidence.
5. Write's log carries a harmless GObject gsignal warning ("instance has no handler with id")
   at shutdown — noise, not failure (activity completed normally).

## State left + next

Card at rest (home view, 0 activity windows, syslog running). Lock cron-0400 released as the
run's last step. `aplay -l` on the card: card 0 CS5535 Audio (the XO-1's geode codec — correct
for this machine; the XO-4's RT5631 arrives with its own card). Next card items in A-51 order:
**Memorize speaks** (espeak pipeline PLAYING + ALSA playback state) → **Chat services**
(mission-control-5 + gabble + salut registered on the session bus) → **C3+ nine-activity
acceptance table** (with the pass3-recipe lesson above).