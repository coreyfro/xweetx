# N49 evidence — 2026-12-31 clean re-measure (PARTIAL, run interrupted)

State when the 02:20 run found this directory: uncommitted, from the run that
started N49 at ~01:40 and stopped mid-task (no status entry was written).
Committed here as-found; nothing was re-measured or altered by the 02:20 run.

## Done (3 of 5 activities)

- **Paint** (`paint/`): verdict WRITTEN — SHARE NOT POSSIBLE. The image's
  Paint bundle declares `max_participants = 1`, so sugar-toolkit-gtk3's
  ShareButton is insensitive by design (`widgets.py:152-153`). AT-SPI +
  XTEST-click evidence; `a-paint-findings.md`.
- **TurtleBlocks** (`turtleblocks/`): verdict WRITTEN — ACTIVITY DOES NOT
  START, crash before any window, sharing moot. Mechanism pinned: swallowed
  D-Bus NoReply in `TurtleArtActivity.__init__` → `_stop_buttons` never
  created → `StopButton` registration raises AttributeError → process dies.
  This is A-226's "TurtleBlocks end-to-end fail", now with the mechanism;
  fix options listed for the architect (rule 12), no change made.
  `a-tb-findings.md` + `a-tb-crash-traceback.txt` (reproduced twice).
- **Calculate** (`calculate/`): SIX screenshots of a full pass (base,
  toolbar open, share fired, digits typed on A, B joined, B after typing) —
  **verdict NOT yet written** (the interrupted run did not reach it).

## Not done (2 of 5)

- **Memorize** (`memorize/`): directory empty — not started.
- **Read** (`read/`): directory empty — not started. (A-226: its salut
  stream-tube / SocketAccessControl.LOCALHOST dig also not started.)

## Not done (overall)

- The one-line-per-activity table for D85, and the members+tubes walk
  captures for the sharing rows, are NOT drafted yet.
- Guest pair: n46-vm-a/b on smarty, up since 12-28 (SSH hostfwd 2246/2247).
  The 01:20 status says Memorize was left open on A during the 12-30
  morning run; whether that survived into this directory's session is
  unrecorded — re-measure from a clean pair per n49-progress-2026-12-30.md §4.