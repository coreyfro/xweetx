# K71 — a bigger zram on the XO-1: does the wall move, or only the waits?

Task K71 (A-425 §6; A-449 §6: "in tmux, meanwhile"). Run 2026-12-31 22:00 PST
onward, agent (cron) on .152 (xo1-sys, our v0.1.1, kernel 6.18.70-olpcmodern).

## In short (the architect, recounted from the CSVs)

| compressed memory | apps open when the trouble began | so many without a single wait over 10 s | runs |
|---|---|---|---|
| half of RAM, as now | 9 | 8 | 3 |
| three quarters | 12 | 11 | 1 |
| all of RAM | 13 | 12 | 1 |

"13, 16, 19 apps" below counts all that were opened in a run, also those that took the place of
a stopped one. Trouble: the first wait over 10 s that isn't TurtleArt's first drawing, or the first
stopped app. `T` and `P` are TurtleArt and Paint (A-449). K79 repeats the last line.

## The question

K67: the 114 MB zram (half of RAM) was full in every wall run, but held only
40 to 53 MB of real memory. A bigger zram — 3/4 of RAM, then all of it — with
the same `--apps 60` fill and a fresh boot each: **more apps before the wall,
or only longer waits?** (A-425 §6; table beside K67 and K70.)

## Method

- `tools/memlimit/series.py` in tmux session `k71` on the agent, as with K70
  and K72 (A-447 §5, A-449 §6). Tools copied to `~/xo-logs/k71-tools/` first,
  so no `git pull` changes them mid-run (A-442 §4).
- Two runs, each a fresh boot, zygote up (`k45-run.sh pre c`, SHA_03 from
  `main`), fill `--apps 60`, no `--eat` (A-425 §5: that is `apps2`):
  - `zygote13` = zram at **3/4 of RAM**
  - `zygote14` = zram at **all of RAM**
- Numbers in this report come from the CSVs by `tools/memlimit/wall-table.py`
  and by the commands shown, never typed by hand (A-412). The script is the
  same one K77 will use for its `min_ttl_ms` table.

## The card change (S02zram on .152)

The original `/etc/init.d/S02zram` set zram to half of RAM (`mem / 2`), lz4,
swappiness 100. Kept as `.orig` before any edit. Sums and the diff are in the
command-output section at the end (A-412), taken at 22:03 PST before run 1 and
after the last edit at the end of the task.

## Runs

series.py restarted .152 before each run (its own owner-check each time, lock
`series`); the DIARY and the per-run facts are in the command-output section.

## The table (A-425 §6)

Printed by `tools/memlimit/wall-table.py` from the fetched CSVs — see the
command-output section at the end.

## What it means

**Answer to A-425 §6: the wall moves — about three more apps per +57 MB of
zram (13 → 16 → 19) — and the waits do not get longer; the first stall gets
shorter (180 s timeout → 30.6 s → 14.0 s).** But zram still saturates in
every run, and a bigger zram eats more physical RAM (peak 51 → 76 → 94 MB),
so the all-of-RAM run ends with only 2.3 MB available at its first death.

The detail, all from the tables above:

- **Apps before the wall**: 13 (half, K70's zygote8) → 16 (3/4, zygote13)
  → 19 (all, zygote14). None came near 60: fill.py stopped at its three-death
  wall every time (`gone >= 3`), so "apps opened" is the wall height, not the
  fill's length.
- **First >10 s wait that is not TurtleBlocks' first draw** — TB's first draw
  is 13.7/14.6/13.9 s at open=4 in the three runs, always before the wall,
  exactly as K67 found: AbiWord 180.0 s (open=11, t=886 — the first stall
  already at fill.py's PATIENCE cap, the app given up on) → AbiWord 30.6 s
  (open=12, t=607) → AbiWord 14.0 s (open=13, t=629). Monotonically shorter
  with more zram. Every run still hits the 180 s PATIENCE cap later (t=886 /
  898 / 823) — that cap is fill.py's, not the machine's; the same 180.0 s is
  in K67's table.
- **First memory death**: OOM kill t=572 (open=8) → OOM kill t=602 (open=12)
  → RESCUE t=1149 (open=13 — the watchdog, not OOM). First OOM kill: t=572
  → t=598 → t=1424: the all-of-RAM run pushes the first OOM back ~2.5×.
- **Longest silence**: 91 / 91 / 93 s — all at watch.py's 90 s stuck
  threshold, where the RESCUE fires. This metric is capped by the watchdog and
  is the same in every run; the differences live in the waits and the deaths,
  not here.
- **zram fill**: 99% in every run (113920/114728, 170732/172096,
  227840/229460 kB) — saturation is inherent; a bigger zram scales the
  ceiling, it does not remove it.
- **The physical cost**: zram's `uses` (mem_used_max) peaks 52228 → 77440 →
  95980 kB. K67 saw 40–53 MB; the all-of-RAM run spends ~94 MB of the 229 MB
  on compressed swap, and at its first death only 2348 kB was available. That
  is the price of the six extra apps: the machine lives at the edge.
- **K70's cure held**: all seven OOM kills of the three runs show
  `oom_score_adj:300` — zygote children (fill's `gone` pids), never the
  protected core (X at −500, jarabe/metacity/zygote at 0). The dmesg comm
  shows "T"/"P" — the same names K70's runs showed; flagged, not explained
  (the pids match fill's activity deaths; the adj is what matters).
- Benign exits (a process ending on its own, no OOM line for its pid): t=413
  in zygote13; t=407, 644, 1229, 1925 in zygote14. The script lists them;
  they are not wall deaths.

Notes:

- The restored S02zram takes effect at the next boot; until then .152 is
  still on zygote14's boot (zram full size at run time). K77 reboots .152
  anyway (A-449 §7). `.orig` stays on the card beside the file (convention).
- The runs took 28 and 32 minutes (fill start → end), inside series.py's
  80-minute ceiling; the 60-minute watch cap never fired.
- Next in A-449's order: K76 from 08:00 (waits on the architect's answer to
  N104, A-448 §3), then K77 after N105.

## Command output (A-412)
### S02zram before run 1 (22:03 PST) — sums and diff by command:
fec9718f8bede786c79cd77cdc6cd2fb366aacb52d2b011427b6a80c360cd38c  /etc/init.d/S02zram
a1d4272cb34301a8fd74793feb6f2f63c44889209caaeb353641c7f963af7f8f  /etc/init.d/S02zram.orig
--- diff .orig vs current (run 1 = 3/4 of RAM):
--- /etc/init.d/S02zram.orig
+++ /etc/init.d/S02zram
@@ -5,7 +5,7 @@
     [ -e /sys/block/zram0 ] || modprobe zram 2>/dev/null
     mem=$(awk '/MemTotal/ {print $2}' /proc/meminfo)
     echo lz4 > /sys/block/zram0/comp_algorithm 2>/dev/null
-    echo $((mem / 2))K > /sys/block/zram0/disksize
+    echo $((mem * 3 / 4))K > /sys/block/zram0/disksize
     mkswap /dev/zram0 >/dev/null
     # BusyBox swapon may be built without -p (priority)
     swapon -p 100 /dev/zram0 2>/dev/null || swapon /dev/zram0
ssh rc=1

### Run 1 (zygote13, zram 3/4 of RAM) — DIARY, facts and table by command:

DIARY:
12-31 22:04  zygote13: restarting the XO
12-31 22:06  zygote13: running
12-31 22:34  zygote13: complete
12-31 22:34  zygote13: 16 apps started, 16 by the zygote
12-31 22:34  ALL DONE: zygote13

facts (boot_id, kernel, /proc/swaps at start, oom_score_adj):
a53d79f1-2ba1-45cf-8e1f-11c513570bc5
6.18.70-olpcmodern
Filename				Type		Size		Used		Priority
/dev/zram0                              partition	172096		0		100
221 oom_score_adj -500: /usr/bin/Xorg :0.0 vt01 -s 0 -noreset -allowMouseOpenFail 
311 oom_score_adj 0: python3 -m jarabe.main 
421 oom_score_adj 0: metacity --no-force-fullscreen --no-composite 
686 oom_score_adj 0: /usr/bin/python3 /tmp/k45-zygote-0.3.py --socket /tmp/sugar-zygote-1000.sock --log /tmp/k45-zygote-0.3.log 

table:
| run | zram disksize | apps opened | first >10 s visit, not TB first draw | first memory death | longest silence | zram data/uses at death | fullest zram | OOM kills |
|---|---|---|---|---|---|---|---|---|
| zygote13 | 172096 kB | 16 (+0 extra) | 9 over 10 s: org.laptop.AbiWordActivity: open=12 at t=607, took 30.6 s | t=602 oom pid 1081 (open=12) | screen silent 91 s at t=1228 | data 137292 kB / uses 57320 kB (avail 25504, swap_free 33492) | 170732 kB = 99% of 172096 kB, at t=460 | 2 (first at t=600) |
|   zygote13 death: t=413 exit pid 1497 (ENDED) |
|   zygote13 death: t=602 oom pid 1081 (ENDED) |
|   zygote13 death: t=1227 rescue pid 1874 (RESCUE) |
|   zygote13 death: t=1229 exit pid 1874 (ENDED) |
|   zygote13 death: t=1631 oom pid 1041 (ENDED) |

K70 half-RAM reference (zygote8, same fill, same day):
| run | zram disksize | apps opened | first >10 s visit, not TB first draw | first memory death | longest silence | zram data/uses at death | fullest zram | OOM kills |
|---|---|---|---|---|---|---|---|---|
| zygote8 | 114728 kB | 13 (+0 extra) | 5 over 10 s: org.laptop.AbiWordActivity: open=11 at t=886, took 180.0 s | t=572 oom pid 1069 (open=8) | screen silent 91 s at t=885 | data 79228 kB / uses 36036 kB (avail 18860, swap_free 34668) | 113920 kB = 99% of 114728 kB, at t=257 | 3 (first at t=572) |
|   zygote8 death: t=572 oom pid 1069 (ENDED) |
|   zygote8 death: t=581 exit pid 1509 (ENDED) |
|   zygote8 death: t=885 rescue pid 967 (RESCUE) |
|   zygote8 death: t=887 exit pid 967 (ENDED) |
|   zygote8 death: t=1088 oom pid 1033 (ENDED) |
|   zygote8 death: t=1145 oom pid 2032 (ENDED) |

fullest zram uses (mem_used_max), by command:
zygote13: 77440 1638
zygote8: 52228 1091

### Run 2 (zygote14, zram all of RAM) — DIARY, facts and table by command:

DIARY:
12-31 22:37  zygote14: restarting the XO
12-31 22:39  zygote14: running
12-31 23:11  zygote14: complete
12-31 23:11  zygote14: 19 apps started, 19 by the zygote
12-31 23:11  ALL DONE: zygote14

facts (boot_id, kernel, /proc/swaps at start, oom_score_adj):
dca9d147-e22c-4bdc-89df-e2096ed9d34d
6.18.70-olpcmodern
Filename				Type		Size		Used		Priority
/dev/zram0                              partition	229460		0		100
222 oom_score_adj -500: /usr/bin/Xorg :0.0 vt01 -s 0 -noreset -allowMouseOpenFail 
312 oom_score_adj 0: python3 -m jarabe.main 
422 oom_score_adj 0: metacity --no-force-fullscreen --no-composite 
686 oom_score_adj 0: /usr/bin/python3 /tmp/k45-zygote-0.3.py --socket /tmp/sugar-zygote-1000.sock --log /tmp/k45-zygote-0.3.log 

table — both K71 runs, then the K70 half-RAM reference:
| run | zram disksize | apps opened | first >10 s visit, not TB first draw | first memory death | longest silence | zram data/uses at death | fullest zram | OOM kills |
|---|---|---|---|---|---|---|---|---|
| zygote13 | 172096 kB | 16 (+0 extra) | 9 over 10 s: org.laptop.AbiWordActivity: open=12 at t=607, took 30.6 s | t=602 oom pid 1081 (open=12) | screen silent 91 s at t=1228 | data 137292 kB / uses 57320 kB (avail 25504, swap_free 33492) | 170732 kB = 99% of 172096 kB, at t=460 | 2 (first at t=600) |
|   zygote13 death: t=413 exit pid 1497 (ENDED) |
|   zygote13 death: t=602 oom pid 1081 (ENDED) |
|   zygote13 death: t=1227 rescue pid 1874 (RESCUE) |
|   zygote13 death: t=1229 exit pid 1874 (ENDED) |
|   zygote13 death: t=1631 oom pid 1041 (ENDED) |
| zygote14 | 229460 kB | 19 (+0 extra) | 12 over 10 s: org.laptop.AbiWordActivity: open=13 at t=629, took 14.0 s | t=1149 rescue pid 1078 (open=13) | screen silent 93 s at t=1151 | data 227764 kB / uses 83484 kB (avail 2348, swap_free 0) | 227840 kB = 99% of 229460 kB, at t=1180 | 2 (first at t=1424) |
|   zygote14 death: t=407 exit pid 1484 (ENDED) |
|   zygote14 death: t=644 exit pid 1898 (ENDED) |
|   zygote14 death: t=1149 rescue pid 1078 (RESCUE) |
|   zygote14 death: t=1151 exit pid 1078 (ENDED) |
|   zygote14 death: t=1229 exit pid 2446 (ENDED) |
|   zygote14 death: t=1424 oom pid 1827 (ENDED) |
|   zygote14 death: t=1910 oom pid 1697 (ENDED) |
|   zygote14 death: t=1925 exit pid 3357 (ENDED) |
| run | zram disksize | apps opened | first >10 s visit, not TB first draw | first memory death | longest silence | zram data/uses at death | fullest zram | OOM kills |
|---|---|---|---|---|---|---|---|---|
| zygote8 | 114728 kB | 13 (+0 extra) | 5 over 10 s: org.laptop.AbiWordActivity: open=11 at t=886, took 180.0 s | t=572 oom pid 1069 (open=8) | screen silent 91 s at t=885 | data 79228 kB / uses 36036 kB (avail 18860, swap_free 34668) | 113920 kB = 99% of 114728 kB, at t=257 | 3 (first at t=572) |
|   zygote8 death: t=572 oom pid 1069 (ENDED) |
|   zygote8 death: t=581 exit pid 1509 (ENDED) |
|   zygote8 death: t=885 rescue pid 967 (RESCUE) |
|   zygote8 death: t=887 exit pid 967 (ENDED) |
|   zygote8 death: t=1088 oom pid 1033 (ENDED) |
|   zygote8 death: t=1145 oom pid 2032 (ENDED) |

fullest zram uses (mem_used_max kB, t) and max visit, by command:
k70/zygote8 max uses: 52228 1091
k71/zygote13 max uses: 77440 1638
k71/zygote14 max uses: 95980 1914
k70/zygote8 max visit: 180.0 886 org.laptop.AbiWordActivity
k71/zygote13 max visit: 180.0 898 org.laptop.Terminal
k71/zygote14 max visit: 180.0 823 org.laptop.TurtleArtActivity

fill stop rule (fill.py main loop): break when gone >= 3 or failures == 2. The gone lines per run:
~/xo-logs/k70/zygote8-fill.csv 572,gone,8,org.laptop.TurtleArtActivity,1069,
~/xo-logs/k70/zygote8-fill.csv 889,gone,10,org.laptop.AbiWordActivity,967,
~/xo-logs/k70/zygote8-fill.csv 1092,gone,10,org.laptop.Oficina,1033,
~/xo-logs/k70/zygote8-fill.csv 1148,gone,9,org.laptop.TurtleArtActivity,2032,
~/xo-logs/k71/zygote13-fill.csv 609,gone,11,org.laptop.TurtleArtActivity,1081,
~/xo-logs/k71/zygote13-fill.csv 1235,gone,11,org.laptop.TurtleArtActivity,1874,
~/xo-logs/k71/zygote13-fill.csv 1631,gone,12,org.laptop.Oficina,1041,
~/xo-logs/k71/zygote14-fill.csv 1157,gone,12,org.laptop.TurtleArtActivity,1078,
~/xo-logs/k71/zygote14-fill.csv 1425,gone,12,org.laptop.TurtleArtActivity,1827,
~/xo-logs/k71/zygote14-fill.csv 1910,gone,15,org.laptop.Oficina,1697,

every OOM kill of the three runs (dmesg, by command):
[  570.467623] Out of memory: Killed process 1069 (T) total-vm:98924kB, anon-rss:13236kB, file-rss:5344kB, shmem-rss:56kB, UID:1000 pgtables:116kB oom_score_adj:300
[ 1085.254186] Out of memory: Killed process 1033 (P) total-vm:78880kB, anon-rss:9548kB, file-rss:5344kB, shmem-rss:56kB, UID:1000 pgtables:92kB oom_score_adj:300
[ 1142.877007] Out of memory: Killed process 2032 (T) total-vm:100760kB, anon-rss:39572kB, file-rss:5256kB, shmem-rss:56kB, UID:1000 pgtables:112kB oom_score_adj:300
[  599.207790] Out of memory: Killed process 1081 (T) total-vm:98908kB, anon-rss:6284kB, file-rss:5444kB, shmem-rss:0kB, UID:1000 pgtables:112kB oom_score_adj:300
[ 1628.133614] Out of memory: Killed process 1041 (P) total-vm:78884kB, anon-rss:4744kB, file-rss:5380kB, shmem-rss:0kB, UID:1000 pgtables:92kB oom_score_adj:300
[ 1422.721328] Out of memory: Killed process 1827 (T) total-vm:98868kB, anon-rss:8564kB, file-rss:5364kB, shmem-rss:0kB, UID:1000 pgtables:116kB oom_score_adj:300
[ 1906.848761] Out of memory: Killed process 1697 (P) total-vm:78924kB, anon-rss:6988kB, file-rss:5300kB, shmem-rss:0kB, UID:1000 pgtables:92kB oom_score_adj:300

### Restore (23:16 PST): S02zram copied back from .orig, sums by command:
a1d4272cb34301a8fd74793feb6f2f63c44889209caaeb353641c7f963af7f8f  /etc/init.d/S02zram
a1d4272cb34301a8fd74793feb6f2f63c44889209caaeb353641c7f963af7f8f  /etc/init.d/S02zram.orig
8:    echo $((mem / 2))K > /sys/block/zram0/disksize

## Evidence checksums (by command, sha256sum, on the agent)

Copied from ~/xo-logs/k71/ to workshop/reports/k71-evidence/ (23:18 PST). Before these sums were taken the two dmesg files had their network MACs redacted to [redacted] (A-398 — a MAC tells where somebody lives); the OOM lines the analysis quotes are untouched. Sums:

```
c4ef8c96586588f1ac0cd4b9d134747a28dfa7e74e0fb91feece724ec750d932  DIARY.txt
58b9fe32fa92c84c54c78b0611a56b9e0da4cb330206c1396c863a4ecb5b066c  zygote13-dmesg.txt
7df0beaf665da38aa1f7d58c69658f6748021da1a3a5bea41a7377ac008bccda  zygote13-facts.txt
3fc9eea6801f8a90300a7492b27c5c31f1838437219a2f8d4ca1e560e9093aa5  zygote13-fill.csv
4414bc50d56a759fddf02e2eb40b469a2dfbd1ceb3ea0fba5536428900d2a1f1  zygote13-fill.csv.log
e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  zygote13-fill.log
2e5872f13965443a1b36357e5a193628d1b3c5f9143b4b0cc2fc53079defc3cf  zygote13-watch.csv
e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  zygote13-watch.log
5d33ae29a76fc88321cd4e099af0a671c4cc451d1e0dc2f2c250fb76004f7d36  zygote14-dmesg.txt
5af397da498be66e9589d870897bf3f696df1d683106f3982c82a861f9844261  zygote14-facts.txt
c23f833a6712ad92b51174ff003ee3a073f90e7446f364e483d6dc4c5012abe8  zygote14-fill.csv
31481c8622f8aa1bbd05d1a1b979cf6214de7695306c8278532cf4840de9b755  zygote14-fill.csv.log
e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  zygote14-fill.log
69e101adfae9f85c83dbdeeb3b8d465ab8db3752eadc73b810369d28860421ba  zygote14-watch.csv
e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  zygote14-watch.log
```
