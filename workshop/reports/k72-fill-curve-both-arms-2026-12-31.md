# K72 — the fill curve, both arms, ten fresh boots (A-428 / A-442 / A-446 §5)

**Date:** 2026-12-31. **Machine:** the bench XO-1, 192.168.3.152, card `6.18.70-olpcmodern`
(N99). **Harness:** `tools/memlimit/series.py` (A-442) — it rebooted the card between runs
and collected by itself; this report reads the CSVs it left. **Runs:** ten, fresh boot each,
all "complete" (DIARY 18:17): **plain1–5** and **zygote1–5**. plain = no zygote, zygote =
`k45-zygote-0.3.py`. Two shapes: **plain1–3 / zygote1–3** = `--apps 4 --steps 10`
(the curve), **plain4/5 / zygote4/5** = `--apps 60` (the wall). All forty files are in
`reports/k72-evidence/`. K70's four cure files were staged on the card the whole time
(facts confirm Xorg ran at `-500`), so this is also a live look at the K70 protection.

## 1. The steps runs (`--apps 4 --steps 10`) — `compare.py`, as it is

```
$ compare.py plain=plain1 plain=plain2 plain=plain3 zygote=zygote1 zygote=zygote2 zygote=zygote3

== way: plain, 3 runs ==
  retained:          0–60 MB
  apps:              4 in every step
  free memory:       115.8 -> 130.1 MB (plain1) | 117.5 -> 124.1 MB (plain2) | 116.3 -> 127.3 MB (plain3)
  zram data:         5.9 -> 111.0 MB | 2.3 -> 111.0 MB | 2.2 -> 111.0 MB
  open one more, s:  21.0 24.8 25.3 23.1 33.5 45.4 274.5 -   (plain1)
                     24.2 23.2 26.2 24.5 36.7 43.0 60.2 47.3 (plain2)
                     24.2 26.0 25.4 29.0 37.1 46.7 68.8 111.9 (plain3)
  switch time, s:    1.8 1.9 2.0 1.7 2.2 2.7 3.2 3.2 | 1.8 2.3 1.8 2.0 2.5 2.9 2.2 3.0 | 1.8 2.0 2.0 2.2 3.3 2.8 3.0 3.1
  wait 600, s:       0.8 0.8 0.8 0.8 1.2 1.5 21.7 1.8 | 0.8 0.8 0.9 0.9 1.0 1.3 4.2 1.0 | 0.8 0.9 0.9 1.0 1.1 1.5 6.0 1.2

== way: zygote, 3 runs ==
  retained:          0–60 MB
  apps:              4 in every step
  free memory:       128.4 -> 126.2 MB (zygote1) | 127.5 -> 126.2 MB (zygote2) | 127.3 -> 125.7 MB (zygote3)
  zram data:         2.8 -> 111.0 MB | 3.0 -> 111.0 MB | 3.2 -> 111.0 MB
  open one more, s:  14.6 14.4 16.1 15.2 18.3 21.1 60.6 82.6 (zygote1)
                     15.6 15.3 15.9 16.7 19.7 22.3 28.6 30.6 (zygote2)
                     15.2 15.7 16.5 16.6 20.8 22.0 24.0 89.7 (zygote3)
  switch time, s:    1.8 1.8 1.9 1.9 2.2 2.2 2.7 2.8 | 1.8 1.8 1.9 1.9 2.0 2.3 2.9 3.0 | 1.8 1.9 2.0 2.0 2.4 2.7 3.2 3.2
  wait 600, s:       0.8 0.8 0.8 0.9 1.0 1.1 1.3 1.3 | 0.8 0.8 0.8 0.9 1.0 1.2 1.5 1.5 | 0.8 0.8 0.9 0.9 1.0 1.3 1.5 1.6
```

**What the steps runs say, plainly:** with **four** activities the holder reached **60 MB
and both arms held it** — **zero activities stopped, zero RESCUE** in all six runs
(`gone=0 rescue=0`). Free memory, switch time and the 600 s wait are similar in both arms.
The one consistent gap is **"open one more"**: the zygote arm opens the next activity
faster at every level (14–17 s vs 21–26 s early), and under the 50–60 MB holder the plain
arm slows to **274.5 s or never finishes (`-`)** while the zygote arm still finishes in
**60–90 s**. That is a launch-time signal, not a crash signal — the wall had not been hit.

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
**TurtleArtActivity** (the largest). Then AbiWord / Oficina. In the zygote arm RESCUE twice
stopped the **zygote itself** (`k45-zygote-0.3.py`, 46 MB and 26 MB) — the zygote is the
largest process there, holding all its children.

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

1. **The wall is at the same place in both arms** (~8–9 apps open, first saturation at
   ~250–280 s uptime with ~5–6 apps). The zygote did **not** move the wall in these runs;
   it changed **who stops the apps** (RESCUE vs oom-kill, §3) and **how the zygote becomes
   the biggest RESCUE target** (§2). Whether that is the cure working or a new failure mode
   is K70's question, not this report's.
2. **zygote5 had 4 oom_kills and 0 RESCUE** — the watcher stopped intervening and the kernel
   took over. Worth a look at why the 90 s-silence trigger did not fire there.
3. **The zygote arm runs leaner on free memory** (median MemAvailable 4–7 MB vs 9–11 MB) but
   has **more visits >10 s** (13–15 vs 7–8) and **max visit pinned at 180 s** — more, longer
   stalls, but X/jarabe were at `-500`/`0` the whole time and (per the facts) were not the
   victims. The stalls landed on the activities.
4. **Current-boot caveat (K70 §4, read-only, 18:35):** on .152's present boot Xorg is `-500`
   (the X guard is live), but the `sugar-activity3` processes present are at **0, not 300** —
   so the activity-level protection is **not confirmed active** on this boot. K70's §4
   first-look needs a **fresh boot with two activities opened through the zygote** to check
   the 300 actually lands. That is a focused-window job (below), not done here.

## 5. Evidence

- `reports/k72-evidence/` — 40 files: `<run>-{facts.txt,fill.csv,fill.csv.log,watch.csv}`
  for plain1–5, zygote1–5. The RESCUE lines are the `#`-comment rows in each `-watch.csv`.
- Harness `tools/memlimit/series.py`, collector `tools/memlimit/compare.py` (output above is
  verbatim), filler `tools/memlimit/fill.py` (stop rule `gone >= 3`, line 336).
- DIARY `~/xo-logs/k72/DIARY.txt` (on the agent): every run "complete", ALL DONE 18:17.
- K70 staging shas on .152 (unchanged): zygote-0.3.py `d6197e0c…`, xweetx-session
  `5ba8ea68…`, k45-run.sh `69a8abc2…`, eat.py `0e42ab23…`.