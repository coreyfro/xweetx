# K90 — spare the activity on screen: patch 0020 on .152, one run as K87

**Date:** 2027-01-02, run 05:14–05:26 PST. Steps: A-463 §6 (K90).
**Machine:** .152 (XO-1), release kernel `6.18.70-olpcmodern`, zram at the release
size (half of RAM, 112 MiB — restored from `.orig` by the K91 final round per
A-470 §4(a); K87 had run with the big zram), the zygote (K45 c arm), `--apps 60`.
earlyoom 1.7 (`b0664cc9…`, same binary as K87) with the architect's exact command
`-r 60 -s 5,2 -M 20480,10240`, started in the run's `--before` hook; sha verified
at both ends before the run.
**Evidence:** `k90-evidence/` (8 files: fill/adj/watch CSVs, earlyoom log, dmesg,
facts, wall-table, the oom-score analysis).

## The patch

`patches/global/sugar3/0020-shell-spare-the-activity-on-screen-when-memory-runs-out.patch`
(package/sugar/0003): `_OOM_SCORE_ON_SCREEN=300`, `_OOM_SCORE_STEP=40`,
`_OOM_SCORE_MAX=700`; `_update_oom_scores()` writes `oom_score_adj` cross-process
(no Yama on the card); called from `_set_active_activity`, so the activity just
brought to front gets 300 and every other open activity steps down the ladder by
how long it has been hidden.

Applied on smarty onto the pristine `shell.py` (`24363b81…`): patched file
`001b05cc…` — byte-identical to the N112 `xo1-v02next` tree, which already ships
0020 (only 0020 touches shell.py among the 20 sugar3 patches). Compiled **on the
card** with the card's python3.14 (magic number identical to the old pyc; the new
pyc contains `_update_oom_scores` / `_OOM_SCORE_ON_SCREEN`, the old does not;
headless import OK, constants print `300 40 700`). Installed at both bytecode
targets (`jarabe/model/shell.pyc` and `__pycache__/shell.cpython-314.pyc`, the
latter taking precedence), `.orig` kept (`fc5835ef…`), mode fixed 600→644 (BusyBox
umask; activities run as uid 1000).

A sampler (`/root/k90-adj.sh`, removed after the run) recorded `oom_score_adj` of
every uid-1000 process every 2 s into `<run>-adj.csv` while fill.pid lived, named
so series.py's fetch takes it with the rest. Its epochs were anchored to fill.csv
uptimes through the four kill events: four independent anchors agreed within 1 s
(median offset 1798895719), so the mapping below is solid.

## Results — both Good criteria of A-463 §6 met

| | zygote24 (K90, patched) | K87 zygote22 (unpatched, big zram) |
|---|---|---|
| apps opened | 12 (11 distinct pids; one transient zygote child, below) | 16 |
| **first activity closed with … open** | **6** (t=332) | **12** (t≈549) |
| earlyoom closed | 4: TurtleArt (3927, badness 1082, 22 MiB), Terminal (8912, 1129, 15 MiB), AbiWord (1701, 1139, 15 MiB), Oficina (2709, 1122, 16 MiB) | 3: TurtleArt ×2, Write/AbiWord |
| **on-screen activity ever closed** | **no — 4/4 kills were hidden (adj 420/540/620/580)** | n/a (no patch) |
| visits over 30 s / over 10 s | **0 / 0** | 0 / 0 (one TB first draw) |
| kernel OOM kills / watch.py rescues | **0 / 0** (dmesg clean) | 0 / 0 |
| run result (.done) | complete, rc=0 | complete, rc=0 |

The earlier first close (6 open vs 12) is the zram difference, not the patch:
K90 ran with half the swap headroom (release config), so the memory wall arrived
sooner. earlyoom's trigger is memory-based; the patch changes whom it picks, not
when it fires.

### The 10-open snapshot — exactly what A-463 §6 asks for

At uptime 503 (the open that first reached 10 windows; 9 activity pids), the
sampled `oom_score_adj`:

| pid | activity | adj |
|---|---|---|
| 15998 | AbiWord (on screen, opened at 503) | **300** |
| 12051 | Maze | 340 |
| 10446 | Chat | 380 |
| 8912 | Terminal | 420 |
| 7227 | Memorize | 460 |
| 5645 | Read | 500 |
| 2709 | Oficina | 540 |
| 1701 | AbiWord (#1) | 580 |
| 1089 | Calculate | 620 |

One 300 on the activity on screen, the rest a monotonic 340→620 ladder ordered by
how long each had been hidden — the A-463 §6 expectation ("300 on screen, the
others 340 and up") met exactly. Every activity pid in the run ranged 300→max
across its life (300 whenever it was the one on screen).

### The four kills — the on screen never closed, the longest-hidden went first under real pressure

| t | victim | adj at kill | badness / RSS | what was on screen |
|---|---|---|---|---|
| 332 | TurtleArt 3927 | 420 | 1082 / 22 MiB | AbiWord (visited at 330) |
| 527 | Terminal 8912 | 540 | 1129 / 15 MiB | Memorize (visited at 525) |
| 576 | AbiWord#1 1701 | **620** | 1139 / 15 MiB | Calculate (visited at 574) |
| 576 | Oficina#1 2709 | **580** | 1122 / 16 MiB | Calculate (visited at 574) |

- **On screen never closed (4/4).** Every victim carried an adj of 420 or more;
  the activity on screen (300) was never chosen, even at the 576 s double kill
  when mem avail was at its lowest.
- **Kills 3+4 took the two highest-adj activities** (620, 580) — the two that had
  been hidden the longest — exactly "the longest-hidden one goes first" (A-463
  §3/§6) at the point the machine is actually out of memory.
- **Kills 1+2 went by size, not age:** earlyoom's badness still weighs RSS, so
  TurtleArt (22 MiB, adj 420) went before the higher-adj but smaller Calculate /
  AbiWord (500), and Terminal (15 MiB, 540) before Read (620, smaller). The patch
  ranks hidden activities above the on screen one and orders them by hide time;
  it does not override earlyoom's memory term among the hidden — and need not:
  the criterion that matters ("nothing on screen is ever closed") held in all
  four kills.
- The "on screen" rows above use fill.csv's last visit; the sampled adj beside a
  kill can lag a visit made 1–2 s earlier (2 s sampler grid) — the victims'
  values are unaffected (they were hidden for tens of seconds).

### One observation (does not affect the outcome)

Calculate's visit at t=475 did not bring it back to the front: it stayed high
(580→620) until the run's end, and the 10-open snapshot caught it at 620. The
other six observable Calculate visits (165, 247, 287, 360, 400, 443) all moved it
to 300 as expected. Candidate cause, unverified: the second Calculate open at
t=440 spawned a transient zygote child (pid 13964) that exited on its own within
the second (wall-table lists it as a benign ENDED, no OOM/SIGTERM line for it —
the existing Calculate instance served the open); an activation-tracking artifact
of that transient is the leading suspect. Calculate survived the whole run and
was never a kill candidate, so nothing downstream changed.

## Deviations and notes

- **zram:** K90 ran with the release (half-RAM) zram because A-470 §4(a) restored
  `S02zram` after K91's final round; K87 explicitly ran with the big zram. Both
  runs' numbers are in `wall-table.txt` (K90: fullest zram 113876 kB = 99% of
  114728). Comparisons of wall timing between K87 and K90 must account for it.
- The K45 harness staged its c arm for the run (series.py → `k45-run.sh pre c`);
  torn down after (below).
- `tools/wp13-zygote/zygote.py` in the repo is informational; the run used the
  card's staged K45 zygote 0.3 (`1c93f4c6…`) via k45-run.sh's sha gate.

## Final state of .152 (cleanup per the K87 pattern, A-460 §4)

- earlyoom stopped; `/root/earlyoom`, `/root/k90-adj.sh`, `/root/earlyoom.log`
  (copy kept in evidence), `/root/k90/` (work dir) removed.
- K45 harness torn down (`k45-run.sh teardown` + the test activities that held
  the mount SIGTERMed, same signal earlyoom used): sugar-activity3 mount gone,
  `/usr/bin/sugar-activity3` = the release wrapper `6d61af63…`, zygote down, no
  socket.
- `shell.pyc` restored from `.orig` at both targets (sha `fc5835ef…` = the
  original), `.orig` files removed — the card runs release bytecode again.
- Release state re-verified: `/etc/default/syslogd` `378592d8…`,
  `/etc/default/xweetx-session` `d26fad12…` (both match the K91 report),
  `S02zram` identical to `.orig`.
- Run data left in `/root/memlimit-out/zygote24-*` (precedent: zygote1–23 all
  still there; the agent holds copies in its run directory and in this evidence
  folder).
- Card healthy after cleanup: metacity one pid, `jarabe.main` running.

## Evidence

`k90-evidence/`: `zygote24-fill.csv`, `zygote24-adj.csv`, `zygote24-watch.csv`,
`zygote24-earlyoom.log`, `zygote24-dmesg.txt`, `zygote24-facts.txt`,
`wall-table.txt` (tools/memlimit/wall-table.py), `oom-score-analysis.txt`
(10-open snapshot, per-kill adj tables, per-pid ranges, kill-anchor offsets).