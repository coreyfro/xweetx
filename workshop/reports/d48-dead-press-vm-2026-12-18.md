# D48 — the dead press during a 2000-entry rebuild: consumed, not delayed; the shell is NOT frozen (VM)

**Task (card D48, per A-116):** "D46's open item: is the shell frozen early in a
2000-entry rebuild, or were the two presses only late? F1 then F3 queued behind a
busy main loop would end on Home and look like no response at all. On a D40-seeded
2000-entry VM boot: ONE F1 inside the churn window, then no keys for 20 s; time it
with the D46 timer. If the view changes late, find what holds jarabe's main loop:
inject a sitecustomize that calls `faulthandler.register(signal.SIGUSR1,
all_threads=True)` into the throwaway copy, send SIGUSR1 to jarabe 3 times during
the freeze, and name the frames. Report only." A-116 item 3 applied throughout:
pointer parked at (150, 150) before any press (hover-palette hypothesis).

**Date/run:** 2026-12-18 ~12:11–12:35 PST, cron-1200 run. VM-only (QEMU TCG on
smarty, `-snapshot` boots, display :17), labelled VM never card. Rule 12 respected:
no product/source change; harness-only.

## TL;DR — the answer

**Neither.** In two independent boots with a sole F1 inside the rebuild's
query-churn window:

1. **The shell is not frozen.** The main loop demonstrably keeps servicing work
   after the press: run 2 *completes drawing the Home icon ring 1.9 s after the
   press* (timer: 14-tile/~7.3k-px CHG; screenshot: 7 icons → full ring) and the
   search-field caret keeps blinking +3.0–+5.8 s after the press (run 2) /
   +4.4–+7.2 s (run 1). A held main loop produces neither.
2. **The press is not merely late either.** A queued F1, once processed, switches
   Home → Neighborhood (zoom_mesh); D46 measured post-churn presses switching at
   idle-class latency (onset 0.21–0.29 s). No view switch of any kind occurred in
   either run — not within the 20 s quiet window, not in the further ~15–30 s the
   timer kept running (run 1 observed to uptime ~53 s, run 2 to ~57 s; the rebuild
   finished inside both windows with flags set). The key event was **consumed/lost**,
   not delayed.
3. **D46's "two dead presses" reduce to one real dead press + one no-op.** D46
   pressed F1,F3 alternating: F1#1 died (no switch) → the view was still Home →
   F3#1 (zoom_home) was a **no-op by construction** (already Home) and could never
   show a change. The single-F1 design here removes that confound.
4. **The dead-press window IS the Home-draw window.** Both runs: the first rendered
   frame (black → Home chrome) lands at uptime ~15.6–17.5 s — i.e. at/after the
   rebuild trigger (~16.7–17.3 s) — and the Home icon ring then streams in through
   the DS query churn (run 2: partial ring at first frame, 7 of ~8 icons even at
   press+0.5 s, complete at press+1.9 s). There is no moment inside the churn
   window where Home is fully drawn and idle; a press there always lands while the
   shell is still rendering/intaking the DS result storm. This matches D46's
   candidate cause ("key events consumed/dropped while the shell processes the DS
   result storm") and is now n=3 dead presses total (D46 F1#1; run 1; run 2),
   zero false alarms from the timer side (both runs: gaps=0, maxgap ≤ 0.101 s).

**Phase 2 (faulthandler/SIGUSR1) not triggered.** The card conditions it on "the
view changes late"; no view change occurred, and the positive liveness evidence
(caret + post-press ring completion) says the loop is not the thing to name.
Pinning down *where* the key event vanishes would need key-event tracing inside
jarabe (e.g. logging at the keyhandler/GTK event-mask level) — out of D48's scope,
flagged for the architect as a possible new row.

## Method

Two boots of the same clean 2000-entry seed lineage
(`~/vxo-d40/rootfs.img.2000seed-1797610206`, rdump-verified **before each boot**:
2000 uuid entry dirs at `<hex2>/<uuid>`, no `index/`, no flags — the D43
lost-state lesson), fresh sparse working copy `~/vxo-d48` staged by run 1 and
re-used (rdump-gated) by run 2; `-snapshot` boots so the on-disk image is never
written. Host-side measurement exactly as D46: guest renders into smarty's Xvfb
`:17` via the A-88 bridge, F1 injected with XTEST into the same server (one
clock), `tools/d46-viewtimer.py` polling the root window at 0.1 s.

* **Run 1** (`~/d48-results/d48-20261218T201144Z`): timer started before the
  first frame; pointer parked at uptime ~14 (before='pointer at 600 450' — the
  screen centre, the default X pointer position); trigger detected at uptime
  16.74; **sole F1 at uptime 18.12** (+1.6 s after the trigger line, but only
  +0.26 s after the first rendered frame — see Harness note H1); 20 s quiet
  (shots at +0.5/1.5/3/6/10/15/20 s), timer kept running to uptime ~53.
* **Run 2** (`~/d48-results/d48b-20261218T202130Z`, D46 geometry): pointer parked
  at uptime 10.36 (**before** the first frame renders, so the pointer never rests
  on an icon while the view draws); gate on the first big frame CHG (uptime
  15.60); trigger line detected at uptime 17.57 (age 0 s); **sole F1 at uptime
  19.05** (+1.9 s after the trigger line, +3.45 s after the first frame, ring
  still incomplete); 20 s quiet, timer kept running to uptime ~57.

Pointer park (A-116 ③): `xo-xtest.py move 150 150`, verified with `pos`
(600,450 → 150,150 in both runs). Shots before/after parking; palette checked
in every shot (vision-verified, see Findings).

## Findings

1. **Run 1 timeline** (epochs; press = 1797624726.213, uptime 18.12):
   REF = black frame (hash `f878c2339d`); first frame = black → Home full-frame
   CHG at 725.952 (285/285 tiles, ~1.08M px; uptime ~17.5) + 11-tile trailing
   CHG at 726.052; **press at 726.213**; post-press: 2-tile CHGs at +3.34 s
   (~2.0k px) and +4.14 s (~928 px), caret-noise frames +4.4–+7.2 s (big=0),
   then stable. Timer: 407 polls, chg=10, big=4, gaps=0, maxgap=0.101.
   Shots at +0.5/+3/+20 s and post: **Home view, full ring, no palette, no
   window** throughout (vision-verified). The press produced no view change in
   the ~25 s observed.
2. **Run 2 timeline** (press = 1797625312.171, uptime 19.05): first frame at
   308.385 (uptime 15.60) = Home chrome + **partial** ring (vision: 3 glyphs
   centre-stacked, most of the canvas undrawn — the ring streams in); 20-tile
   (~9k px) ring-streaming CHG at 310.987 overlapping the trigger (DS log: 7×
   "Index updating, returning all entries" 310.96–311.42); **press at 312.171**
   with the ring still incomplete (vision at press+0.5 s: 7 icons, "mid-animation
   state"); ring completes at 314.090 (**+1.92 s after the press**; 14 tiles,
   ~7.3k px) and the search field loses focus at 314.691 (+2.52 s; 2 tiles,
   ~928 px — matches D46's "search-field focus loss" side observation); caret
   noise +3.0–+5.8 s; then fully stable Home for the remaining ~30 s. Timer:
   455 polls, chg=10, big=4, gaps=0, maxgap=0.101. Shots: parked-home (partial
   ring, no palette), t0.5 (7 icons, no palette), t3 (full ring, no palette,
   search **un**focused), t10 and post byte-identical in size (stable frame,
   no palette, no window). **No view switch — not late, not ever.**
3. **DS churn shape, both runs:** trigger line → 7 rapid "returning all entries"
   queries (~80 ms apart) → "returning an empty list" → 2 more "all entries";
   last churn line at uptime ~21.5 (run 1) / ~21.6 (run 2) = trigger+~4.8 s,
   matching D46's trigger+5.2 s band. The sole press fell inside this window in
   both runs. Rebuild end: flags=yes by uptime 52.9 (run 1) / 53.9 (run 2),
   end-check 0 in both (poll granularity 13 s; consistent with D47's ~20 s
   control-arm wall time).
4. **A-116 ③ (palette = hover) CONFIRMED as far as VM measurement goes:** with
   the pointer parked at (150, 150) from before the first frame, **no "Hermes"
   contact palette opened at any point in either run** — through press, quiet
   window, and post-rebuild shots (every shot vision-checked: none shows
   Shutdown/Restart/Logout/My Settings/Register). Contrast: D46 (pointer resting
   at the default centre 600,450, where the Home frame icon sits) saw the palette
   open after most presses. Both runs logged the default pointer position as
   (600, 450) before parking. The park-and-verify prescription works; recommend
   it stay in the harness for all future press-based rows.
5. **Entry-count scare resolved — no data loss.** Run 1's runtime evidence line
   `ls <datastore> | wc -l` = 260 (run 2: 261 at press/evidence/end-check) looks
   alarming against 2000 seeded entries, but the seeder lays entries out **sharded**
   (`<hex2>/<uuid>`): run 1's own rdump depth histogram puts all 2000 uuid dirs at
   depth 2 under `datastore/`, top level = 256 shard dirs + `checksums` (+ flags
   when present). The runtime count counts top-level siblings only (258 + flags ≈
   260/261). D47's `count-entries.sh` convention (mindepth 2 maxdepth 2) is the
   authoritative one. Post-run on-disk state: `-snapshot` boots, run 2's pre-boot
   rdump re-verified the clean 2000-entry state; the kept-aside seed original was
   never touched. **No entries lost in either run** (contrast: D47 §4.3's kill-hazard,
   which required an unclean kill — not present here).
6. **Search-field focus is not the blocker:** idle D46 Run A switched views fine
   with the search field focused; here the field was focused at press in both
   runs (caret visible in pre-press shots) and the press still died. Run 2's
   focus loss at press+2.5 s is a symptom of the same churn window, not a cause.

## Harness notes (for the next press-based row)

* **H1 — run 1's geometry flaw (self-found, fixed by run 2):** run 1 took REF
  before the first frame rendered (screen black; the 465-byte pre-park/parked
  PNGs are the proof) and pressed 0.26 s after the first frame — attribution
  between "churn" and "first-render" was muddied. Run 2 gates on the first big
  frame CHG before the trigger poll + press (D46 geometry: press ≈ trigger+2–4 s
  with Home rendered). Same dead-press result in both geometries → the conclusion
  does not depend on the exact press offset within the window.
* **H2 — first-frame timing is boot-variance-bound:** black → Home landed at
  uptime ~17.5 (run 1) / ~15.6 (run 2), i.e. right around the trigger in both.
  Any "press during rebuild" row must gate on the rendered frame, not on a fixed
  uptime, or it risks pressing a black screen (run 1) or missing the churn
  (late gates).
* **H3 — the timer's caret filter worked as designed** in both runs (big=0
  frames did not reset the stability clock; QUIET fired correctly across caret
  noise). No polling artifacts (gaps=0).
* **H4 — no shot covered run 2's 310.987 ring-streaming event** (it fell between
  parked-home and f1-t0.5); the event is characterised from the timer log alone.
  A future row wanting frame-level proof of ring streaming should shoot on CHG.

## Evidence

* Repo: `workshop/reports/d48-evidence/run1/` and `workshop/reports/d48-evidence/run2/` — each with
  `driver.log`, `timer.log`, `presses.txt`, `shots-index.txt`,
  `datastore-full.log`, `guest-evidence.txt`, `shots/*.png` (epoch-named).
* smarty (full originals incl. `.xwd` captures and the pre-boot `rdump/` trees):
  `~/d48-results/d48-20261218T201144Z/` and `~/d48-results/d48b-20261218T202130Z/`;
  harness scripts `~/d48/d48-run.sh`, `~/d48/d48-run2.sh` (sha256-verified copies
  of the Pi scratch files); working VM dir `~/vxo-d48/` (kept, rdump-clean);
  seed original `~/vxo-d40/rootfs.img.2000seed-1797610206` untouched;
  `~/vxo-d46/`, `~/vxo-d47/`, `~/vxo-d47k/` untouched by this run.
* Timer tool sha256 unchanged from D46:
  `9b39cd20f1e1a395971b0d4c3fc0684fa3fd5d6108ede0da673c6e2f1fc587b1`.

## For the architect (rule 12 — questions, not decisions)

1. The consumption point is unnamed by design of this card (phase-2 condition not
   met). If you want it named, the natural next row is key-event tracing in
   jarabe (throwaway-copy instrumentation only), e.g. log every KeyPressEvent
   reaching the shell + the view-switch handler's entry, pressed inside the churn
   window — say the word and I'll draft it.
2. Practical consequence for v0.1 perf work (WP-19): during the early rebuild
   window the shell eats view-key input; if that window matters on the card
   (unclean power-on → stale index → rebuild at boot), a K-row card measurement
   of "are F-keys dead for the first N seconds after boot?" may be worth queueing.
3. The D47 patch ruling + the §4.3 data-loss hazard work package remain open in
   the queue (unchanged by this run).