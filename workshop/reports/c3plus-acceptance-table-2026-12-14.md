# C3+ v0.1 acceptance table — the c89aaf11 card (save side DONE for 4 activities; resume side awaits the NEW card)

**Update 2026-12-14 ~07:55 PST (cron-0730):** Write, Paint and Maze save-side rows COMPLETE
(evidence below + `workshop/reports/evidence/cron0730-*`); Terminal `[!]` inconclusive after two attempts.
**The new v02chat card image is READY:** `beetx-v02chat-xo1.img` sha256
`43701aae311d0b7a2f321a91248ff133f1da57004e18dc06b080cef84d523087`, at smarty
`~/Build/Apps/buildroot/output/sdimage-v02chat/` (build GREEN 07:49:54 PST; P1 fix verified
end-to-end in the image: build source listview.py:853 carries `gtk-double-click-time`, compiled
listview.pyc contains the fixed string ×1 and `get_double_click_time` ×0). Once the owner writes
it: Read row, every resume column, and the A-55 double-click end-to-end test unlock.

**Instruction 43 item C3+ (A-50) + A-53 item 2.** One pass/fail table: nine activities each
**launch, save to the Journal and resume**, on card `beetx-v02chat-xo1.img`
(sha `c89aaf11…`, bootid `4d5dc54e`, at .152). Read's row = **"pending sqlite3 image"** until the
post-B12b v02chat rebuild carries `ad271d9`. This file is the working table; verdicts get ticked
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

From `workshop/reports/v01-smoke-sweep-2026-12-14.md` — launch (FOUND) + close (NOWINDOW, proc 0, activity
log "Normal successful completion") verified for: chat, maze, paint, turtleblocks, write,
memorize (full recipe) and calculate, terminal (activity-log evidence only — window-close step
not separately verified; **re-verify with the full recipe here for uniform evidence**). Read:
LAUNCH-FAIL (sqlite3) — excluded from this run per A-53.

## Prior round-trip results — OLD card (bootid d4950eea, 12-12/12-13): reference ONLY

From `workshop/reports/c3-card-roundtrips-2026-12-13.md`. These do NOT count for this table (different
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
| Calculate | ✓ **full 12-14 13:49 UTC** (pid 2664, AID a3e3cca2, window 0xc00002; search-field Return did NOT launch — see F2; icon-click/sugar-launch path, trigger ambiguous behind a harness timeout) | ✓ "-6*7=-42" + "8*8=64" in history panel (camera-verified; the minus came from the focus click at 600,450 landing on the − key — noted, not a defect) | ✓ CTRL-q 13:54:23 UTC (PROC-GONE, window gone; shell.log set_active NoReply 13:54:25 = P3 race; NO new "Normal successful completion" line this time — smoke-sweep run had one; minor evidence gap, noted) | ✓ df/dfe47727-36ee-44d2-b872-391e284f3050 updated 13:54:23 (dir mtime + checksum regenerated): title="Calculate Activity", timestamp=1797256462, launch-times=1797256165, spent-times=289, mtime=2026-12-14T13:54:22.915, preview PNG; data blob 85 B | ✗ **BLOCKED — P1 root-caused** (double-click on the "Calculate Activity — 5 minutes ago" row → traceback, §P1-RC below) | unverified via true resume; sugar-launch fallback = fresh instance, empty history (no state handoff — expected for a non-Journal launch) | **save side COMPLETE; resume BLOCKED on P1 (all activities)** |
| Paint | ✓ smoke 12-14; ✓ **full 12-14 15:41 UTC** (pid 3891, AID 28bb24e2, window 0xc00003 focus) | ✓ two diagonal drags (400,300)→(800,600) + (800,300)→(400,600) via xo-xtest drag, 15:42 | ✓ CTRL-q 15:42 (PROC 0, window gone) | ✓ **NEW entry** dd/dd7d7acd: image/png, filesize 14846, mtime 15:42:15 = stop, spent-times 45, checksum ee91f54b…, preview regenerated 3060 B. **Pixel proof:** data blob 1200×831 with **2784 dark px** (black strokes on white) vs the blank smoke-sweep entry f07fcf5d at **0 dark px** (both blobs archived: workshop/reports/evidence/cron0730-paint-*.png) | pending NEW card | pending NEW card | **save side COMPLETE (pixel-verified)** |
| Write | ✓ smoke 12-14; ✓ **full 12-14 15:34 UTC** (pid 3737, AID 8a1e1d80, window 0xc00003 focus; xwaitwin TIMEOUT ×2 despite window up — see P8, ps+FOCUS used as launch evidence) | ✓ focus click (600,450) + typed `cron0730writecheck` via XTEST, 15:38 | ✓ CTRL-q 15:39:32 (PROC 0, window gone; shell.log set_active NoReply 15:39:40 = P3 race) | ✓ **NEW entry** dd/ddda5a06: application/rtf, filesize 2453, mtime 15:39:36 = stop, spent-times 270, title "Write Activity". **Marker `cron0730writecheck` found in BOTH `data` and `metadata/fulltext`** (blob archived: workshop/reports/evidence/cron0730-write-ddda5a06-data.rtf) — the change demonstrably persisted | pending NEW card | pending NEW card | **save side COMPLETE** |
| Maze | ✓ smoke 12-14; ✓ **full 12-14 15:44 UTC** (pid 3956, AID a83f5928, window 0xc00003 focus) | ✓ focus click + 6 arrows (Up Right Down Left Up Right) — **the maze was SOLVED**: preview shows the blue-dot trail ending with the token at the goal (bottom-right), and state JSON carries `finish_time: 1797263077` (non-null; the no-input smoke run has `null`). Previews archived: workshop/reports/evidence/cron0730-maze-{solved,unplayed}-preview.png | ✓ CTRL-q 15:44:45 (PROC 0) | ✓ **NEW entry** 87/875316df: metadata written at 15:44:47 (2 s after stop), spent-times 21, state 92 B (`{"seed":…, "width":11, "height":9, "finish_time":…}`), preview 2940 B. No `data` file — Maze persists via metadata/state (same shape as the old card's entry) | pending NEW card | pending NEW card | **save side COMPLETE (maze solved by injected keys)** |
| TurtleBlocks | ✓ smoke 12-14; ✓ **full 12-14 18:40 UTC** (pid 5226, AID d34e1e12, window 0xc00002, mapped ~12 s via sugar-launch fallback; "Launcher was not registered" + SESSION_MANAGER warnings = known-benign sugar-launch artifacts) | `[!]` **no change made — 3 mechanisms attempted, rule 7 exhausted** (details + evidence: workshop/reports/cron1030-turtleblocks-chat-2026-12-14.md): (1+2) toolbar 'Load example' clicked at exact AT-SPI center (756,34) twice → chooser never built (`_create_store` demonstrably never ran), no traceback, pointer motion DOES reach TB (tooltip rendered); rendered toolbar ≠ AT-SPI extents (crop archived) → **Finding F1, re-confirms Dec-13 Finding 2(c)**. (3) Ctrl+V paste, source-verified `_paste_cb`→`wait_for_text`, harness clipboard proven serving (owner alive + logged) → **TB's own paste path broken in this build** (Finding F2: `Gtk.Clipboard()` display-less ctor → Gdk/Gtk-CRITICAL chain → silent no-op). Palette-drag untouched today (failed 12-13) | ✓ CTRL-q ~18:57 UTC: window gone, Journal entry written at stop. **Process lingered after save (sleeping, ppid 1) — SIGTERM'd by hand** (note for future runs) | ✓ baseline shape documented: entry 56/56cf391d, **134 B**, mime `application/x-turtle-art`: `[[0,["start",0],195,195,[null,null]],[-1,["turtle","Yertle"],…],[-1,"_saved_font_scale",0,0,2.0]]` = unmodified canvas is start block + default turtle only (the capture's block row is the palette strip). Any future save differing from this = proof of change | pending NEW card | pending NEW card | **`[!]` save side blocked on the change mechanism** (F1+F2; architect questions Q1/Q2 in the cron1030 report) |
| Memorize | ✓ smoke 12-14 | | | | | | |
| Chat | ✓ smoke 12-14; ✓ **full 12-14 18:59 UTC** (pid 5545, AID 44fba1cb, window 0xc00004, mapped ~12 s via sugar-launch fallback; telepathy services verified up earlier today — A-48 item 4 — but NO account configured on this card lane) | `[!]` **no input surface exists** (Finding F3): body renders as uniform blank pale-blue field — no conversation panel, no contact list, no message-entry field; two fb captures ~2 min apart pixel-identical (0 diff) → not lazy rendering; AT-SPI exposes NO body widgets (only filler @(0,69 1200x831)) + `impl_GetExtents ATK_IS_COMPONENT` CRITICALs while probing (same signature as 12-13). The 12-13 tree's bottom entry node (150,819 900x75) came from the OLD v0.2-pre image and is contradicted by today's live tree — blind-clicking it rejected (Terminal row precedent: typing into a void = empty entries). Details: workshop/reports/cron1030-turtleblocks-chat-2026-12-14.md | ✓ CTRL-q ~19:01 UTC: clean exit (proc gone, window gone) | ✓ empty-conversation save-on-stop baseline documented: entry b0/b060e740, data = `Dec 14 19:01:48\t\t\n` (18 B), activity org.laptop.Chat. A typed-message save can't be compared until an input surface exists | pending NEW card | pending NEW card | **launch/stop PASS, body: F3 open (revised by K1/cron-2000): entry PRESENT in AT-SPI on-screen @(150,819 900x75) insensitive-as-designed; Off-line alert MISSING; "no entry in AT-SPI" was a probe artifact; FB verdict blocked by new whole-fb stripe artifact (Q-K1-1). Q3 answered — architect takes diagnosis. Report: workshop/reports/k1-q3-bounded-chat-check-2026-12-14.md — K13/cron-2100 re-judged with the fixed decode: body blank BY DESIGN (uniform field confirmed crisp) + entry field RENDERS with placeholder "You must be connected to a friend before starting to chat." — F3 reading (a) evidenced, alert-as-dialog still absent; report §3** |
| Terminal | ✓ smoke 12-14 (log only); ✓ launched twice this run (15:47 pid 4084; 15:51 attempt 2 — proc not seen at +18 s, launch flaky) | typed `echo cron0730term-ok` / `term2-ok` + Return after focus click — **no evidence the keys reached the shell** | ✓ CTRL-q both times (PROC 0) | `[!]` **inconclusive, 2 attempts (rule 7)**: both runs created a Journal entry (ba5ac981, 13911dfd) but EMPTY — filesize 0, spent-times 0, no data file, stamped at launch+13 s, nothing written at stop; marker absent. Contrast: smoke-sweep entry 55506cc9 holds 385 B of tab-state JSON **with scrollback** — Terminal does persist when content exists. Either the injected typing missed the widget or save-on-exit skipped an empty session; not separable without on-screen evidence (no camera tools on card). NOT N/A as previously guessed — Journal semantics exist; retry on the NEW card with on-screen verification | pending NEW card (retry) | pending NEW card | **`[!]` inconclusive ×2 — K13/cron-2100: stands (no archived fb evidence to re-decode); the on-screen channel is now proven, so the retry recipe carries a 32-bpp fb capture (K13 report §5)** |
| Read | FAIL (sqlite3) on THIS card | — | — | — | — | — | **unblocked by image 43701aae (SQLITE=y built in); needs the owner to write the NEW card, then run the row** |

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
* **P8 — xwaitwin.py TIMEOUTs on this card even when the activity window is up** (cron-0730, Write run: two 45 s waits, process confirmed alive, winlist FOCUS showed the activity window 0xc00003). Launch evidence fallback that works: `ps aux | grep <activity>` + `winlist.py` FOCUS line + the window appearing in the list. The smoke sweep got FOUND values, so this is intermittent, not structural — but don't burn retries on xwaitwin; verify by ps.
* **P9 — CTRL-q stops do NOT append "Normal successful completion" to the activity log.** Cron-0730 stopped five activities with CTRL-q (Write 3737, Paint 3891, Maze 3956, Terminal 4084 + attempt 2); every activity log's newest completion line belongs to an older pid (2066/1279/1231/1529). The smoke-sweep-era logs DO have such lines, and Calculate (cron-0530) showed the same gap. Interpretation: the line is written on the graceful Stop-slot path, not on CTRL-q — or the log rolls. Not blocking (datastore evidence is the primary standard), but stop citing completion lines as close evidence for CTRL-q runs; use PROC-gone + datastore mtime instead.
* **P10 — Terminal Journal entries are created EMPTY at launch+13 s and only filled when the session had content** (cron-0730: two empty entries vs smoke-sweep's 385 B tab-state JSON with scrollback). An empty entry is not a save failure by itself; check filesize/spent-times before calling it one. Also: Terminal launch attempt 2 never showed its process at +18 s — re-check ps before typing.

## P1 ROOT CAUSE — Journal list-view activation is broken (found cron-0530, ~06:00 PST)

**This blocks the "Reopen from Journal" column for ALL nine activities, not just Calculate.**
It is a real build bug with a deterministic traceback, so it is reported, not worked around
(rule 12: Sugar-source changes are the architect's).

Repro (this card, c89aaf11, boot 4d5dc54e): open the Journal (`<alt><shift>o` →
`handle_open_search` → `journalactivity.get_journal().show_journal()`; note the Journal is a
**shell view, not a sugar-launch bundle** — `sugar-launch org.laptop.JournalActivity` returns
"Cannot find … bundle"), then double-click any list row. `shell.log` gains, twice per
double-click:

```
Traceback (most recent call last):
  File "/usr/lib/python3.14/site-packages/jarabe/journal/listview.py", line 852, in __button_release_event_cb
  File "/usr/lib/python3.14/site-packages/gi/overrides/__init__.py", line 36, in __getattr__
  File "/usr/lib/python3.14/site-packages/gi/module.py", line 120, in __getattr__
AttributeError: 'gi.repository.Gtk' object has no attribute 'get_double_click_time'
```

Accompanied by two GI warnings from `gi/overrides/Gtk.py:1867`:
`g_value_type_compatible: assertion 'src_type' failed` and
`unable to set property 'buddy' of type 'PyObject' from value of type '(null)'`.

**Reading — and the culprit is OUR patch:** `patches/global/sugar3/0005-Journal-title-edit-
reversible-and-dblclick-activates.patch` (the D9 fix, applied to v02/v02chat under A-37's
approval; upstream-drafts copy 0003-... carries the same line) introduced this call. Its part 2
defers the forced rename by "one double-click interval" via `Gtk.get_double_click_time()` —
a **GTK2-era function removed in GTK3** and absent from this build's GI introspection — so the
button-release handler raises before it can activate the row. The D9 fix itself killed Journal
activation: worse than the bug it fixed (which at least opened rows into title-edit mode).
GTK3's equivalent is the `gtk-double-click-time` property of `Gtk.Settings` (ms, default 400 —
exactly what `GLib.timeout_add` wants); the upstream-drafts copy needs the same correction if
it is ever sent. **The fix is a one-line change to our patch, but Sugar-source changes are the
architect's (rule 12): posted as a `[?]` question in HERMES-STATUS, not applied.**

This is consistent with the 12-13 P1 observations (single-click+Return and the arrow cell also
failing) — the whole list-view activation path is dead, which is why every prior "resume from
Journal" attempt stalled.

**A-54 verification (cron-0530, per architect note 5c5cb9e):** the card image ships `.pyc`
only (no `.py` sources), so A-54's `grep -c _title_editing journalactivity.py` was adapted to
the bytecode (identifiers survive in the constant pool):
`journalactivity.pyc` `_title_editing` count = **1** (fix part 1 present, as A-54 expected);
`listview.pyc` `get_double_click_time` count = **1** and `_rename_target` count = **1**
(fix part 2 present — and it is the buggy call itself, matching the traceback). So the fix IS
in `c89aaf11`, and reopen STILL fails on the real user path (double-click) → per A-54 item 3
this is a **new finding**: shell.log excerpt above + `[?]` question in HERMES-STATUS. P1 text
here matches the current card (not the old one).

**Consequence for the table:** the save side of every activity is verifiable server-side
(datastore entry on stop). The resume side cannot be proven through the Journal until this is
fixed. `sugar-launch <bundle>` launches a **fresh** instance (no Journal state hand-off), so it
is NOT a valid stand-in for "resume from Journal" — it proves launch, not resume.

## Also queued on the card lane (A-48 list leftovers, after/alongside C3+)

* **Memorize speaks:** espeak pipeline PLAYING + ALSA playback state (espeak IS in v02chat;
  `aplay -l` = CS5535 card 0 confirmed in the smoke run). Fold into the Memorize row or do
  separately — one line of evidence either way. NOT done this run (next run).
* **Chat services — DONE (cron-0530): PASS.** Session-bus ListNames shows
  `org.freedesktop.Telepathy.MissionControl5`, `.AccountManager`, `.ChannelDispatcher`,
  `.Client.Sugar`, `.ConnectionManager.salut` and a live
  `.Connection.salut.local_xmpp._397b12892`; procs `mission-control-5` (660) +
  `telepathy-salut` (662) up. **gabble** is not running but is D-Bus-**activatable**
  (`ListActivatableNames` has `…ConnectionManager.gabble`;
  `/usr/share/dbus-1/services/org.freedesktop.Telepathy.ConnectionManager.gabble.service` and
  `/usr/lib/telepathy/gabble-0` present) — Telepathy CMs start lazily, so "registered/available"
  is satisfied. A-48 item 4's service check = met.
* **C7d** (working injected clicks) and **C7(c)** (Wi-Fi join with A-43 evidence) remain per A-51.

## Progress log

* **cron-0530 (~05:30–06:10 PST):** lock taken 05:33 (cron-0530, 40-min TTL, renewed once),
  released at run end. **Calculate row filled** (launch/change/stop/save all evidenced above;
  resume blocked — P1). **P1 ROOT-CAUSED** (§P1-RC above): `listview.py:852` calls
  `Gtk.get_double_click_time()`, absent from this build's GI → every Journal list-row activation
  raises AttributeError → the resume column is blocked for ALL activities until the architect
  fixes jarabe. Question posted in HERMES-STATUS under "Questions for the architect".
  **Chat services check = PASS** (above). Card left clean: 0 activity procs/windows, home view,
  the stale Journal window as found (it was open at handoff; `show_journal()` only resized it).
  Other seven activities NOT attempted this run — they would hit the identical resume wall;
  their save sides can still be done without the Journal if the architect wants partial rows.

* **cron-0530 anomalies (for the architect, one line each):**
  * **F2 — search-field launch unreliable:** typed "Calculate" into the home-view search field
    (camera-confirmed: text in field, filter engaged, icons dimmed) + Return → NO launch, no
    shell.log entry, no proc. Launch only happened via the icon-click/sugar-launch path
    (ambiguous behind a harness timeout; shell.log then shows
    `Launcher was not registered for a3e3cca2…` at 13:49:30). The pass3 recipe's Return step
    did not fire this run — treat "typed + Return" as unproven on this card; verify with
    xwaitwin every time.
  * **F3 — WM_DELETE_WINDOW ignored:** `xclose.py` sent DELETE to the stale Journal window AND
    to a fresh Calculate instance; both printed STILL-THERE (proc survived). CTRL-q closed
    Calculate both times. xclose.py's "normal close path" assumption does not hold on this
    build for these windows.
  * **F4 — frame/user menu opened by itself:** after the first CTRL-q stop, the home view showed
    the "OLPC user" menu (Shutdown/Restart/Logout/…) open over the center icon; no click was
    injected between the stop and the still. Closed with Escape; card verified clean after.
    Cause unknown — noting it because a spontaneous Shutdown menu is not benign.
  * **F5 — no completion log line:** the stopped Calculate (pid 2664) left NO new
    "Normal successful completion" line in org.laptop.Calculate-1.log (the smoke-sweep run's
    pid 927 line is the only one). Stop was still verifiable via proc+window+datastore.

* **cron-0500 (~05:25 PST):** lock taken and released (card free at handoff); card verified at
  rest (0 activity windows, Sugar healthy, one stale Journal window noted); skeleton + recipes +
  pitfalls written. No round trip attempted this run (context budget spent on A-53 item 1, which
  is DONE and proven). Next run: start with Calculate (easiest proven path), then Write, then
  Paint/Maze; take a fresh lock at the start; fill the table rows with evidence as you go and
  push after each ticked row.