# TurtleBlocks launch on the fresh VM pair — NO crash; Telepathy ActivityProperties is NotAvailable

Run: 2026-12-31 ~05:38 PST, guest **B** (`n46-vm-b`, ssh port 2247), kernel
`6.18.70-olpcmodern`, `-m 384`. Pair restarted fresh ~04:01 (A-429 §4).
Single-launch observation for the N49 "TurtleBlocks start/crash evidence" item.

## Method (N49 re-measure discipline §4)

- Home view via **F3**, then **list view** (toolbar radio), launched TurtleBlocks by
  double-clicking its list row at (278, 480) with XTEST — **no AT-SPI client connected
  while firing**. t0 = `1798724326.767` (the double-click).
- `dbus-monitor --session` ran the whole time (`tb-mon.sh`, pty wrapper, per-line epoch
  stamps — the guest has no `stdbuf`/`script`/`unbuffer`).
- Launcher: `sugar-activity3` (pid 2398) -> zygote child (pid 2399) -> activity on the
  bus as `:1.22`; jarabe (the shell) is `:1.4`; `telepathy-salut` is `:1.8` (pid 390).

## Result

1. **NO crash.** The 12-30 TurtleBlocks crash (`StopButton` AttributeError in
   `__init__`, before the window) did **not** reproduce. The activity came up, its window
   opened (full Turtle Art canvas: block palette, start block, turtle cursor — no error
   dialog; see `0538-n49-b-post-turtleblocks-window.png`), and it was still running ~15
   minutes later. It acquired its own bus name:
   `org.laptop.Activity7c994d03…` -> owned by `:1.22`.
2. **No unanswered calls.** 63 method calls in the capture, 58 answered (return or error),
   **0 left unanswered**. The 12-30 "swallowed NoReply" does not show up as silence here.
3. **But three instant errors at launch** (all replied within ~1 ms — the "immediate: the
   other side is dead" branch, not a 25 s timeout):
   - jarabe `:1.4` -> bus: `GetNameOwner org.laptop.Activity7c994d03…` ->
     `DBus.Error.NameHasNoOwner` (the activity had not taken its name yet).
   - jarabe `:1.4` -> bus: `StartServiceByName org.laptop.Activity7c994d03…` ->
     **`DBus.Error.ServiceUnknown`** — "was not provided by any .service files". jarabe
     could not D-Bus-activate the activity's name. Not fatal: the activity then took the
     name directly, so the launch completed.
   - activity `:1.22` -> salut `:1.8`: `GetActivity` on
     `/org/freedesktop/Telepathy/Connection/salut/local_xmpp/decca7bf…`, interface
     **`org.laptop.Telepathy.ActivityProperties`** -> **`Telepathy.Error.NotAvailable`**
     (instant, 0.7 ms).
4. **The Telepathy ActivityProperties service is not running.** The well-known name
   `org.laptop.Telepathy.ActivityProperties` has **no owner** — confirmed both at launch
   and again ~05:50 (`GetNameOwner` -> `NameHasNoOwner`). `telepathy-salut` (pid 390) is
   alive and answers jarabe on the connection path, but Sugar's `ActivityProperties`
   interface on top of it is NotAvailable / unowned.

## Interpretation (updated after architect note A-432, 05:52 PST)

- **A-432 landed after this launch and corrects the framing.** It establishes that the
  N49 "join wall" was the **wrong screen**: F2 = Group (friends only — these two XOs are
  not friends, so each sees only itself there), **F1 = Neighborhood**. "NOTHING IS BROKEN."
  So the `ActivityProperties` NotAvailable seen here must **not** be read as the cause of a
  join wall — there was no real join wall.
- Per A-432 §2, "B without a channel is right as long as B hasn't joined." The
  `org.laptop.Telepathy.ActivityProperties` -> NotAvailable / no-owner observed at launch is
  therefore consistent with a **pre-join** state (no Telepathy channel is established until
  an XO actually joins), not a fault in the sharing stack.
- The durable TurtleBlocks finding from this run stands on its own: **the activity launches
  and its window opens; the 12-30 pre-window crash (`StopButton` AttributeError) did NOT
  reproduce on the fresh pair.** The 12-30 "swallowed NoReply" does not appear as silence —
  every call was answered (three with instant errors, above).
- jarabe's `StartServiceByName` -> ServiceUnknown is benign: the activity takes its
  `org.laptop.Activity<id>` name directly, so the launch completes regardless.
- Per rule 7 / A-429 §6 / rule 12 nothing was patched.

## Caveats — what is NOT established

- Single launch (the "three tries per start" protocol in A-429 §4 was for the Calculate
  join test; this row is the TurtleBlocks start/crash evidence).
- Whether `org.laptop.Telepathy.ActivityProperties` *should* be running at launch (by
  design) or is a fault — not established; why it is absent is not root-caused.
- Exact window-appear time is not cleanly bracketed: one AT-SPI read at t+2:49 caught the
  activity mid-init (the `impl_GetExtents` ATK assertions are probe artefacts); window +
  a11y frame present by t+4–7 min. The dbus burst completed at t+5.6 s.
- The `CRITICAL impl_GetExtents` lines in the activity log are artefacts of my own AT-SPI
  probes (their timestamps match my dumps), not activity errors.
- Share/join was NOT tested (join side is BLOCKED pending the architect's decision).

## Evidence (this directory)

- `0538-dbus-mon-tb.txt` — full timestamped session-bus capture (launch burst + tail = my
  later probes; the +546 s line is my own `GetNameOwner` confirming ActivityProperties is
  still unowned).
- `0538-dbus-analyse.txt` / `0538-dbus-analyse.py` — unanswered-call analysis + the
  script that reproduces it.
- `0538-state-snapshot.txt` — ps, activity log, AT-SPI frame dump.
- `0538-TurtleArtActivity.log` — activity log (zygote hit, rfid SyntaxWarning, probe
  CRITICALs).
- `0538-n49-b-pre-listview.png` / `0538-n49-b-post-turtleblocks-window.png` — screen
  before launch (list view) and after (TurtleBlocks window).
- `0538-tb-mon.sh` — the dbus-monitor wrapper (pty + per-line timestamps).