# K3 — TurtleBlocks change via the sample chooser: DONE — TB save row CLOSED

Run: cron-2130 (2026-12-14 ~21:40–21:58 PST). Task board row K3 (P1, CARD, 1 h, dep K13):
"Load example, pick a sample, Stop; the saved entry must differ from the 134 B baseline. Closes the
TB save row" (A-61). Card .152, bootid 4d5dc54e unchanged all run (uptime ~20 h at end); lock `apps`
"cron 2130 K3 TB sample-chooser change" taken ~21:41, released 21:56; identity per rule 8 OK
(i586 + /usr/sbin/xo-kernel + 192.168.3.152 on interface) before the first writing command. Every
card command went through the smarty hop (direct Pi→.152 ssh still refused; agent-key install =
owner O1). No NAND write, no card write, no owner step touched.

## 1. Result — the acceptance criterion

**NEW TB Journal entry `2b770b89-211c-4ba5-9227-609a048d2518` (shard `2b/`), 8,196 bytes,
mime `application/x-turtle-art`, activity `org.laptop.TurtleArtActivity`, activity_id
`0ff6fb2b98cce550b049dcbf9a0b209a2aa56262` (= this run's TB instance), title "TurtleBlocks
Activity", creation_time 1797313808 (05:50:08 UTC).** 8,196 B ≠ the 134 B baseline — and the
baseline entry `56/56cf391d-…` is intact and unmodified (re-checked: still 134 B, same mime).

Content head (the loaded sample program, NOT the baseline's start-block-only shape):

```
[[0, ["start", 21], 30, 550, [null, 164]],
[1, ["setxy2", 20], 1335, 731, [83, 5, 166, 6]],
[2, ["number", 20], 1449, 773, [5, null]],
[3, "xcor", 1449, 731, [5, null]],
...
[10, ["hat", 168], 33, 869, [null, 11, 70]],
[11, ["string", "next"], 94, 881, [10, null]],
...
[165?, ["string", "Click on the start block."], 136, 596, [164, null]],
[-1, ["turtle", "Yertle"], …], [-1, "_saved_font_scale", 0, 0, 2.0]]
```

A complete interactive sample (hat block "next", stack blocks, penup/pendown, setxy2 with
xcor/ycor reporters, the "Click on the start block." hint string). The entry's metadata preview
(300x225 PNG) shows the same program's blocks incl. "Click on the start block" / "Reset" —
evidence: workshop/reports/evidence/k3-5-journal-preview-of-loaded-sample.png.

**K3: DONE. The TB save row closes** (cron1030's `[!]` save side is superseded: F1 was the
misdecode, the change mechanism works, and the save differs from baseline exactly as the board
required).

## 2. The run, step by step

1. **Launch**: `sugar-launch org.laptop.TurtleBlocks` -> "Cannot find … bundle". **The bundle id
   on this build is `org.laptop.TurtleArtActivity`** (classic name; `.sugar/default/` carries the
   per-activity dir under it). Launch with that id: window 0xc00002 mapped, AID 0ff6fb2b…, pid
   6866, known-benign SESSION_MANAGER + "Launcher was not registered" artifacts.
2. **Baseline capture** (also the Dec-13 mush re-shoot K13 §4 folded into K3): full frame at
   32 bpp -> k3-1-tb-baseline-canvas.png — crisp TB: both toolbars fully legible, palette with
   forward/back/clean/left/right/set xy/set heading/xcor/ycor/heading, empty start block + turtle
   on canvas (the documented 134 B shape).
3. **Load example click** at (756,34) [AT-SPI 'Load example' @(722,0 69x69)]: **chooser opened on
   the FIRST try** — 5x4 visible thumbnail grid (panel @(300,369 600x450), scrollable layered pane
   3546x2238, 60 icons), captions on row 1 ("The turtle goes forward 100 steps.", French variant,
   …). Evidence: k3-2-after-loadexample-click.png. **F1 is dead: live click actuates the button.**
4. **First pick attempt MISSED**: dclick (300,415) — vision-estimated column-1 center — hit the
   12 px panel padding left of the first icon (AT-SPI: icon 1 @(312,381 100x75)). Chooser stayed
   open (k3-3-after-sample-pick.png). Lesson: use AT-SPI icon extents, not panel-geometry guesses.
5. **Pick #2 HIT**: dclick (362,418) = icon-1 center -> **chooser closed** (k3-4-sample-loaded.png).
   Canvas still LOOKS default — because the sample loads OFF-VIEWPORT (block x-coords 1335–1449+;
   drawing area 2400x1800 in a 1200x756 viewport, no auto-scroll). This fully explains Dec-13's
   "double-clicking a chooser icon closed it (load onto canvas unconfirmed — canvas stayed
   visually empty; the example may have loaded off-viewport)": the load happened, off-view.
6. **Stop** click at (1090,34) [AT-SPI 'Stop' @(1056,0 69x69)] at t=1797313805.991. TB then
   SAVED (entry creation_time 1797313808, +2.1 s) and EXITED — the follow-up xfocus+CTRL-q found
   the window already gone (BadWindow 0xc00002); no TB process remained (cron1030's post-save
   linger did NOT recur; no SIGTERM needed). jarabe logged the D-Bus disconnect
   (set_active() NoReply) at exit. Shell returned to the Journal/search view as before launch.

## 3. Findings for the record

- **F-1 (bundle id)**: TB's launchable bundle id here is `org.laptop.TurtleArtActivity`;
  `org.laptop.TurtleBlocks` does not resolve via the shell's GetBundlePath. Future TB runs
  (incl. the K10-era resume on the new card) must use the TurtleArtActivity id.
- **F-2 (off-viewport load UX wart)**: loading a sample does not scroll the canvas to the loaded
  blocks (they land at x≈1300+, viewport 0–1200). The user sees an apparently unchanged canvas.
  Not a save defect (the data is all there); a polish wart worth an architect glance, no action
  taken (rule 12 territory).
- **F-3 (chooser geometry)**: panel @(300,369 600x450) over a 3546x2238 scrollable icon layer;
  icons 100x75, row pitch 93 px (y 381, 474, …); only icons with x < 900 are on-screen. AT-SPI
  extents are the reliable click map (Dec-13's "toolbar positions not trustworthy" applies to
  NAME/role mapping, not to extents — extents proved exact for both the Load-example button and
  the icon).
- **Pitfalls added**: `xo-lock release` needs the NAME (`release apps`); datastore entries live at
  `datastore/<2-char shard>/<uuid>/{data,metadata/}` (find -maxdepth 2 misses them); card clock is
  UTC (mtime comparisons: use `ls -lat`, not local-date `-newermt`).
- Scratch left on card: /tmp/xwaitwin-k3.py (window waiter, piped from tools/xwaitwin.py, sha
  d8ca6acff7915963 both ends; harmless, vanishes on reboot — same treatment as K13's ctrlq).

## 4. Evidence

- workshop/reports/evidence/k3-1-tb-baseline-canvas.png (sha256[16] e8bef88d8730e06e) — pre-change canvas
- workshop/reports/evidence/k3-2-after-loadexample-click.png — chooser OPEN after (756,34)
- workshop/reports/evidence/k3-3-after-sample-pick.png — missed click (padding), chooser still open
- workshop/reports/evidence/k3-4-sample-loaded.png — chooser closed after icon-1 dclick (blocks off-view)
- workshop/reports/evidence/k3-5-journal-preview-of-loaded-sample.png — Journal preview of the saved entry
- workshop/reports/evidence/k3-full-atspi-tree.txt — full desktop AT-SPI walk during the run (chooser icons
  with extents; TB toolbar buttons incl. 'Stop' @(1056,0 69x69))
- Raw fb captures (4.3 MB each) left in ~/.hermes/cache/scratch (prunable); decoded PNGs are the
  durable record.

## 5. Card state at end of run

Lock free; bootid 4d5dc54e unchanged; TB process gone, window gone; focus back on Journal frame
(0x6000aa); baseline TB entry intact; one NEW TB entry (2b770b89, 8,196 B) — nothing pre-existing
modified; no leftover servers. Screen as found (search view).

## Row verdict

**K3 DONE** — Load example actuated (chooser opened first try), sample picked (icon-1 dclick via
AT-SPI extents), Stop clicked, TB exited and saved; the new entry (8,196 B, x-turtle-art, this
instance's AID, full sample program inside) differs from the 134 B baseline as required. TB save
row closed.