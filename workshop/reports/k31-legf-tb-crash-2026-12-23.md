# K31 leg-(f) finding — TurtleBlocks cannot run ANY program on this image (2026-12-23)

> **RESOLVED — A-224 ruled option A (fix), 2026-12-23.** Patch `0002-Use-ast.Constant…` rides the
> N54 respin. On-card proof on `.152` PASSED: with the three patched files hot-applied, `000-k31.tb`
> ran end-to-end and drew a full circle on Python 3.14; zero tracebacks across 5 runs; card restored
> to originals (hash-verified). N54 build launched on smarty (tree `8ab867b`, log
> `n54-v02chat-20261223T112616Z.log`). Full detail: `workshop/reports/HERMES-STATUS.md` cron-0200 part 3.
> The run-907 anomaly (loaded + Run clicked, nothing drew, no traceback) is open but is NOT a
> 3.14/patch issue — float literals are covered by the native test.

Run: cron-0200. Card: `.152` (lock `cron-0200`, ttl 180). All evidence paths below are on the
card unless stated. Harness: `~/k31/k31-tb-gallery-run.sh` v8 (runner sha `faf625f7…`), batch
`~/k31/k31-tb-batch.sh`; results `~/k31/f/tb-results.csv`, per-run logs `~/k31/f/tb-g-launch-{1,2,3}.log`,
console `~/k31/f/tb-batch-console.log`.

## 1. What leg (f) requires

Per the K31 row + A-221: TurtleBlocks runs a fixed program (`repeat 360: forward 5, right 1`),
wall-clock time from start to finish, 3 runs, at each depth. The spec's "type a fixed program" is
not possible — this TB generation has no text command line (cron-2300 adaptation, recorded): the
harness loads `samples/000-k31.tb` (card-03's exact block structure with repeat 360 / forward 5 /
right 1; thumbnail copied so it sorts first in TB's own "Load example" gallery), then clicks Run
(Atspi-located buttons) and measures Run-click → framebuffer-stable.

## 2. The v8 batch ran clean mechanically — and every run crashed the program

`tb-results.csv` (all 3 runs): `status=OK`, wall_s **7.31 / 6.79 / 6.82**, n_changed **2 / 2 / 2**.
Every mechanical stage passed: TB process up, "Load example" HIT, gallery rendered (fb diffs
90k–642k, 119 icon nodes), cell 1 at (362,418) inside the 600×450 viewport, **program loaded on
attempt 1** (post-load fb diff 174,256 — identical all 3 runs; the loaded stack vision-verified as
exactly repeat 360 → forward 5, right 1), "Run" HIT at (420,0) 69×69, clicked.

But the three numbers above are the signature of a CRASH, not an animation:

- **7 s wall** is click→UI-settle time, not drawing time (360 steps of forward+right cannot draw
  in 7 s at TB's step rate with only 2 changed samples).
- **n_changed=2**: two framebuffer transitions after the Run click, then stable — no sustained
  change of a drawing.
- **Final frames (vision-checked)**: run 1's final frame = **empty light-blue canvas, no turtle
  trace, no block stack** (`tb-final-v8-1.png`, agent scratch; the raw is `~/k31/f/tb-g-final-1.raw`).
  A completed or partially completed spiral would be visible; even an idle-but-loaded TB would
  still show the stack.
- **The launch logs contain the reason — all three runs:**

```
File "/usr/share/sugar/activities/TurtleBlocks.activity/TurtleArt/talogo.py", line 627, in doevalstep
File "/usr/share/sugar/activities/TurtleBlocks.activity/TurtleArt/talogo.py", line 587, in _evalsym
File "/usr/share/sugar/activities/TurtleBlocks.activity/TurtleArt/talogo.py", line 459, in icall
File "/usr/share/sugar/activities/TurtleBlocks.activity/TurtleArt/taprimitive.py", line 287, in __call__
File "/usr/share/sugar/activities/TurtleBlocks.activity/TurtleArt/taprimitive.py", line 205, in fill_slots
File "/usr/share/sugar/activities/TurtleBlocks.activity/TurtleArt/taprimitive.py", line 1013, in fill
    arg_types = get_type(argument)[0]
File "/usr/share/sugar/activities/TurtleBlocks.activity/TurtleArt/tatype.py", line 125, in get_type
    elif isinstance(x, ast.Num):
AttributeError: module 'ast' has no attribute 'Num'
```

(`grep -c "ast.Num"` = 2 in each of `tb-g-launch-1.log`, `-2.log`, `-3.log` — identical crash,
three independent runs. An identical traceback also appears after an earlier debug-era launch
(07:02 UTC), i.e. it predates the v8 batch.)

## 3. Root cause

`ast.Num` (and `ast.Str`) were deprecated in Python 3.8 and **removed in Python 3.12**. This image
ships **Python 3.14** (the modern Sugar track: Sugar 0.122 on 3.14). TurtleBlocks v220
(`sugar-activity-turtleart`, SITE `github.com/sugarlabs/turtleart-activity.git`, tarball dated
Sep 2019) calls `isinstance(x, ast.Num)` in `tatatype.py get_type()` — evaluated while filling the
slots of the FIRST primitive with a numeric argument (here `repeat 360`), so **any program with
numeric blocks crashes at execution start, before anything is drawn**. The activity itself launches
fine (leg-c-style launch timing works); only program EXECUTION is dead.

Scope — every `ast.Num`/`ast.Str` site in the shipped v220 tree (extracted from
`dl/sugar-activity-turtleart/sugar-activity-turtleart-v220-git4.tar.gz` on smarty):

| File:line | Use | Effect on 3.12+ |
|---|---|---|
| `TurtleArt/tatype.py:125` | `isinstance(x, ast.Num)` | **AttributeError — the observed crash** |
| `TurtleArt/tatype.py:127` | `isinstance(x, ast.Str)` | same, for string slots |
| `TurtleArt/taprimitive.py:486` | `ast.Num(n=0)` constructor | AttributeError when reached |
| `TurtleArt/taprimitive.py:526` | `isinstance(new_arg_asts[0], ast.Str)` | same, when reached |
| `TurtleArt/taprimitive.py:1212` | `return ast.Num(n=value)` constructor | same, when reached |
| `TurtleArt/taprimitive.py:1215` | `return ast.Str(value)` constructor | same, when reached |

**Upstream status (checked 2026-12-23):** Sugar Labs' current `turtleart-activity` master still
has the same code — `TurtleArt/tatype.py` line 125 is `elif isinstance(x, ast.Num):` (GitHub API,
blob sha `de68c8fa…`, 15,996 B). **No upstream fix to cherry-pick**; any fix is ours.

## 4. Impact on v0.1

- TurtleBlocks is **one of the nine shipped activities** and is listed as working in
  `docs/release/v0.1-RELEASE-PAGE.md` ("What's on the card"). It launches; a child who builds or
  loads any program and presses Run gets nothing — the turtle never moves, the canvas stays empty.
- The hand test does NOT cover TB program execution (lines 1–10 cover launch/resume/keys/kernel),
  so the owner's O14 run will not catch this.
- The first cut's release notes/page make no TB-execution claim, so no shipped CLAIM is false —
  but the activity is effectively non-functional, which a child would experience as broken.
- Not a harness artifact: the crash is inside the activity's own code on the standard execution
  path, reproduced 3× with identical stack traces.

## 5. Options for the architect (ruling asked — nothing staged, nothing changed)

Per A-216 precedent ("report with the smallest fix and ask before changing anything") and rule 12
(image/source changes are yours):

- **A — compat patch + respin (N54).** Minimal fix: replace the removed `ast.Num`/`ast.Str`
  checks with `ast.Constant` (on 3.8+ numeric/string literals parse as `ast.Constant`, whose
  `.value` recurses cleanly through `get_type`'s existing branches), and the `ast.Num(n=v)` /
  `ast.Str(v)` constructors with `ast.Constant(value=v)` — 6 sites across 2 files, all mechanical.
  Could be staged in `patches/ask/` for review (D71 pattern). Cost: a fresh respin (~2.5 h) +
  N51 re-cut (~15 min) + another identity refresh — tight but feasible before the 12-24 upload IF
  ruled on today. Optional strengthening first: prove the fix on the bench card before respinning
  (hot-patch the card's `.py` — the traceback shows sources are present on-card — rerun one TB
  run, vision-check the spiral, restore backups; ~30 min, reversible, my lane per A-217).
- **B — ship `651d816f` as-is + known-issue line.** Add TB to the known-warts list on the release
  page + notes ("TurtleBlocks launches but programs do not run — fixed in the next release").
  Zero schedule risk; the activity is visibly broken to a child who tries it.
- **C — drop the TB mention from the page's activity list** (weakest: the activity IS on the card;
  hiding it misrepresents the product).

My measurement, not your decision: A is the only option that ships a working TB; the fix is small
and mechanical; the schedule cost is real but bounded. If the ruling is A, I will (on approval)
stage the patch in `patches/ask/` and optionally run the on-card proof first; if B, I will add the
known-issue lines to both drafts and leave the identities as they stand.

## 6. What this does NOT change

- The N53/N51-re-cut identities above are valid for whatever candidate ships (the re-cut is a
  function of the image bytes, not of this bug).
- The rest of K31: legs (a)(c)(d)(e) at depth 16 are done and unaffected; the Maze half of leg (f)
  is a C activity, unaffected by this Python bug (run next); leg (b) reboots and the depth-24
  phase proceed as planned. The TB leg stays BLOCKED pending the ruling.
- The v8 harness is sound: it did exactly its job — loaded the sample, ran it, measured, and
  captured the crash evidence. (History: v5→v7 had three harness bugs, all fixed and recorded in
  the cron-0000 status block; the v7-era results remain archived INVALID on the card,
  `tb-results-v7-invalid-sortbug.csv`.)