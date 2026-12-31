# K67 — the real XO-1 memory wall: five runs, 2026-12-30

The night phase of K67 on the bench XO-1 (.152), answering A-420 §5. Five runs,
each a fresh boot with the `pre c` session gate passed and an owner-check
(rc=0) before any restart, under xo-lock `cron 2200 K67`. Every number below
comes from the evidence files; the commands that produced the files are in
"Method" at the end. No conclusions about cures — A-420 §5 asks for the record.

Machine: XO-1 (.152), our system from the card. Evidence: card
`/root/k67-out-20261230/` → Pi `~/xo-logs/k67-20261230/` (26 files; the apps2
and hard2 sets were copied and sha256-verified both ends during this
session's closeout; the apps/hard/easy sets were copied in the 22:50 session).
VM counterpart: `k67-vm-memory-wall-2026-12-30.md`.

Vocabulary: "visit seconds" = time from bringing an app to the front until it
answers three times in a row within 250 ms (fill.py's own measure). "The wall"
= swap_free 0 with zram_data ~113.9 MB (device full) and avail ~1 MB.
Activity-directory → bundle mapping read from fill.py's APPS list and the CSVs
(9 installed; 8 not installed per the runs' first note: Abacus Chart Clock
ImageViewer Labyrinth Log Pippy Portfolio):

| directory | bundle in CSV | | directory | bundle |
|---|---|---|---|---|
| Calculate | org.laptop.Calculate | | Read | org.laptop.sugar.ReadActivity |
| Write | org.laptop.AbiWordActivity | | Memorize | org.laptop.Memorize |
| Paint | org.laptop.Oficina | | Terminal | org.laptop.Terminal |
| TurtleBlocks | org.laptop.TurtleArtActivity | | Chat | org.laptop.Chat |
| | | | Maze | vu.lux.olpc.Maze |

"TurtleArt" in every CSV and in the architect's notes = the TurtleBlocks
directory. PATIENCE (fill.py) = 180 s until a launch is given up.

## The five runs

| run | recorded argv | opens | first gone | OOM kills | RESCUE | end |
|---|---|---|---|---|---|---|
| apps | `fill.py apps-fill.csv` (defaults: --apps 60 --eat 0, hard) | 11 open rows (9 + 2 wrap) | t=874 | 1 (1229) | 3 (821, 800, 1136) | end note t=1691 after 3rd gone |
| hard | `--apps 6 --eat 4` (ENDED @441) | 6 | t=370 | 2 (888, 956=eat) | 0 | eat 351→388, end t=439 |
| easy | `--apps 6 --eat 4 --kind easy` (ENDED @341) | 6 | none | 1 (919=eat) | 0 | eat 251→278, end t=339 |
| apps2 | NOT recorded — watch died with X before recording | 13 start() calls, 13 open rows (open col to 11) | t=458 | 1 (217=Xorg) | 2 (859, 824) | none — fill died with X; last row visit t=791 |
| hard2 | `--apps 6 --eat 4` (ENDED @389) | 6 | t=317 | 2 (820, 895=eat) | 0 | eat 297→335, end t=386; session survived |

Times are machine-uptime seconds within each run's own boot. apps2 ended when
Xorg was OOM-killed at t=829 (07:03 UTC boot; machine headless 07:17→07:33
UTC until this session rebooted it for hard2, boot_id `020fd62d…`).

## (a) The first `gone` per run — who killed it, how much it had

| run | t | open | app (pid) | killer | its memory | avail / swap_free / zram_data (pack) at that moment |
|---|---|---|---|---|---|---|
| apps | 874 | 8 | TurtleArt (821) | **watch.py RESCUE** t=862, `apps-watch.csv` line 735 `# 862 RESCUE: stop 821, 46628 kB` | 46628 kB | 40192 / 16980 / 96852 kB, 85% full (2.53), oom_kills=0 |
| hard | 370 | 5 | TurtleArt (888) | **Linux OOM** t=363: `python3 invoked oom-killer` → `Killed process 888 (T) total-vm:99164kB anon-rss:12856kB` | 12856 kB anon | 11204 / 17512 / 96228 kB (2.28), oom_kills=1 |
| easy | — | — | none | fill ended normally t=339; only death = eat.py (919), OOM t=266, anon-rss 50000 kB, invoked by `W` | — | — |
| apps2 | 458 | 8 | TurtleArt (859) | **watch.py RESCUE** t=450, 46632 kB | 46632 kB | 29692 / 32808 / 80964 kB, 71% full (2.26), oom_kills=0 |
| hard2 | 317 | 5 | TurtleArt (820) | **Linux OOM** t=310: `python3 invoked oom-killer` → `Killed process 820 (T) total-vm:99148kB anon-rss:13276kB` | 13276 kB anon | 11920 / 12176 / 101516 kB, 89% full (2.27), oom_kills=1 |

Pattern: TurtleBlocks/TurtleArt is the first `gone` in all four runs that had
one, and its first draw is the first >10 s visit in all five (see (c)). In the
two runs without eaters the first gone is watch.py's RESCUE of a ~46 MB app
with zram 71–85% full; in the two runs with eaters the kernel picks the
activity instead (12–13 MB anon) at zram 85–89% — the eaters' pressure moves
the death from the watcher's hand to Linux's.

## (b) Did Sugar, X or the zygote ever die?

- **X: yes, once** — apps2, t=829: `T invoked oom-killer` → `Out of memory:
  Killed process 217 (Xorg) total-vm:72516kB anon-rss:29664kB`, the only OOM
  event that boot. The session went down with it (`X connection to :0 broken`;
  after: no Xorg, no jarabe in `ps w`; zygote pid 524 survived; SSH alive;
  machine headless until rebooted 07:33 UTC).
- **Sugar (jarabe): never an OOM victim.** It died only as a consequence of X
  dying (apps2). No dmesg kill line for it in any run.
- **Zygote: the main zygote never died in any run.** Careful reading: ENDED
  lines for activity pids show the zygote's cmdline (`/tmp/k45-zygote-0.3.py
  --socket …`) because Sugar activities run inside zygote fork children — e.g.
  hard2's `ENDED: 820 … k45-zygote…` is TurtleArt, a fork child, not the
  listener. The listener never appears in any ENDED line, and survived the X
  death in apps2 (observed alive afterwards).
- **No REBOOT line in any run** — watch.py's "screen does not come back"
  restart never fired. The two >90 s silences (apps, apps2) both recovered
  after a RESCUE.
- Observation: datastore-service (pid 1275) ended t=1554 in the apps run —
  not an OOM kill (no dmesg line); cause not recorded in the evidence.

## (c) Visit time by number of apps open

Pooled over all five runs (n = visits, med/max = seconds):

| open | n | med | max | >2 s | >10 s |
|---|---|---|---|---|---|
| 1 | 5 | 1.5 | 1.8 | 0/5 | 0/5 |
| 2 | 10 | 1.7 | 1.8 | 0/10 | 0/10 |
| 3 | 15 | 1.8 | 5.7 | 6/15 | 0/15 |
| 4 | 20 | 3.2 | 13.6 | **20/20** | **5/20** |
| 5 | 59 | 1.5 | 12.9 | 13/59 | 2/59 |
| 6 | 60 | 1.4 | 7.5 | 13/60 | 0/60 |
| 7 | 14 | 1.1 | 2.4 | 3/14 | 0/14 |
| 8 | 29 | 1.6 | 5.1 | 8/29 | 0/29 |
| 9 | 47 | 2.9 | **174.4** | 29/47 | **13/47** |
| 10 | 19 | 1.3 | 3.4 | 3/19 | 0/19 |
| 11 | 6 | **10.3** | **99.4** | **6/6** | **3/6** |

Visit time is **not monotonic in open count** — two different causes show up:

1. **App weight, early**: the first >10 s visit is TurtleArt's first draw in
   every run (apps t=233 12.9 s · hard t=283 13.6 · easy t=186 13.6 · apps2
   t=186 13.0 · hard2 t=228 13.1), always at open=4, always long before the
   wall (avail 36–41 MB, zram 47–56% full). The open=4 median spike (3.2, all
   20/20 >2 s) is that one app, not the count.
2. **The wall, late**: saturation-driven >10 s visits appear at open=9 (apps:
   13/47, max 174.4 s) and open=11 (apps2: 3/6, med 10.3, max 99.4 s) — at
   swap_free ≈ 0 and zram 97–100% (see (e)).

So: "slower than 2 s" first as a rule at open=4 because of TurtleArt's weight,
and again from open=9 because of the wall; "slower than 10 s" first at open=4
(TurtleArt, app weight) and first from the wall at open=9.

## (d) Longest screen silence

| run | samples >1 s | longest | >90 s samples |
|---|---|---|---|
| apps | 389 | **>94 s** (t=1336) | 6 |
| hard | 3 | >2 s (t=380) | 0 |
| easy | 3 | >4 s (t=267) | 0 |
| apps2 | 189 | **>92 s** (t=687) | 5 |
| hard2 | 6 | >5 s (t=327) | 0 |

The only two silences over 90 s are in the two runs without a live eater at
that moment, and each triggered a RESCUE (apps: 800 stopped t=1333; apps2: 824
stopped t=686). In both cases the screen came back after the RESCUE (apps2's
visits at t=694–720 were 0.7–2.5 s — before it slid into the Xorg OOM at 829).
The eat runs never had a silence over 5 s despite reaching the wall faster.

## (e) zram state: when it got slow, when the first app died

The wall (swap_free=0, zram_data ≈ 113.9 MB = device full) was reached in
**every** run:

| run | wall at t | avail | zram_data / uses (pack) |
|---|---|---|---|
| apps | 1675 | 920 kB | 113212 / 52248 (2.17) |
| hard | 380 | 984 kB | 113664 / 50360 (2.26) |
| easy | 266 | 812 kB | 113872 / 39864 (2.86) |
| apps2 | 361 | 904 kB | 113868 / 39636 (2.87) |
| hard2 | 326 | 864 kB | 113628 / 50628 (2.24) |

At the first `gone` (see (a) for the full row): apps avail 40.2 MB, zram 85%
(2.53); hard 11.2 MB, 85% (2.28); apps2 29.7 MB, 71% (2.26); hard2 11.9 MB,
89% (2.27). So in the eat-less runs the first app died well before zram was
full (RESCUE's 46 MB app), and in the eat runs at 85–89% full (OOM).

When it first got slow (first >10 s visit, all TurtleArt at open=4): avail
36–41 MB, swap_free 49–61 MB, zram 53–64 MB (47–56%), pack 2.15–2.17 — zram
only half full: that slowness is the app, not the wall.

The slow visits at the wall: 174.4 s (apps t=872, zram 96.9 MB / 85% — note:
**before full**), 105.8 s (apps t=1339, swap_free 148 kB), 99.4 s (apps2
t=689, swap_free 1936 kB), 88.7 s (apps t=1686, swap_free 3100 kB, 5 s before
the OOM kill of 1229). Packing ratio data/uses at the wall: 2.14–2.87 (uses
39.6–52.9 MB of RAM holding ~113 MB of swap data).

## (f) Did visits become fast again after eat.py ended?

Yes — in all three runs where eat.py ran to an OOM kill (before → after,
median/max, visits after the `eat.py ended` note):

| run | eat ended | before | after |
|---|---|---|---|
| hard | t=388 (killed t=378, anon 94436 kB) | med 1.8 / max 13.6 (n=26) | **med 1.4 / max 2.1** (n=15) |
| easy | t=278 (killed t=266, anon 50000 kB) | med 1.8 / max 13.6 (n=27) | **med 1.3 / max 2.0** (n=18) |
| hard2 | t=335 (killed t=326, anon 93168 kB) | med 1.9 / max 13.1 (n=26) | **med 1.4 / max 1.8** (n=15) |

Every after-visit is ≤2.1 s with 5–6 apps still open: the eaters' 50–94 MB of
anon memory, freed when the kernel killed them, is what the machine missed.
apps2: N/A (no eat phase — see anomalies); apps: N/A (no eaters).

## Anomalies, exactly as found

1. **apps2's fill argv was never recorded, and the earlier note for it was
   wrong.** watch.py died with X (t=829) before recording fill's death, so
   apps2-watch.csv has no ENDED line for fill. The CSV and fill.py's source
   together say: single invocation (one header; Trial opens append-mode and
   writes a header per init), **13 start() calls** (13 zygote-hit lines in
   apps2-fill.csv.log), **no eat.py note** (the eat phase always writes one →
   apps2 ran without --eat), open loop wrapped past the 9 installed apps
   (opens 10–13 = Write→AbiWord(1041) t=536, Paint→Oficina(1088) t=590,
   TurtleBlocks→TurtleArt(1123) t=741 → --apps ≥ 13). The earlier claim that
   apps2 ran `--apps 6 --eat 4` is unsupported by any line in the evidence —
   that ENDED line belongs to the hard and hard2 runs. Remaining detail, not
   explained: pid 1012 was launched via zygote but has no open row and no
   "did not open" note (ended t=487, 13740 kB) — consistent with a redundant
   Calculate launch single-instanced away (the open row at t=486 re-registers
   the same pid 784, which a fresh launch cannot produce — a window
   re-registration under a new key). Unproven; recorded.
2. **apps run wrap-around notes**: after the 9 installs, "Calculate did not
   open" (t=698 ≈ start 518 + PATIENCE 180), second AbiWord window (1089,
   t=928), "Paint did not open" (t=1146 ≈ start 966 + 180), second TurtleArt
   window (1229, t=1520). With --apps 60 the open loop kept going past the 9
   installed apps; two launches produced no window in 180 s.
3. **RESCUE stopped a process fill never tracked**: pid 1136 (apps, t=1510,
   26248 kB) is not among fill's open pids (758, 768, 800, 821, 844, 867,
   888, 911, 942, 1089, 1229) and fill never recorded its gone. Its pid range
   fits the windowless Paint launch (~966–1146): watch.py's "largest app"
   stopped a zygote child with no window. Consistent, unproven.
4. **datastore-service (1275) ended t=1554** (apps run) — not an OOM kill,
   no dmesg line; cause not recorded in the evidence.
5. **The longest visit (174.4 s) happened before zram was full** (apps t=872,
   zram 85%, avail 41 MB): a 90+ s silence and a multi-minute visit can occur
   at 85%, not only at the wall.
6. **zram_data is not monotonic**: apps reached 113932 kB at t=284, then 96852
   at t=874 — "full" is a state the device passes in and out of, not a
   one-way threshold. (Max observed anywhere: 113932 kB.)

## Method / reproduction

Per run, on .152 (all under xo-lock, owner-check rc=0 before restarts):

1. Fresh reboot; wait for SSH; `xo-lock show` held.
2. `sh /root/k45-tools/k45-run.sh pre c` — session gate (zygote up, window
   count, session reachable). hard2's gate: win_count 23, session 21.2 s,
   boot_id `020fd62d…`. NOTE: k45-run.sh on the card has no exec bit — invoke
   with `sh` (a direct call fails with "Permission denied" while a piped
   `tail` can mask the exit code).
3. Launch: `set -a; . /tmp/.k45-session.env; set +a; cd /root/memlimit;
   setsid python3 watch.py /root/k67-out-20261230/<run>-watch.csv > …log 2>&1
   </dev/null & sleep 10; setsid python3 fill.py …/<run>-fill.csv <argv> >
   …csv.log 2>&1 </dev/null &` — argv per the run table above (fill defaults
   read from source: --apps 60 --eat 0 --kind hard).
4. Poll; when fill writes its `end` note (or dies): `kill <watch pid>` (TERM),
   `dmesg > /root/k67-out-20261230/<run>-dmesg.txt`, copy all files to the Pi
   over an SSH pipe (`cat > file`; the card has no scp), sha256 both ends.
5. After hard2 (the last run): `/root` chmod 755 → 700 (A-422 §6),
   `xo-lock release systems` → lock free. The card's tools stay in
   /root/memlimit (700 dir; re-chmod if another night is needed).

Recorded argv sources: watch.py's ENDED lines (apps, hard, easy, hard2) and,
for apps2, the CSV + fill.py source behaviour (anomaly 1).

## What this report does not say

No conclusions about cures, fixes or design changes — A-420 §5 asks for the
record of what happened on the real machine, and rule 12 keeps design changes
with the architect. The VM counterpart with the emulated numbers is
`k67-vm-memory-wall-2026-12-30.md`; the real machine's wall came at the same
place in every run (zram ~113.9 MB full, avail ~1 MB), but the deaths around
it differ run to run, and anomalies 1–6 above are open questions, not findings.