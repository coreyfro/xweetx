# C3 card lane — TurtleBlocks + Maze round trips: findings & partial verdicts

**Date:** 2026-12-13 ~09:40 PST · **Run:** cron-0830 · **Instruction:** 43 C3 · **Card:** .152, bootid d4950eea unchanged throughout.

## Verdicts so far (C3 table, updated)

| Activity | Launch | Change | Stop | Reopen from Journal | Survived | Verdict |
|---|---|---|---|---|---|---|
| Calculate | ✓ | ✓ (6*7=42) | ✓ | ✓ (click+Return, 01:15 run) | ✓ | **PASS** (recorded earlier) |
| Paint | ✓ | ✓ (drew X) | ✓ | ✓ (12-12 run) | ✓ | **PASS** (recorded earlier) |
| Memorize | ✓ | — | ✓ | — | — | FAIL(demo,no-file) recorded earlier |
| TurtleBlocks | ✓ | **unresolved** | ✓ | not attempted | — | **[!] change mechanism unresolved** |
| Maze | ✓ | ✓ (arrow keys moved player) | ✓ | **✗ journal activation broken** | unverified | **partial — save ✓, reopen ✗ (bug found)** |
| Chat | ✓ (18:33 UTC launch, c3-chat-1030.log) | ? not recorded | ? not recorded | ✓ **PASS via workaround** (committed lock reason, status 9475823) | ✓ (newest Journal row, 18:58 UTC) | **partial PASS — reopen+survived proven; change/stop mechanics lost with the cron-1030 session; re-verify to close** (§Chat supplement) |

## What works now (proven this run, reuse these)

- **Launch:** `su olpc -c "DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=$ADDR sugar-launch <bundle>"`
  (ADDR from jarabe.main's environ). TB took ~15 s to map its window; Maze ~14 s.
  `/tmp/c3-launch.sh` is root-only (mode 700) — inline the su command instead.
- **Stop:** click **(1090, 34)** — the Stop button slot at AT-SPI (1056,0 69x69), which
  both TB and Maze expose. Verified 3x: TB gone in ≤6 s, Maze gone in ≤4 s, process-level
  confirmation each time. (The 12-10 sweep's ~(1120,30)/(1120,35) also lands in the slot.)
- **Keyboard focus:** a newly launched activity does NOT have keyboard focus — click once
  inside its window first (Maze: click play field → arrows then move the player; before
  the click, 6 arrow presses produced a 0-px diff).
- **Journal row geometry** (list view, entries newest-first): per 54-px row at y:
  checkbox x 1-53, star/icon x 55-107, preview x 109-161, title x 163-811,
  two 36-px cells x 813-887, share-ish cell x 889-925, timestamp x 927-1130,
  open/resume arrow cell x 1132-1184. Single click on the title selects the row
  (verified: orange/tan highlight + filled checkbox in fbcap).
- **Save-on-stop confirmed at the datastore level:** stopping Maze created a fresh entry
  `23/233c7402-e267-4a13-a485-cfc252ec3bb7` (metadata/activity = `vu.lux.olpc.Maze`,
  full metadata set incl. preview); stopping TB updated existing entry
  `ad/ad25319c-...` (`org.laptop.TurtleArtActivity`). Datastore lives at
  `/home/olpc/.sugar/default/datastore/<2-hex>/<uuid>/` (NOT /home/olpc/Journal).
- **AT-SPI on the card works well** for tree/extents (scripts: /tmp/atspi-probe.py,
  /tmp/atspi-actions.py on the card) — but NO TB/Maze node exposes Atspi.Action
  (all actions=[]), so AT-SPI-only actuation is impossible; synthetic X events are the
  only input path.

## Finding 1 — Journal activation is broken in a long-running Journal instance (bug)

After both activities were stopped, the open Journal window (up since before this run)
refused every activation path for the selected Maze row:

1. **Double-click (title cell or icon cell) → TITLE EDIT mode, not open.** shell.log:
   repeated `TypeError: nothing connected to <bound method JournalActivity.__key_press_event_cb ...>`
   at `jarabe/journal/journalactivity.py:485 __title_edit_started_cb`. Same failure
   class as the 08:35 run's "title-rename incident" (aborted safely again — all titles
   verified intact after: TurtleBlocks/Maze/Chat/Maze/Memorize/Calculate rows unchanged).
2. **Single click + Return → no reaction, no log line** (the disconnected
   `__key_press_event_cb` explains it).
3. **Click on the row's open/resume arrow cell (1158,144) → no reaction, no log.**
4. Manual `sugar-launch vu.lux.olpc.Maze` works instantly (verified twice) — so the
   launch path is fine; the break is in this Journal window's event wiring.

Consequence: the "reopen from Journal" half of C3 cannot be exercised through this
window. The 01:15 Calculate PASS used click+Return successfully — the Journal was
fresh/active then; this instance has been up for many hours and across several activity
launch/stops, and its handlers degraded. **Possible product bug (jarabe 0.122 journal
event wiring) — worth an architect look; D3-style source dive is desk work.**

Workaround candidates for the next run (untested): toggle Favorites view ↔ List view
radios to force a widget rebuild; reopen Journal fresh from the home view (book glyph);
or restart the frame process (last resort — kills the session).

## Finding 2 — TurtleBlocks: toolbar labels/positions not trustworthy; change mechanism open

- TB renders fullscreen 1200x900 over the frame; canvas = drawing area (0,144 2400x1800)
  in a 1200x756 viewport (scrollable — blocks can sit off-view).
- Clicks DO land on toolbar widgets at AT-SPI coords: Edit (178,34) swapped row 2 to
  Copy/Paste/Restore/Save-stack/Delete-stack; Load example (756,34) opened the example
  chooser (60-icon grid panel at (300,369 600x450)); double-clicking a chooser icon
  closed it (load onto canvas unconfirmed — canvas stayed visually empty; the example
  may have loaded off-viewport).
- **The button AT-SPI calls "Run" at (420,0) toggles the block palette instead** —
  objective pixel proof: left-strip mean color flips pink↔lavender on consecutive clicks
  at (454,34) across captures tb-1..tb-7. And the name of the node at (558,0) changed
  mid-session ("Hide blocks" → "Stop turtle"). So AT-SPI names at fixed positions are
  NOT a reliable map of TB's toolbar. Canvas clicks do nothing by default; the
  block-drag attempt (forward block → start block) lost the start block from view
  (mechanism unclear; possibly dropped off-canvas or the canvas scrolled).
- Net: TB needs either (a) icon-level identification of the real Run/Step buttons
  (5x crops of tb-row1-cells.png in scratch were inconclusive — dithered 16bpp mush),
  (b) TB's own docs/help for keyboard shortcuts, or (c) an architect decision on
  whether TB round-trip is worth more bench time vs Chat/C4.

## Card final state (09:40 PST)

TB stopped, Maze stopped, Journal open with all entries intact (7 visible rows),
no activity processes running, chroot at rest, bootid unchanged. No leftover servers.
Lock cron-0700 released as this run's last step (A-31).

## Evidence

- Captures (Pi, ~/Build/Apps/artifacts/cam/): c3-tb-0-baseline … c3-tb-7-toggle2,
  c3-maze-1-moved … c3-maze-6-journal, c3-final-state. Palette-timeline pixel analysis
  and diffs reproducible from these.
- Card logs: /tmp/tb-atspi*.txt, /tmp/maze-tree.txt, /tmp/journal-now.txt,
  /tmp/tb-tree-now.txt (on .152); shell.log traceback above; Maze/TB datastore entries.
- Commits this run: c704912 (B4 green report + status), this report + status update.

## Chat round trip — supplement (cron-1200, 2026-12-13 ~12:15 PST: artifact recovery)

The Chat fieldwork was done by **cron-1030** (~18:30–19:12 UTC), whose session ended without
pushing and without releasing the lock (it expired). Its result is preserved in the committed
record: the lock reason quoted in status 9475823 — *"C3 Chat roundtrip: reopen PASS via
workaround; writing up"* — and the write-up never landed. The detailed procedure log is lost
with that session; what survived is on the card in `/tmp` (text artifacts archived in-repo at
`reports/c3-chat-evidence-2026-12-13/`; card files listed with their UTC mtimes):

| Artifact (card /tmp) | mtime UTC | What it proves |
|---|---|---|
| `c3-chat-1030.log` | 18:33–18:34 | Chat activity running: sugar-activity3 stderr — SESSION_MANAGER warning at launch 18:33:09, three `impl_GetExtents` AT-SPI assertions 18:33:59–18:34:47 (live probing of the Chat window) |
| `chat-win.raw`, `journal-win.raw`, `frame-win.raw` | 18:43 | X window captures (xgetimg.py, 4.3 MB each) — visual evidence Chat window + Journal + frame existed simultaneously |
| `chat-tree.txt`, `jchat.txt` | 18:34 era | AT-SPI desktop trees: Journal frame open with the entry-action toolbar **[Resume, Copy to, Duplicate, Erase]** = a row in selected state. The Resume button is the activation path that bypasses the broken dclick→title-edit route (Finding 1 / D9) — the likely "workaround", though no committed artifact names it explicitly |
| `journal-now.txt` | 17:00 | 'Chat Activity' already in the Journal list view (row 2) — Chat had been run before this session too |
| `journal-now2.txt` | 18:58 | **'Chat Activity' is now the newest row (y=61)** — a fresh Chat entry on top, the same save-on-stop-creates-a-new-entry pattern proven for Maze (233c7402). This is the survived/reopen-after evidence |
| `jdetail.txt`, `jafter.txt` | 19:06–19:09 | Journal window state before/after (list view, Favorites/List radios) |

**Verdict basis:** Launch ✓ (18:33 log). Reopen ✓ PASS via workaround (committed lock reason;
Resume-state tree dumps consistent). Survived ✓ (fresh entry = newest row at 18:58, after the
round trip). **Change** and **Stop mechanics**: not recorded anywhere surviving — what was typed
/sent in Chat, and how Stop was actuated + confirmed, are unknown. The row stays
*partial PASS — re-verify to close* until one clean pass logs all five steps.

**Re-verify procedure (next card run, ~20 min once Sugar is up):** launch Chat (proven
`sugar-launch` mechanics above) → type+send a distinctive message (the "change") → Stop via the
(1090,34) slot → confirm process gone → reopen the fresh entry from the Journal via the **Resume
toolbar button** (workaround candidate; also retry dclick to see if D9's patch changes anything —
it is NOT applied) → confirm the message survived in the reopened Chat. Log each step this time.

Card state at supplement time (12:2x PST): Sugar session down (chroot not mounted, 0 processes —
as found at cron-1200 arrival; cron-1030 left it at rest or it ended with the session), bootid
d4950eea unchanged all day, lock taken read-only for the C4 analysis. The owner's A-36 swap of
.152 to the v0.2 card then made lock release moot; per A-36 this Chat re-verify runs on the v0.2
card after C7 (it carries everything v0.1 has).
