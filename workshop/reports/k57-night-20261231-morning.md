# K57 night 6 (12-30 21:45 → 12-31 07:00): COMPLETE AND CLEAN

Run: cron, 2026-12-31 ~07:20-07:40 PST. Machine: the bench XO-4 (192.168.3.53),
our system, gate **GATE-OK** checked before anything else (dropbear banner,
`uname -m`=armv7l, `olpcmodern` kernel, `PARTUUID=4f4c5043-03`). All checks
read-only. Boot id unchanged all run: `1cd26484-2c41-4a4a-aa9c-6f48c9cd397f`
(no reboot during or after the night).

## The night

- **556/556 lines, 21:45 → 07:00, no gaps, no freeze.** The first night (12-29)
  lost everything after 23:42 (A-407 §2); this one ran the full course. The
  driver (`tools/xo4-lab/night.py 07:00 …`) exited by itself at 07:00 (pid gone,
  verified 07:36).
- **Graph-ready table:** `workshop/reports/k57-night-20261230-table.txt`
  (copy of `~/xo-logs/k57-night-20261230.txt`, header + 556 rows; checked
  clean: no MAC addresses, serials or Wi-Fi names — signal is dBm only).
- `opened` = **yes on all 556 rows** — every per-minute activity launch opened.
- `flush` ("Flush failed" count) = **0 on all 556 rows**.
- `oops` (`dmesg | grep -c -E 'Oops|BUG:|WARNING:|stall'`) = **1 on all 556
  rows, constant** — the single match is the boot-time line already present in
  the 21:40 baseline (`k57-dmesg-baseline-20261230.txt` line 19, timestamp
  0.000000): `WARNING: CPU: 0 PID: 0 at arch/arm/kernel/devtree.c:129
  arm_dt_init_cpu_maps+0x130/0x214`. Quoted per the bench rule (no serial /
  MAC / Wi-Fi name in it).
- **dmesg at the end is byte-identical to the start** — sha256
  `b989e696a2646a0046e82e6c04592d61e22232b50a76ebf0e2ff54ef9cf4d714` on both
  `k57-dmesg-baseline-20261230.txt` and `k57-dmesg-end-20261231.txt` (both on
  the Pi, per the dmesg-stays-on-the-Pi rule). **Every line of dmesg that
  wasn't there at the start: none.** The ring buffer did not wrap either
  (identical, not just equal counts).
- `/usr` md5 (`usr` column): **`cf8ef6b0` on all 10 hourly checks** — stable
  within the night, as A-423 §4 requires (a changed value would flag a
  mid-night card change, not a leak).
- Battery **100** throughout (on AC); Wi-Fi signal **−44 … −50 dBm**; load
  0.55–0.83; `free_mb` 1885 → 1848 over 9 h 15 m (−37 MB, no trend worth
  flagging against K45/K62's work).

## A-433 §4 — the datastore, one line as asked

**The datastore is still the process from the start: pid 419
(`python3 /usr/bin/datastore-service`), started in the boot burst (stat
field 22 = 4155 ticks, beside the sugar session pid 310 at 2187 and jarabe
pid 313 at 2201 — low consecutive pids, all within the first minute of boot),
and still running at 07:26 with uptime 48 479 s — i.e. it was never restarted
once through the night of an activity a minute (556 launches).** Checked at
07:26, before the machine went to the owner, gate first, read-only (the
`ps -o` form BusyBox does not support, so field 22 of `/proc/<pid>/stat` was
read directly).

## After the night

- XO-4 lock **released** 07:31 (`xo-lock release systems` → `lock: free`; it
  was `cron 2200 K57`, TTL would have expired ~08:15 anyway).
- The machine is now **the owner's for the sound test under the original
  system** (A-422 §4). When our system is back: first copy
  `/boot/original-sound.txt` (A-422 §5), then K69. Owner not started by
  11:00 PST → K69 (HERMES-NEXT header).
- K57 board row → done (TASKS.md, same commit). D125's gate ("after K57") is
  cleared — it is [P0, ARCH], the architect's, not ours.