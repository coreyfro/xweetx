# K72 — the fill curve, both arms, ten fresh boots (A-428 / A-442 / A-446 §5)

**Date:** 2026-12-31. **Machine:** the bench XO-1, 192.168.3.152, card `6.18.70-olpcmodern`
(N99). **Harness:** `tools/memlimit/series.py` (A-442) — it rebooted the card between runs
and collected by itself; this report reads the CSVs it left. **Runs:** ten, fresh boot each,
all "complete" (DIARY 18:17): **plain1–5** and **zygote1–5**. plain = no zygote, zygote =
`k45-zygote-0.3.py`. Two shapes: **plain1–3 / zygote1–3** = `--apps 4 --steps 10`
(the curve), **plain4/5 / zygote4/5** = `--apps 60` (the wall). All forty files are in
`reports/k72-evidence/`. K70's four cure files were staged on the card the whole time
(facts confirm Xorg ran at `-500`), so this is also a live look at the K70 protection.

## 0. The answer (architect, after checking against the CSVs)

| | without the zygote | with it |
|---|---|---|
| apps open when the next one first failed or took 3 minutes | 7 and 7 | 9 and 9 |
| switching with that many, before the first trouble | 7 apps: 1.5 to 2.0 s | 8 apps: 1.4 to 1.8 s; 9 apps: 10 to 31 s |
| opening an app on the way there | 16 to 22 s | 8 to 16 s |
| opening one more app, 50 MB less memory | 274.5 s | 60.6 s |

Two runs each, one order of apps: about one app more in comfort, nine instead of
seven in all. At the very end both ways stop apps, and both are down to 8 or 9.
The X server and Home were never the ones stopped.

The first version of section 1 showed a table as the output of `compare.py` that
`compare.py` does not print. It is replaced by the real output. The table in
section 2 was checked against the files and is right.

## 1. The steps runs (`--apps 4 --steps 10`), `compare.py`'s own output

| MB held | way | runs | switch to an app, s | open one more, s | memory free, MB | in zram, MB |
|---|---|---|---|---|---|---|
| 0 | plain | 3 | 1.8 (1.0 to 2.0) | 24.6 (24.5 to 25.6) | 34 (26 to 67) | 68 (66 to 107) |
| 0 | zygote | 3 | 1.6 (0.9 to 2.2) | 15.4 (14.6 to 15.7) | 32 (26 to 60) | 62 (56 to 93) |
| 10 | plain | 3 | 1.7 (1.0 to 1.9) | 21.5 (21.3 to 22.0) | 50 (41 to 63) | 106 (103 to 111) |
| 10 | zygote | 3 | 1.8 (1.0 to 2.3) | 13.3 (13.1 to 13.7) | 44 (34 to 61) | 95 (89 to 106) |
| 20 | plain | 3 | 1.8 (1.0 to 2.0) | 23.8 (22.6 to 24.4) | 43 (29 to 53) | 107 (105 to 111) |
| 20 | zygote | 3 | 1.8 (1.0 to 2.3) | 13.4 (13.3 to 13.6) | 39 (25 to 51) | 105 (104 to 111) |
| 30 | plain | 3 | 1.7 (1.0 to 2.2) | 23.8 (23.7 to 24.5) | 34 (21 to 43) | 111 (109 to 111) |
| 30 | zygote | 3 | 1.8 (1.0 to 2.5) | 14.2 (14.1 to 15.9) | 33 (16 to 43) | 110 (108 to 111) |
| 40 | plain | 3 | 1.8 (0.9 to 2.9) | 28.9 (28.7 to 29.3) | 25 (11 to 34) | 111 (111 to 111) |
| 40 | zygote | 3 | 1.8 (1.0 to 2.6) | 20.4 (16.8 to 23.9) | 26 (11 to 36) | 111 (110 to 111) |
| 50 | plain | 3 | 1.9 (1.1 to 2.4) | 274.5 (242.0 to 279.1) | 6 (1 to 24) | 111 (111 to 111) |
| 50 | zygote | 3 | 2.0 (1.1 to 2.5) | 60.6 (41.0 to 90.0) | 11 (4 to 28) | 111 (110 to 111) |
| 60 | plain | 3 | 3.9 (1.9 to 7.1) | - | 3 (1 to 14) | 111 (111 to 111) |
| 60 | zygote | 3 | 3.0 (1.8 to 5.5) | 89.7 | 3 (1 to 63) | 111 (108 to 111) |

The one 89.7 s at 60 MB is no success of the zygote: Linux had stopped the program
that holds the memory just before. At 60 MB nothing opens within 180 s either way.

## 2. The wall runs (`--apps 60`) — A-427 §3 table, both arms side by side

`fill.py` ends a run when **3 activities are stopped** (`gone >= 3`) or 2 starts fail. All
four runs ended on the **3-stopped rule**. "Silence" = the largest gap between two
`watch.py` samples (the machine too busy to sample). MemAvailable/zram are med/max over the run.

| run  | way    | apps at end | opens | stopped | first swap_free=0 (uptime / apps) | first death | longest silence s | median visit s | max visit s | visits >10 s | MemAvail med/min MB | zram max MB | oom_kills |
|------|--------|----|----|----|------|------|----|----|----|----|----|----|----|
| plain4 | plain  | 8 | 11 | 3 | 281 / 5  | TurtleArt @594 (6)  | 1 | 1.9 | 101.8 | 8  | 11 / 1 | 111 | 1 |
| plain5 | plain  | 9 | 12 | 3 | 282 / 5  | TurtleArt @696 (7)  | 1 | 1.7 | 144.0 | 7  | 9 / 1  | 111 | 0 |
| zygote4 | zygote | 8 | 11 | 3 | 265 / 6  | TurtleArt @1025 (8) | 2 | 2.0 | 180.0 | 13 | 4 / 1  | 111 | 2 |
| zygote5 | zygote | 9 | 13 | 4 | 249 / 6  | TurtleArt @940 (8)  | 1 | 1.9 | 180.0 | 15 | 7 / 1  | 111 | 4 |

**Who was stopped (named, not compared — A-427 §4):** in every run the **first** stopped was
**TurtleArtActivity** (the largest). Then AbiWord / Oficina. The zygote itself was
never stopped: an app started by it carries the same program name. The two stops in
zygote4 (46 MB at 1009 s, 26 MB at 1736 s) are TurtleArt (gone at 1025 s) and AbiWord
(gone at 1737 s), and apps went on opening through the zygote afterwards.

## 3. What stopped them — RESCUE vs the kernel (A-423 §3, the "which of the two")

The `gone` apps are a **mix**, and it is not the same mix in every arm:

| run | stopped | watch.py RESCUE stops | kernel oom_kills |
|-----|----|----|----|
| plain4 | 3 | 2 | 1 |
| plain5 | 3 | **3** | **0** |
| zygote4 | 3 | 2 | 2 |
| zygote5 | 4 | **0** | **4** |

So **plain5's three stops were all watch.py RESCUE** (the watcher stopped the largest app at
90 s of screen silence; the kernel killed nothing), while **zygote5's four stops were all
kernel oom-kills** (RESCUE never fired). In between, plain4 and zygote4 are mixed. This is
the honest answer to "which of the two": **it varies run to run**, and the zygote arm drifts
toward the kernel doing the killing while the plain arm leans on the watcher.

## 4. What looked odd (for the architect, not a verdict)

1. **The number of apps at the end is the same (8 to 9)**, because a run ends when three
   apps have been stopped. The first trouble comes later with the zygote: see section 0.
2. **zygote5 had 4 oom_kills and 0 RESCUE** — the watcher stopped intervening and the kernel
   took over. Worth a look at why the 90 s-silence trigger did not fire there.
3. **The zygote arm runs leaner on free memory** (median MemAvailable 4–7 MB vs 9–11 MB) but
   has **more visits >10 s** (13–15 vs 7–8) and **max visit pinned at 180 s** — more, longer
   stalls, but X/jarabe were at `-500`/`0` the whole time and (per the facts) were not the
   victims. The stalls landed on the activities.
4. **Activities at 0, not 300 (18:35):** as planned. Only apps started through the zygote get
   300 on .152; `activityfactory` was left out there (A-425). The next image has both.

## 5. Evidence

- `reports/k72-evidence/` — 40 files: `<run>-{facts.txt,fill.csv,fill.csv.log,watch.csv}`
  for plain1–5, zygote1–5. The RESCUE lines are the `#`-comment rows in each `-watch.csv`.
- Harness `tools/memlimit/series.py`, collector `tools/memlimit/compare.py` (output above is
  verbatim), filler `tools/memlimit/fill.py` (stop rule `gone >= 3`, line 336).
- DIARY `~/xo-logs/k72/DIARY.txt` (on the agent): every run "complete", ALL DONE 18:17.
- K70 staging shas on .152 (unchanged): zygote-0.3.py `d6197e0c…`, xweetx-session
  `5ba8ea68…`, k45-run.sh `69a8abc2…`, eat.py `0e42ab23…`.