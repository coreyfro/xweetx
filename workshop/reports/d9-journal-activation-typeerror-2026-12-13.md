# D9 — Journal activation TypeError: root cause + draft patch

**Date:** 2026-12-13 ~11:55 PST · **Run:** cron-1130 · **Item:** Instruction 43 D9
**Desk lane only** (card lane was held by cron-1030, which had already taken the
C3 Chat round trip and moved to C4; nothing on the card was touched this run).

## The bug, as observed (09:45 run, workshop/reports/c3-card-roundtrips-2026-12-13.md)

In a long-running Journal instance on v0.1: double-clicking a Journal row lands in
title-edit mode instead of opening the entry; `Return` and arrow keys are inert;
shell.log fills with `TypeError: nothing connected to <bound method
JournalActivity.__key_press_event_cb ...>` at `jarabe/journal/journalactivity.py:485
__title_edit_started_cb`. Manual `sugar-launch <bundle>` works instantly. A fresh
Journal instance works (the 01:15 Calculate click+Return PASS).

## Root cause — two defects in one chain

Source: sugar3 0.122 (`output/xo1-v02/build/sugar3-0.122/src/jarabe/journal/`).
Both files are **byte-identical to sugarlabs/sugar master** as fetched today
(`diff -q` clean against raw.githubusercontent master), so this is live upstream.

### Defect 1 — the key-handler suspend is one-way (journalactivity.py)

- `__init__` connects `key-press-event` → `__key_press_event_cb` exactly once
  (line 220). That handler is the Journal's whole keyboard surface: Up/Down focus,
  Escape clears query, Ctrl-F search, Left back from Detail, **Return resumes**
  (Detail view), per its docstring.
- `__title_edit_started_cb` (line 484) does:
  `self.disconnect_by_func(self.__key_press_event_cb)` — mute the handler while
  the title cell is edited, so keystrokes don't fire Journal shortcuts.
- **Nothing ever restores it.** `__title_edit_finished_cb` (487) only writes the
  new title back to the model. And the common exits emit *no signal at all*:
  - edit **cancelled** (Escape, focus loss) → listview `__editing_canceled_cb`
    just sets `editable = False`;
  - edit **committed with no change** (Return on an untouched title — the normal
    "I double-clicked to open it" outcome) → `__cell_title_edited_cb` line 856
    `if old_text != new_text:` is false → no `title-edit-finished`.
- So after the **first** title-edit-started of an instance's life, the Journal has
  no Return/arrows/Ctrl-F/Escape handling — permanently. That is the "long-running
  instance" degradation: it is not age, it is *the first title-column click*.
  The 09:45 run's own proven mechanic ("single click on the title selects the
  row") was already degrading the instance mid-test.

### The raising call (what shell.log shows)

The **second** `title-edit-started` runs `disconnect_by_func` again on the already
removed handler → PyGObject calls `g_signal_handler_disconnect()` with a dead
handler id → raises `TypeError: nothing connected to <bound method ...>`. Every
further dclick repeats it: the repeated identical TypeErrors, always at line 485.
(There is no sid bookkeeping anywhere: grep confirms one connect at 220, one
`disconnect_by_func` at 485, and the other `disconnect` at 252 is the unrelated
`realize` sid.)

### Defect 2 — what makes dclicks enter title edit at all (listview.py)

`__button_release_event_cb` (line 806): on **every button release over the title
column** — no single/double-click distinction, no "already selected" guard — it
sets `cell_title.props.editable = model.is_editable(metadata)` and, because
`is_editable()` (model.py:939) returns True for every entry on the internal
datastore (`mountpoint == '/'`), emits `title-edit-started` and calls
`set_cursor_on_cell(..., start_editing=True)`. So:

1. First click on a row title → release → edit mode starts **and** the key
   handler is disconnected (defect 1 fires).
2. The second click of a double-click lands in the editing cell / on the dead
   keyboard path instead of activating the entry → "dclick lands in title edit".
3. Why Return then did nothing either: the listview's own Return-to-resume path
   (`_key_press_event_cb`, line 754) requires `tree_view.has_focus()` — during
   (or after) the aborted edit, focus sits on the cell editor or nowhere, so that
   path is gated out too; and the activity-level handler that could have grabbed
   focus back is the one defect 1 disconnected.

### Why a fresh session avoids it

A fresh instance has `_key_press_event_cb` still connected and no edit started —
everything works until the first title-column click. Manual `sugar-launch` bypasses
the Journal UI entirely. Both match the observations exactly.

## Draft patch (do NOT apply — architect's call)

`patches/upstream-drafts/0003-Journal-title-edit-reversible-and-dblclick-activates.patch`

1. **journalactivity.py — reversible mute.** `_title_editing` flag set in
   `__title_edit_started_cb`, cleared in `__title_edit_finished_cb` and in a new
   `__title_edit_canceled_cb`; `__key_press_event_cb` early-returns while set.
   No disconnect at all → the TypeError becomes impossible and the dead-keyboard
   state cannot persist.
2. **listview.py — every exit path signals, and dclick activates.**
   - new `title-edit-canceled` signal, emitted from `__editing_canceled_cb` and
     from the no-change commit branch of `__cell_title_edited_cb`;
   - the forced rename on title-column release is **deferred** by one
     `Gtk.get_double_click_time()` interval; any new button press cancels the
     pending rename, so a double-click's second press kills it and the dclick
     falls through to normal activation/selection. Click-again-to-rename (two
     slow separate clicks) still renames, preserving the classic Journal affordance.

Verification done here: patch applies clean (`patch -p1 --dry-run`) to pristine
0.122 sources; both patched files pass `python3 -m py_compile`. Not built into an
image, not run on the card — applying it to the image is an architect decision
(rule 12), and C7's v0.2-pre card is where it would be exercised.

## Relation to cron-1030's workaround

cron-1030's lock note says the C3 Chat reopen passed "via workaround" — consistent
with the analysis above: a fresh Journal (or a view toggle) re-arms the event
wiring, so the reopen half can pass *around* the bug. With this patch the
workaround should not be needed; worth re-running C3 cleanly on v0.2 if the
architect takes the patch.

## Open questions for the architect

1. **Dclick on the title cell after this patch selects but does not open** —
   activation stays on the icon cell / detail cell / Return, matching Sugar's
   documented model. If dclick-on-title should also resume, that is a one-line
   addition in `_button_press_event_cb` (emit detail-clicked/activate on
   DOUBLE_BUTTON_PRESS over the title column) — your call, it's a UX choice.
2. **The deferred-rename timer** uses `Gtk.get_double_click_time()` (~400 ms).
   Rename therefore starts a third of a second later than today. Acceptable?
3. This is a real **v0.2 bug** independent of our tree: every user click on a
   title column silently kills the Journal's keyboard shortcuts for the session.
   Proposing it for the v0.2 bug list alongside the Wi-Fi dialog stall (C1 item 3).