# cron-1030 run report — TurtleBlocks + Chat save-side rows: both `[!]`, three findings, baselines documented

**Run — 2026-12-14 ~10:30-11:15 PST (cron-1030).** Lanes per Instruction 43 / A-51. Docs unchanged since the
09:30 ack (A-56 pulled+acked there; `git pull` up-to-date at 10:30 and 11:12; check-mailbox 43 rc=1 quiet both
ends). Heartbeat stale since Dec 12 -> sole worker. smarty idle (no tmux, no model) at 10:31 and throughout.
Card (.152): bootid 4d5dc54e unchanged all run (no card write; the owner has NOT yet swapped to 43701aae),
lock free at 10:38 -> taken `apps` "cron 1030 C3+ TurtleBlocks save-side row" 10:38, renewed 11:03,
released as this run's last step. Session healthy throughout (Xorg + jarabe.main pid 248 + metacity).

**Headline: the two remaining open save-side rows (TurtleBlocks, Chat) are BOTH blocked today, and each block
is a finding the architect needs.** Calculate/Paint/Write/Maze rows are untouched and stand as recorded.
No row was forced to a verdict; rule 7 honored (two attempts per mechanism, then stop).

---

## TurtleBlocks row — `[!]` save side blocked on the change mechanism (rule 7 exhausted; Dec-13 Finding 2(c) still open)

What was attempted, in order:

1. **Launch** — sugar-launch fallback recipe: window 0xc00002 up in 12 s, AID d34e1e12…, pid 5226.
   Known-benign launch artifacts: SESSION_MANAGER warning + "Launcher was not registered for <AID>" in
   shell.log (same pattern as today's Paint/Write/Maze sugar-launch runs).
2. **Change attempt 1 — Load example via toolbar click:** clicked (756,34), the exact center of the AT-SPI
   'Load example' button @(722,0 69x69) (full tree: workshop/reports/evidence/cron1030-tb-atspi-full-tree.txt).
   Result: **chooser never built** — no IconView/scrolled-window node ever appears in TB's AT-SPI tree
   (`_create_store` demonstrably never ran), no traceback anywhere (activity stderr clean). Pointer motion
   DOES reach TB (GTK tooltip/hover-help rendered at that spot in capture 1).
3. **Change attempt 2 — same click repeated:** identical null result (tree re-dumped after; still no chooser).
4. **Change attempt 3 — Ctrl+V paste (a DIFFERENT mechanism, source-verified first):** TB registers
   `<Ctrl>v` -> `_paste_cb` -> `clipboard.wait_for_text()` -> `tw.process_data(data_from_string(text))`.
   The .tb sample files are exactly that text format (JSON block stack; `data_from_string` = plain
   json_load). Harness side proven working: /tmp/tb-clipowner.py served samples/card-01.tb (127 B) as the
   X CLIPBOARD selection (owner process alive + logged; workshop/reports/evidence/cron1030-tb-clipowner.log).
   Focus forced via /tmp/xfocus.py 0xc00002, then `key CTRL-v` delivered.
   **Result: TB's OWN paste path is broken in this build** — see Finding F2 below. No paste occurred.
5. **Stop** — xfocus + CTRL-q: window gone, Journal entry written at stop (56cf391d, 134 B — baseline shape
   below). **Process lingered** (sleeping, ppid 1) after window+save; SIGTERM'd by hand. Note for future runs.

### Finding F1 — TB toolbar buttons do not fire on XTEST clicks at their AT-SPI extents (re-confirms Dec-13 Finding 2, harder evidence)

- AT-SPI gives a clean, complete map today (row 1: unnamed, Edit(144,0), View(213,0), unnamed(282,0),
  Clean(351,0), Run(420,0), Step(489,0), Hide blocks(558,0), Help(627,0), spacer(696,0 26px),
  **Load example(722,0 69x69)**, spacer(791,0 265px), Stop(1056,0); row 2 y69-144: ten palette-category
  radios + trash(765,69)). All buttons same state set (sensitive/enabled).
- Clicks at the exact extents centers produce NO handler execution (tree proves `_create_store` never ran)
  and no error output.
- **The rendered toolbar does not match the AT-SPI extents:** high-res crop of (600,0)-(920,80)
  (workshop/reports/evidence/cron1030-tb-toolbar-render-vs-atspi.png) shows a block/stack glyph + orange rule +
  pencil/brush + hand glyph where AT-SPI places Help/Load-example/spacer. Consistent with Dec 13:
  "AT-SPI names/positions are NOT a reliable map of TB's toolbar"; icon-level pixel ID was already tried
  once and was "dithered 16bpp mush — inconclusive".
- Conclusion: the TB change mechanism remains unresolved for a third day. Per rule 7 + Dec-13 option (c),
  this is an architect decision point, not another bench attempt.

### Finding F2 — TB paste/copy path broken in the v02chat build (`Gtk.Clipboard()` without display context) — v0.1 candidate bug

Activity stderr at the exact moment of Ctrl+V (workshop/reports/evidence/cron1030-tb-launch-stderr.log):

```
(sugar-activity3:5226): Gdk-CRITICAL **: gdk_display_get_default_screen: assertion 'GDK_IS_DISPLAY (display)' failed
(sugar-activity3:5226): Gtk-CRITICAL **: gtk_invisible_new_for_screen: assertion 'GDK_IS_SCREEN (screen)' failed
(sugar-activity3:5226): Gtk-CRITICAL **: gtk_widget_add_events: assertion 'GTK_IS_WIDGET (widget)' failed
(sugar-activity3:5226): Gtk-CRITICAL **: gtk_selection_convert: assertion 'GTK_IS_WIDGET (widget)' failed
```

- `_paste_cb` (TurtleArtActivity.py) constructs `Gtk.Clipboard()` with no widget/display argument; under
  this build's PyGObject the object comes up display-less, the selection convert asserts out, and
  `wait_for_text()` returns nothing -> paste is a silent no-op. The keystroke DID reach TB (the CRITICALs
  are from TB's own handler code).
- Scope: every Ctrl+V / Paste-button use of TB on this image. The copy path uses the same constructor
  pattern (not exercised here). Whether ordinary users hit this depends on the same code path — it looks
  like a build/PyGObject-version interaction, not a harness artifact (the harness clipboard was proven
  healthy: owner served the selection, process alive, log confirms).
- Rule 12: any fix (patch to turtleart, dependency pin, or accept-as-wart) is the architect's call.

### TurtleBlocks baselines documented (for whoever re-runs this)

- **Unmodified-canvas save = 134 B**, mime `application/x-turtle-art` (entry 56/56cf391d, written at the
  CTRL-q stop; metadata activity_id matches the launch AID):
  `[[0, ["start", 0], 195, 195, [null, null]], [-1, ["turtle", "Yertle"], 0.0, 0.0, 0.0, 0, 50, 5], [-1, "_saved_font_scale", 0, 0, 2.0]]`
  -> TB launches with ONLY a start block + the default turtle ("Yertle"); the "row of yellow blocks" in
  captures is the palette strip, not canvas content. Any future TB save differing from this shape = proof
  of a change.
- Source-verified change paths that remain: (a) Load-example chooser IF its button can ever be actuated
  (F1 blocks it), (b) palette drag-to-canvas (failed Dec 13, mechanism unclear), (c) Ctrl+V paste (blocked
  by F2), (d) Journal load-project dialog (same chooser-class UI risk as (a)).
- Stop mechanics: CTRL-q closes the window and writes the Journal entry, but the activity process may
  linger (needs SIGTERM) — add to pitfalls if it repeats.

---

## Chat row — `[!]` blocked: no input surface (body does not render)

1. **Launch** — sugar-launch fallback: window 0xc00004 up in 12 s, AID 44fba1cb…, pid 5545. Services were
   verified up earlier today (A-48 item 4: MC5/AccountManager/ChannelDispatcher/Client.Sugar/salut on the
   bus; gabble D-Bus-activatable) — but NO account is configured on this card lane.
2. **Screen** — frame + top toolbar render; the body (y 69-900) is a uniform blank pale-blue field: no
   conversation panel, no contact list, no message-entry field. Two framebuffer captures ~2 min apart are
   **pixel-identical** (0 differing sampled bytes; workshop/reports/evidence/cron1030-chat-body-blank-{1,2}.png) ->
   not lazy rendering.
3. **AT-SPI** — sparse tree: frame + toolbar + one empty filler @(0,69 1200x831), NO body widgets;
   `impl_GetExtents: assertion 'ATK_IS_COMPONENT (user_data)' failed` CRITICALs while probing
   (same signature as 12-13's Chat probes). No entry-field extents exist to click.
4. The 12-13 Chat tree (richer: bottom text node (150,819 900x75) etc.) came from the OLD v0.2-pre image;
   today's live tree contradicts it, so blind-clicking the old coordinates was rejected (the Terminal row
   already showed what typing into a void produces: empty entries, `[!]`).
5. **Stop** — xfocus + CTRL-q: clean exit (process gone). Chat's empty-conversation save-on-stop baseline:
   entry b0/b060e740, data = `Dec 14 19:01:48\t\t\n` (18 B), activity org.laptop.Chat.

### Finding F3 — Chat body does not render on v02chat: expected no-account state, or regression?

Two readings, indistinguishable from the outside: **(a)** with no telepathy account configured, Chat shows
a blank body by design (UI appears only after account/contact selection); **(b)** a rendering regression in
this build — same lineage as the v0.2-pre dead-UI/WM-registration family (C7(c) findings), though here the
frame and toolbar DO render and XTEST input delivery to other activities works. Disentangling needs either
an account on the card lane or a source review — architect's call (rule 12). Until then the Chat row cannot
produce a "change", and any Chat UI-flow test (D3-via-UI included) stays blocked on this card.

---

## Card state at end of run

- Lock `apps` released (this run's last step). Bootid unchanged 4d5dc54e; uptime ~9.7 h; no card write all run.
- Everything I started is stopped: clip-owner killed, TB SIGTERM'd (after its save), Chat exited cleanly.
  Session healthy (Xorg + jarabe + metacity). No servers listening. Card /tmp scratch files left
  (tb-row-probe.py, tb-states.py, tb-clipowner.py, fb raws, tree dumps — harmless, vanish on reboot;
  archived copies in workshop/reports/evidence/).
- Datastore now carries: TB entries d0f37e4b + 66e7073f (smoke-era) + 56cf391d (this run's stop-save,
  baseline shape above); Chat b060e740 (this run's empty stop-save). All as-found semantics preserved.

## Questions for the architect

- **Q1 (F2):** TB's paste path is broken in the v02chat build (`Gtk.Clipboard()` display-less ctor ->
  silent no-op). Patch via our sugar3/turtleart patch set, pin/adjust the dependency, or accept as an
  upstream wart? Affects TB copy/paste generally.
- **Q2 (F1 + Dec-13 Finding 2(c)):** with the toolbar un-actuable by XTEST and paste broken, is the TB
  round-trip worth more bench time? Proposal: mark the TB change mechanism architect-blocked; the resume
  half is moot until the new card anyway.
- **Q3 (F3):** Chat blank body — expected no-account state or regression? Should the card lane have a
  telepathy account configured for v0.1 testing (who provides it: owner step?)?

## A-57 rebuild — completed inside this run (~19:08-19:12 UTC)

A-57 (c5dfa79) landed mid-run answering the 09:30 `[?]`: **yes, rebuild xo4v02 with the fixed patch.**
Executed immediately (smarty idle; no tmux, no model):

1. Mirror synced to 8b460ed via git bundle over SSH (smarty has no github auth).
2. `~/launch-xo4v02-rebuild.sh` (A-55 process fix: steps+flavour in the file, cat'd before launch,
   stale-tree grep guard) in tmux `xo4v02-rebuild`; log
   `~/Build/Apps/build-logs/xo4v02-rebuild-a57-20261214.log`.
3. `sugar3-dirclean` removed `output/xo4-v02/build/sugar3-0.122`; incremental `build-xo4.sh v02`
   DEDICATED=1 rebuilt in ~24 s; check-elf gate **PASS** (536 ELF files, 0 newer-than-ARMv7).
4. `mk-xo4-sdimage.sh` regenerated the image — first attempt passed the args reversed (usage is
   `mk-xo4-sdimage.sh BUILDROOT_DIR [FLAVOUR]`); fixed in the launcher on smarty, rerun clean.
5. **New image: `output/sdimage-xo4v02/beetx-v02-xo4.img`, 2,017,460,224 B, sha256
   `06491f015dca0ddb3c468c6a41247a7123b3d02f3fc110c46df0c3b157f3d4f1`** (+ SHA256SUMS +
   BOOTFILES.sha256). Supersedes `ea9f4e59…` (replaced on smarty by the regen).
6. **Verification (A-57's ask):** `jarabe/journal/listview.pyc` — fixed string `gtk-double-click-time`
   ×1, broken `get_double_click_time` ×0 in the target tree; `strings` on the img itself: ×7 hits.
7. Owner line (workshop/XO4-BOOT-CHECKLIST.md second-card paragraph) + workshop/STATUS.md updated; the
   "known wart" note is retired — the new image carries the fix. tmux session ended; smarty left idle.

## NEXT RUN

1. Mailbox first (tools/check-mailbox.sh 43): the xo4v02-rebuild `[?]` was ANSWERED mid-run by A-57
   (yes) and the rebuild is DONE+verified (section above) — look for answers to Q1/Q2/Q3 or new notes.
2. If the owner swapped the XO-1 card: identity per rule 8 vs 43701aae…, then the whole resume side unlocks
   (C3+ resume columns, P1 double-click end-to-end, Terminal retry, Read row) — that is the big queued item.
3. If neither: desk lane only (D-lane items are parked per A-51 until v0.1 done/blocked; v0.1 is neither —
   waiting on owner/architect answers). Best desk use: promote the cron1030 scratch tools (tb-row-probe.py,
   tb-states.py, tb-clipowner.py, fbcrop.py/fb2png.py fb-decode chain) into tools/ with headers, so the next
   card run doesn't rewrite them.
4. Any tree change -> bundle-sync the mirror (smarty has no github auth).