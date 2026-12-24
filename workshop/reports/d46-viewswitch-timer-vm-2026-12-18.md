# D46 — view-switch timer (WP-19 harness) + D43 §4 answered properly (VM)

**Run:** cron-0900, 2026-12-18, Pi agent (sole worker per A-18) → smarty VM bench.
**Board:** D46 (TASKS.md, A-115 order D44→D46→D47→D37). Report-only; no source/design changes (rule 12).
**Task (verbatim intent):** a tool that polls the root window (xwd or XGetImage, 0.1 s) and reports the first frame that differs from the pre-press frame and the first stable one; then answer D43 §4 properly on D40-seeded VM boots: F1→Neighborhood and F3→Home, 3 presses each, idle and during a 2000-entry rebuild.

## Verdict

- **Tool built and unit-tested**: `tools/d46-viewtimer.py` (XGetImage root-window poller, 0.1 s, host-side, one clock with the XTEST key injection). sha256 `9b39cd20f1e1a395971b0d4c3fc0684fa3fd5d6108ede0da673c6e2f1fc587b1`.
- **D43 §4, measured**: view switches stay **idle-class responsive during a 2000-entry rebuild once its initial query burst passes** — F1 onset 0.21–0.26 s, F3→Home complete 0.43–0.44 s mid-rebuild vs idle 0.25–0.29 s / 0.47–0.50 s. **But** the first two presses of the rebuild run (uptime 19.65 and 23.35 s, inside the DS query-churn phase, trigger→trigger+~5 s) produced **no visible view response within ~3.5 s** — n=2, reported as an observation, not a conclusion (Finding 1).
- Two side observations worth the architect's eye: a **"Hermes" contact palette opens ~1.4–2.0 s after most presses** in both runs (screenshot-confirmed; Finding 2), and the **rebuild-completion flags flip-flopped** during the rebuild run (Finding 5).

## 1. The tool

`tools/d46-viewtimer.py [SECONDS] [INTERVAL] [--stable SECS] [--noise PX]` — ctypes/libX11 `XGetImage` of the root window (ZPixmap) at the given interval (0.1 s in all runs below). Per frame: full-frame sha1 + md5 per 64×64 tile (exact changed-tile count) + area-weighted sampled changed-pixel estimate (stride 4 both axes, ×16). Emits, all with host-clock epochs:

```
VIEWTIMER START <t> display=… WxH@bpp interval=… stable=… noise=…
VIEWTIMER REF <t> hash=<sha1-of-first-frame>
VIEWTIMER CHG <t> hash=… prev=… tiles=N/M ndiff~=N big=0|1
VIEWTIMER QUIET <t> stable_since=<t> held=<t>
VIEWTIMER DONE polls=… chg=… big=… quiet=… gaps=… maxgap=…
```

`big=1` when the sampled diff exceeds `--noise` (300 px in both runs); noise-level frames (caret blinks) are logged `big=0` and **do not reset the stability hold clock** — that is what makes "first stable frame" meaningful on a screen with a blinking caret. `QUIET` fires once per quiet period; `stable_since` is the first observation of the stable frame, i.e. the **first stable frame time** the task asks for; the first `CHG` after a press epoch is the **first differing frame**.

**Why host-side:** the guest renders into smarty's Xvfb `:17` through the QEMU display + socat bridge (A-88 construction), and the F-key presses are XTEST events (`tools/xo-xtest.py key F1/F3`) injected into **the same server** — so press epoch and pixel observation share one clock and the measurement path contains no bridge, no guest agent, no polling loop inside the guest. Guest `/proc/uptime` is fetched after each press for attribution only, never for latencies.

**Unit test (scratch Xvfb :21, 800x600x16, before any VM use):** `xsetroot -solid blue` → CHG at +0.008 s, tiles 130/130, ndiff~=480000 (= 800×600, exact); red likewise; XTEST F1 no crash; 80 polls / 8 s, gaps=0, maxgap=0.101. Two failed attempts preceded it (rule 7, resolved by isolation, not by a third guess): the first segfault was an `XImage.data` field declared `c_char_p` (NUL-truncation hazard → fixed to `c_void_p` + size sanity guard); the segfault persisted, and a minimal probe isolated the real cause: **smarty's libX11 `XGetGeometry` segfaults when passed NULL output pointers** (works fine with real pointers). Fixed by passing real objects for every out-arg; pitfall documented in the tool source.

## 2. Method

Two VM boots on the `~/d45/vxo.sh` harness variant (the `VXO_SEED_INTRO`-capable one D43/D44 used), display `:17`, QEMU TCG `-m 256`, `-snapshot` throwaway copies (images on disk untouched).

**Run A — idle** (`~/vxo-d40`, the clean 200-entry D44-start): pre-flight verified the image state before boot — rdump of the datastore: exactly **200 uuid entry dirs** (uuid-name regex, `checksums/queue` excluded — D44's 201st-dir lesson), **no `index/`, no `ds_clean`/`index_updated` flags**; `VXO_SRC` sha matched `source.txt` (harness would not re-copy and wipe the seed). Booted; waited for the 200-entry rebuild to complete (flags present + DS log quiet + load1 < 0.5 — settled at uptime ~35 s); presses at **uptime 37.0–59.4 s**, i.e. idle. Sequence F1,F3 ×3 at 4 s cadence. REF frame = Home, hash `17c941a364`.

**Run B — during a 2000-entry rebuild** (`~/vxo-d46`, fresh sparse copy of the kept-aside `~/vxo-d40/rootfs.img.2000seed-1797610206`; `source.txt` pinned to the pristine-source sha so the harness reuses the copy; `run/injected` touched since the seed image is already injected + D35-hooked): pre-flight rdump verified **2000 uuid entry dirs, no index, no flags**. Booted; the rebuild **trigger line landed at epoch 1797615083.93 ≈ uptime 15.9 s** (detected at uptime 17.2; D43's band was 18.4–18.9 s — same order, boot variance). Timer REF taken at trigger-detection + session check (uptime ~19.5 s, Home view, hash `6f78d7eb69`). Presses F1,F3 ×3 at 4 s cadence starting **uptime 19.65 s**; per-press guest evidence in one ssh call (uptime, DS log tail, `index/` mtime, flag presence); screenshot bursts (+0.3/+0.6/+1.2/+2.0/+3.5 s) after the first F1 and first F3 to identify frames; rebuild-end polling after the last press. Guest console log captured: clean boot, **no errors/tracebacks/crashes**.

Both runs: timer health verified from the DONE lines — Run A: 302 polls, gaps=0, maxgap 0.101; Run B: 278 polls, gaps=0, maxgap 0.100. No polling artifacts in either dataset.

## 3. Results

Full machine-readable tables: `workshop/reports/d46-evidence/viewswitch-vm-2026-12-18/latency-table.txt` (parser output; parser kept with the evidence). Latencies are seconds from the press epoch (XTEST process exit — the event is flushed+synced by then) to the first timer event. `ndiff~` ≈ actual changed-pixel count (area-weighted sample).

### Run A — idle (200 entries, rebuild complete before presses)

| press | uptime | first change | view frame reached | first QUIET | trailing frame |
|---|---|---|---|---|---|
| F1#1 | 37.0 | **+0.289** (24 t, 16944 px) | Neighborhood +0.490 (`745fa086`) | +1.493 (ss +0.49) | — |
| F3#1 | 41.5 | +0.065 (2 t, small intermediates ×3) | **Home = REF hash +0.465** | +1.568 (ss +0.57) | +1.97 (20 t, 44736 px) |
| F1#2 | 46.0 | **+0.258** (37 t) | Neighborhood +0.458 | +1.460 (ss +0.46) | +1.56 (20 t, 40432 px) |
| F3#2 | 50.5 | +0.197 (21 t intermediate) | **Home = REF hash +0.498** | +2.404 (ss +1.40) | (inside sequence, +1.40) |
| F1#3 | 54.9 | **+0.246** (36 t) | Neighborhood +0.346 | +1.350 (ss +0.35) | +1.65 (20 t, 40432 px) |
| F3#3 | 59.4 | +0.179 (21 t intermediate) | **Home = REF hash +0.480** | +2.489 (ss +1.48) | +1.38/+1.48 |

- **F1 (Home→Neighborhood): first differing frame +0.246/+0.258/+0.289 s** (median 0.258); the Neighborhood view frame itself at +0.346–0.490 s.
- **F3 (Neighborhood→Home): the Home view is reached at +0.465/+0.498/+0.480 s** — the frame is bit-identical to the pre-press Home frame (same hash all three times), which is the strongest form of "the switch completed". First pixel movement +0.065–0.197 s (small intermediate frames).
- Caret-blink oscillations (1 tile, <100 px) were present and correctly classified `big=0` — they never reset the stability clock.
- After 5 of 6 presses, a **trailing frame at +1.38–1.97 s** (20 tiles, ~40–45k px) — see Finding 2.

### Run B — during a 2000-entry rebuild (trigger uptime ~15.9 s; presses 19.65–39.79 s)

| press | uptime | flags@press | outcome |
|---|---|---|---|
| F1#1 | 19.65 | N | **NO view response** — first big change +2.39 s is 6 t/3952 px = the search field losing focus (caret gone; screenshot diff 5012 px confirms); screen stays Home; caret-blink oscillation follows |
| F3#1 | 23.35 | Y | **NO view response** — only sub-noise oscillation within the window |
| F1#2 | 27.00 | Y | onset **+0.261**; Neighborhood +0.462 ✓ normal |
| F3#2 | 31.22 | Y | onset **+0.135**; final frame +0.435 (28 t, 24656 px) ✓ normal; trailing +2.04 |
| F1#3 | 35.50 | N | onset **+0.214**; Neighborhood +0.414 ✓ normal; trailing +1.71 |
| F3#3 | 39.79 | N | onset **+0.231**; final frame +0.431 (26 t, 18144 px) ✓ normal; trailing +1.63 |

- DS log activity ("Index updating, returning all entries") ran until epoch 1797615089.87 ≈ **uptime 22.5 s = trigger + ~5.2 s** — matching D43's "natural-pass fallbacks stop at +5.3 s". The two dead presses are exactly the two that fall inside that churn window; the four normal ones all fall after it (uptime ≥ 27).
- Rebuild-end confirmation: flags present + fallback lines stable ≥13 s at **uptime 60.7 s**. (The flag flip-flop in the middle of the run is Finding 5.)
- No frame in Run B equals its REF hash — expected: the Home rendering differs across boots/states (DS query results feed the view), so only within-run deltas are valid measurements, which is what all numbers above are.

## 4. D43 §4, answered properly

D43 §4 (as corrected by A-115) asked: *does Home stay responsive while the index rebuild runs?* — downgraded to "probably yes; not measured". Measured now, pixel-level:

1. **Idle baseline**: view switches complete in 0.25–0.50 s (F1 onset 0.25–0.29 s; F3→Home bit-identical 0.47–0.50 s).
2. **During the rebuild's query-churn phase** (trigger → trigger+~5 s): 2 of 2 presses produced no visible view response within ~3.5 s, and the first was followed ~2.4 s later by a search-field focus loss. n=2 — this run's observation, flagged for repetition, not a conclusion (Finding 1).
3. **After the churn subsides, rebuild still running/unsettled** (uptime ≥27 s; flags state ambiguous, console clean): switches respond at **idle-class latency** — F1 onset 0.21/0.26 s, F3 completion 0.43/0.44 s, statistically indistinguishable from Run A.

So the honest supersession of D43 §4: **yes, Home stays responsive during the bulk of a 2000-entry rebuild — view switches keep idle-class latencies once the initial query burst passes — with one uncharacterized exception window in the first ~5 s after the trigger where view keys produced no visible response in this run (n=2).** The rebuild's heavy phase (per-entry xapian commits, D43's cProfile) runs in the datastore service process and does not measurably slow the shell's view rendering in this environment.

## 5. Findings (report-only, rule 12)

1. **Two dead presses inside the query-churn window** (Run B F1#1/F3#1). Not a measurement artifact: timer healthy (0 gaps, 10 Hz), the same run's later presses switched normally at +0.13–0.26 s onsets, and screenshots confirm the screen genuinely stayed Home (0 px change for the first 2 s after F1#1). Candidate causes, unproven: key events consumed/dropped while the shell processes the DS result storm ("returning all entries"/"empty list" per query), and/or focus churn — the observed caret loss ~2.4 s after F1#1 shows focus was in flux. Worth a repetition row if the architect wants it nailed (D47's kill-mid-rebuild work will revisit this window anyway).
2. **A "Hermes" contact palette opens ~1.4–2.0 s after most presses** (both runs; 7 of 12 presses had a trailing frame; the two post-run screenshots — idle and rebuild — both show the palette open over Home: Shutdown/Restart/Logout/My Settings/Register). Frame size (~40–45k px, 20 tiles, centered) matches the palette window; D43's window census independently saw a palette map +2.83 s after an F3. The mechanism is **not explained by the key map** (A-115: F1/F2/F3 = zoom_mesh/zoom_group/zoom_home only) — something Sugar-side opens the contact palette asynchronously after the press. Not chased here (out of D46 scope); noted for the architect — candidate follow-up row.
3. **The noise protocol works**: caret blinks (1 tile, <100 px) were consistently `big=0` and never reset the stability clock; every view switch was `big=1`. The `--noise 300` threshold separated them cleanly in both runs (Run B: 26 CHGs, 17 big, 9 filtered).
4. **Home frame hashes differ across boots and DS states** (Run A REF `17c941a364` vs Run B Home frames `8999b36506`/`5dcd14b87f`) — the view's content depends on DS query results. Cross-run hash comparisons are meaningless; within-run deltas (what this report uses) are the valid unit.
5. **Rebuild-completion flags flip-flopped during Run B**: `index_updated`/`ds_clean` present at uptime 23.3/27.0/31.2, absent at 35.5/39.8, present again at 60.7. Console shows no crash/restart. Unresolved — possibly multi-pass indexing with flag rewrites, or the flag file moving during a rewrite. Harness gap noted: the full DS log was not captured before VM stop (only per-press tails); D47's safety proof should capture it.
6. **Smarty libX11 pitfall** (harness knowledge, not product): `XGetGeometry` segfaults on NULL output pointers in this build — any future ctypes X tooling here must pass real out-args (documented in `d46-viewtimer.py`).

## 6. Evidence

- Repo: `workshop/reports/d46-evidence/viewswitch-vm-2026-12-18/` — `idle/` and `rebuild/` each with `timer.log`, `presses.txt`, `driver.log`, `source.txt`, `shots/*.png` (rebuild also `shots-index.txt`, `console.log`); `latency-table.txt` (parser output).
- smarty (full originals incl. `.xwd` captures and both `rdump/` verify dumps): `~/d46-results/idle-20261218T172039Z/` and `~/d46-results/rebuild-20261218T173103Z/`; tools at `~/d46/` (sha256-verified copies); rebuild VM dir `~/vxo-d46/` (kept for D47 reuse; the kept-aside 2000-seed original at `~/vxo-d40/rootfs.img.2000seed-1797610206` untouched).
- Tool sha256: `9b39cd20f1e1a395971b0d4c3fc0684fa3fd5d6108ede0da673c6e2f1fc587b1` (repo `tools/d46-viewtimer.py` = smarty `~/d46/d46-viewtimer.py`).
- Images: both `-snapshot` boots → on-disk images unchanged; `~/vxo-d40/rootfs.img` still the verified clean 200-entry D44-start (Run A pre-flight re-verified it before booting).

## 7. State left behind / next

- smarty: no qemu/Xvfb of mine running (stale `Xvfb :19` from Dec 17 predates this run — left untouched); /home 98% (the new `~/vxo-d46` copy is ~0.5G actual); card lane untouched (A-96); luthic untouched.
- Board: D46 done → **D47** next per A-115's order (D46→D47→D37). The Run B flag flip-flop + uncaptured full DS log are directly relevant to D47's kill-mid-rebuild safety proof.
- Owner items unchanged: N27 deletion; O16 card write + O14 re-run (v0.1 kit ready).