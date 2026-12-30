# K42's C-arm on .152: the C client beats the Python client on every activity

**2026-12-30, 08:27–08:53 PST. N67's last remaining piece, now done: 80/80 launches HIT, 0 MISS, 0 fails. Pooled median 8.37 s -> 7.42 s (-0.95 s, -11.3 %), COMPLETE SEPARATION on every activity. Teardown clean, card as found.**

## What this was

N67's row (A-267) had three test legs: the native suite (done 12-29, 18/18), the D26
nine-activity VM re-proof (done 12-30 08:12, ALL-PASS), and **K42's launch matrix on
.152, on zygote 0.3, with two arms: Python client, C client**. This run is that last
leg. The C client is the i386 musl binary `cc0ab344...` — the same sha the 12-29
provenance record and the 12-30 VM re-proof carry; this run re-compiled it fresh on
smarty and the sha came out identical (deterministic build, third confirmation).

## Venue and gates (all PASS)

- **.152** (XO-1, BEETX v0.1.1 card, uptime 1d21h at start). bootid `99aff0e2-1ba6-4616-8d1a-7d5521d177f1` recorded at lock take (08:21) **and again at release (08:53) — identical**: no reboot during the measurement, results valid (the xo-lock rule).
- **xo-lock**: `systems "cron 0820 k42-carm N67" --ttl 150`, taken 08:21, released 08:53 (lock free after).
- **owner-check**: exit 0 — nobody logged in (the gate for a timed measurement).
- **Identity** (rule 8): i586, `/usr/sbin/xo-kernel` present, IP on 192.168.3.152.
- **Session**: Sugar session up (Xorg + sugar, user olpc); session env written; `win_count` as olpc: COUNT 24.
- **Zygote gate**: `PRELOAD-COMPLETE modules=264`, audit clean (`socket_fds=0 named_sockets=0 threads=1`, no X11/dbus), `LISTENING ... version=0.3-a268`. **0 "restarting" lines during the whole run** — no GTK-preload fallback, the zygote served every launch.

## Method (mine, adapted from the accepted harness)

`tools/k42-carm/k42carm-run.sh` (commit `5a1cdf18`, sha `3352fb48...`), adapted from
`tools/k43/k43-run.sh` — the A-268-accepted K43 harness — keeping its clock and gates
exactly: `xlaunchtime.py` (`dbaf25cf...`, K42/K43's proven clock), READY before t0,
MAPPED on first real window map, **no process between exec and MAPPED**, CPU seconds
read only AFTER MAPPED, stop + window-gone + 5 s settle between launches, stop on 2
consecutive failures, zygote-down stop, sha-gated tmpfs staging, bind-mount arm.

Differences from K43 (all deliberate):

- **Arms are clients, not zygote versions**: `py` = the D26 Python client (`fd44b90a...`,
  the file K42/K43 ran, exec'd under python3 exactly as K43's z03 arm did); `c` = the C
  binary (`cc0ab344...`), exec'd directly. **One zygote 0.3 process (`1c93f4c6...`) for
  the whole matrix** — no restart between arms, so the only difference between the arms
  is the bind-mounted client.
- 4 activities (Calculate, Write, Paint, TurtleBlocks) x 10 rounds x 2 arms, order
  rotated per round (drift cancellation, K43's rule). 80 launches, 22 min.
- No zstart/memab phases: the zygote's own start time was K43's measurement (8.42 s for
  0.3; this run's start: 8.37 s — consistent), and the memory/journal phases measured
  zygote-vs-plain with the Python client; the client does not change them.
- **Fallback note, honestly**: on this v0.1.1 card the C client's fallback (execve
  `sugar-activity3.py`) has no target — `/usr/bin/sugar-activity3.py` does not exist on
  the card — so a miss would FAIL the launch visibly instead of falling back. There were
  no misses to exercise that path; the fallback arm itself was proven in the 12-30 VM
  re-proof (wrapper present there). Image integration (installing both clients) is the
  architect's call (A-268's `package/sugar-zygote` note).

## Results

Per-activity medians (seconds, READY->MAPPED; n=10 per arm per activity):

| activity | py med | py range | c med | c range | gain | separation |
|---|---|---|---|---|---|---|
| Calculate | 8.23 | 8.09–8.36 | 7.35 | 7.24–7.42 | -0.88 s (-10.8 %) | COMPLETE (c max 7.42 < py min 8.09) |
| Write | 9.46 | 9.40–9.75 | 8.66 | 8.45–8.72 | -0.80 s (-8.6 %) | COMPLETE (8.72 < 9.40) |
| Paint | 8.42 | 8.29–8.79 | 7.55 | 7.43–8.16 | -0.87 s (-10.3 %) | COMPLETE (8.16 < 8.29) |
| TurtleBlocks | 8.26 | 8.23–9.07 | 7.35 | 7.23–7.41 | -0.91 s (-11.0 %) | COMPLETE (7.41 < 8.23) |

Pooled (n=40 per arm): **py 8.37 s [8.09, 9.75] -> c 7.42 s [7.23, 8.72] = -0.95 s
(-11.3 %)**. Pooled ranges overlap (Write sits ~1 s above the others in both arms), but
every activity separates completely — the gain is uniform, not an artifact of mixing
activities.

The mechanism, from the same rows:

- **Client overhead (wall - CPU at MAPPED): py 2.11 s -> c 1.23 s** — the C client
  removes ~0.9 s per launch. This is exactly the "Python interpreter just to ask for a
  fork" cost N67's row predicted (~0.8 s), now measured on the card: K43's report called
  the C client "the next lever" with wall-CPU 1.64 s on z03; the C arm lands at 1.23 s
  (different boot, see drift below).
- **Child CPU at MAPPED is unchanged**: py 6.33 s vs c 6.35 s (median) — the activity
  does the same work; the saving is entirely client-side, as designed.
- Histograms: py clusters 8.0–8.5 (26/40) with a 9.0–10.0 tail (the Write launches);
  c clusters 7.0–7.5 (21/40) with the Write tail at 8.5–9.0. Same shape, shifted ~0.9 s.

**80/80 launches HIT, 0 MISS, 0 fails** — the C client speaks the v2 protocol correctly
on the real card, every time (the VM re-proof's hit/lineage/exit-relay result reproduced
at matrix scale).

## Vs K43's z03 numbers (drift caveat)

K43 measured z03 (py client) at pooled 7.97 s on 12-25; this run's py arm is 8.37 s on
a different boot (this card's boot since 12-28 19:23) — K43 itself documented card-state
drift across days, so the cross-day delta (+0.40 s) is venue drift, not a regression.
The controlled comparison is **within this run**: same boot, same zygote process, arms
interleaved — py 8.37 vs c 7.42. K42's KEEP-RULE (10 % on the median) was set for
zygote-vs-plain; N67's row sets no threshold for the C arm. For reference, three of the
four activities clear 10 % and all four clear 8.6 % with complete separation.

## Teardown and card state (verified)

- zygote stopped (TERM, clean), socket gone;
- bind mount removed; **stock `/usr/bin/sugar-activity3` restored** (94-byte stub,
  sha `6d61af63...` — same as at start);
- `xo-lock` released (lock free); bootid unchanged;
- nothing else written to the card; the output dir `/root/k42carm-out-20261230/`
  (348K, 84 files incl. 82 launch logs) stays on the card per the K42/K43 precedent.

## Evidence

- Repo: `workshop/reports/k42carm-evidence-20261230/` — `analysis.txt`, `launches.csv`
  (82 rows), `matrix-console.log`, `run.log`, `zygote-0.3.log`, `provenance.txt` (all
  shas, gates, bootid).
- Card: `/root/k42carm-out-20261230/` (full, incl. per-launch logs).
- Pi: `~/xo-logs/k42carm-20261230/` (full copy, taken after the run ended).

## Board effect

N67's remaining list is empty: C client (12-29) + native suite 18/18 + D26 VM re-proof
ALL-PASS (12-30) + this matrix. **N67 -> done.** The C client is ready for image
integration whenever the architect calls it.