# C3+ v0.1 acceptance table — the c89aaf11 card (IN PROGRESS)

**Instruction 43 item C3+ (A-50) + A-53 item 2.** One pass/fail table: nine activities each
**launch, save to the Journal and resume**, on card `beetx-v02chat-xo1.img`
(sha `c89aaf11…`, bootid `4d5dc54e`, at .152). Read's row = **"pending sqlite3 image"** until the
post-B12b v02chat rebuild carries `f04bb39`. This file is the working table; verdicts get ticked
with evidence beside them (command output excerpt, datastore path, log line).

## State when this skeleton was written (cron-0500, ~05:25 PST)

* xo-lock: taken and **released** within this run (cron-0500 held it ~7 min for the state check;
  the card is free again — the next run takes a fresh lock, A-18 identifies the holder).
* Card verified: Xorg :0 + `jarabe.main` (pid 248) + metacity up; **0 activity windows**; one
  `[Journal]` window (0x6000aa) open from an earlier session — see pitfall **P1** before using it.
* Tools on the card (persistent, used by today's smoke sweep): `/home/olpc/xo-xtest.py`
  (clicks/keys via XTEST), `xwaitwin.py` (wait for a window by Sugar properties), `xclose.py`,
  `winlist.py` (window list w/ titles+AIDs). BusyBox: no bash/timeout/stat/pgrep; `sh -s` over SSH.
* Direct Pi→card SSH is still denied (the standing owner ask: add the Pi's id_ed25519 to the
  card's sshkeys.pub). Go through smarty: `ssh smarty 'ssh root@192.168.3.152 "..."'`.

## Launch/close evidence already in hand (today's smoke sweep, SAME card+boot)

From `reports/v01-smoke-sweep-2026-12-14.md` — launch (FOUND) + close (NOWINDOW, proc 0, activity
log "Normal successful completion") verified for: chat, maze, paint, turtleblocks, write,
memorize (full recipe) and calculate, terminal (activity-log evidence only — window-close step
not separately verified; **re-verify with the full recipe here for uniform evidence**). Read:
LAUNCH-FAIL (sqlite3) — excluded from this run per A-53.

## Prior round-trip results — OLD card (bootid d4950eea, 12-12/12-13): reference ONLY

From `reports/c3-card-roundtrips-2026-12-13.md`. These do NOT count for this table (different
card image/boot) but they say where the bodies are buried:

| Activity | Prior verdict (old card) | What to watch on this card |
|---|---|---|
| Calculate | PASS (6*7=42, click+Return reopen) | easiest first candidate |
| Paint | PASS (drew X, 12-12) | drag stroke via xo-xtest |
| Memorize | FAIL (demo mode, no file saved) | also feeds the "Memorize speaks" check (espeak IS in v02chat) |
| TurtleBlocks | [!] change mechanism unresolved | toolbar geometry not trustworthy; canvas = drawing area (0,144 2400x1800) |
| Maze | save ✓ (datastore entry on stop), reopen ✗ (P1 bug) | arrow keys need a focus click first |
| Chat | partial (reopen+survived via workaround; change/stop lost) | Jabber half of v02chat; services check below |
| Write | not round-tripped before | typing is reliable via XTEST — good second candidate |
| Terminal | never round-tripped | likely NO Journal semantics — row may be N/A with a reason |

## The table (fill verdicts here; one row per activity)

| Activity | Launch (this card) | Change made | Stop | Save (datastore evidence) | Reopen from Journal | Survived | Verdict |
|---|---|---|---|---|---|---|---|
| Calculate | ✓ smoke 12-14 (log only) | | | | | | |
| Paint | ✓ smoke 12-14 | | | | | | |
| Write | ✓ smoke 12-14 | | | | | | |
| Maze | ✓ smoke 12-14 | | | | | | |
| TurtleBlocks | ✓ smoke 12-14 | | | | | | |
| Memorize | ✓ smoke 12-14 | | | | | | |
| Chat | ✓ smoke 12-14 | | | | | | |
| Terminal | ✓ smoke 12-14 (log only) | | | | | | |
| Read | FAIL (sqlite3) | — | — | — | — | — | **pending sqlite3 image** |

## Recipes (proven on this card family — reuse, don't reinvent)

1. **Launch (pass3 recipe — mandatory, see P2):** clean home view → click search field (170,36)
   → **15× BackSpace** (stronger clear) → type the activity name → Return → `xwaitwin.py <bundle>`
   → FOUND. Alternative (c3 report): `su olpc -c "DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=<addr from
   jarabe.main's environ> sugar-launch <bundle>"` — TB ~15 s, Maze ~14 s to map.
2. **Focus:** a freshly launched activity does NOT have keyboard focus — click once inside its
   window before any keys (Maze: 6 arrow presses = 0-px diff without the click).
3. **Change (per activity):** Calculate: type `6*7` + Return (prior PASS used =42). Paint: mouse
   drag on canvas. Write: type a distinctive string. Maze: arrow keys (after focus click).
   TurtleBlocks: UNRESOLVED mechanism — read the 12-13 report §Finding 2 before attempting;
   do not burn two attempts on it casually (rule 7). Memorize: demo-mode issue — check Speak
   (espeak pipeline) as part of the row. Chat/ Terminal: decide N/A-or-attempt and write why.
4. **Stop:** CTRL-q (smoke recipe) or click the Stop slot (1090,34). Verify: `xclose.py` →
   NOWINDOW + proc count 0 + the activity's own log ending "Normal successful completion".
5. **Save evidence (server-side, no camera needed):** the datastore at
   `/home/olpc/.sugar/default/datastore/<2-hex>/<uuid>/` — stopping an activity creates/updates
   its entry (12-13: Maze fresh entry `vu.lux.olpc.Maze`; TB updated `org.laptop.TurtleArtActivity`).
   `ls -lt` the datastore before/after each stop; cite the entry + mtime in the table.
6. **Reopen from Journal:** open a **FRESH** Journal (P1!) → find the row (list view, newest
   first; row geometry per 12-13: title x 163-811, 54-px rows, open/resume arrow cell x 1132-1184)
   → single click on the title → Return (the click+Return path worked when the Journal was fresh).
   Verify: `xwaitwin.py <bundle>` FOUND with pid != shell pid, then repeat the change-verification
   (datastore unchanged / on-screen check via camera if the row wants pixel evidence).

## Pitfalls

* **P1 — Journal activation degrades in a long-running instance** (12-13 Finding 1, a real jarabe
  0.122 bug worth an architect look): double-click → title-EDIT mode (`TypeError: nothing
  connected to ... __key_press_event_cb`, journalactivity.py:485); single click+Return and the
  arrow cell do nothing. There IS an open Journal window right now (0x6000aa) from an earlier
  session — **do not trust it**. Workarounds (12-13, untested): toggle Favorites↔List radios;
  reopen Journal fresh from the home view (book glyph); frame-process restart = last resort.
  If a fresh Journal also misbehaves: record the bug evidence (shell.log excerpt) and use
  `sugar-launch <bundle>` for the resume half, marking the Journal-path cell accordingly.
* **P2 — stale search-field state:** consecutive launches degrade the search field; four
  LAUNCH-FAILs in the 12-13 evening run were environmental. The 15× BackSpace pass3 clear fixes
  it — or verify the field state before each launch. Never report a search-field failure as an
  activity failure.
* **P3 — benign close race:** `set_active() failed: DBus Error.NoReply` right after CTRL-q is a
  close race, not a failure (three occurrences in the smoke sweep, none correlated).
* **P4 — Write's shutdown GObject gsignal warning** ("instance has no handler with id") is noise.
* **P5 — AT-SPI exposes no actions** on these activities (all actions=[]): synthetic X events
  (xo-xtest.py) are the only input path. AT-SPI is fine for tree/extents if needed.
* **P6 — identity + lock:** rule 8 identity check before writing commands on .152 (`uname -m` =
  i586 here — the card, not the stock OS); the lock is held by this task; release it as the last
  step of the run that uses it.

## Also queued on the card lane (A-48 list leftovers, after/alongside C3+)

* **Memorize speaks:** espeak pipeline PLAYING + ALSA playback state (espeak IS in v02chat;
  `aplay -l` = CS5535 card 0 confirmed in the smoke run). Fold into the Memorize row or do
  separately — one line of evidence either way.
* **Chat services:** mission-control-5 + gabble + salut registered on the session bus
  (dbus list check — cheap, no UI needed).
* **C7d** (working injected clicks) and **C7(c)** (Wi-Fi join with A-43 evidence) remain per A-51.

## Progress log

* **cron-0500 (~05:25 PST):** lock taken and released (card free at handoff); card verified at
  rest (0 activity windows, Sugar healthy, one stale Journal window noted); skeleton + recipes +
  pitfalls written. No round trip attempted this run (context budget spent on A-53 item 1, which
  is DONE and proven). Next run: start with Calculate (easiest proven path), then Write, then
  Paint/Maze; take a fresh lock at the start; fill the table rows with evidence as you go and
  push after each ticked row.