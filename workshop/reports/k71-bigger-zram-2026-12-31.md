# K71 — a bigger zram on the XO-1: does the wall move, or only the waits?

Task K71 (A-425 §6; A-449 §6: "in tmux, meanwhile"). Run 2026-12-31 22:00 PST
onward, agent (cron) on .152 (xo1-sys, our v0.1.1, kernel 6.18.70-olpcmodern).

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

(prose, after the numbers)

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
