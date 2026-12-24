# sdbench on a stock XO-1 (owner, 2026-12-20; Extreme PRO added 2026-12-21)

Six cards, one at a time, in a stock XO-1 (`xo-2B-E7-47`: OLPC OS with kernel 2.6.25 from 2008, Python 2.5.1, Geode
at 431 MHz, runlevel 3). Same script and settings as the smarty run (1 GiB span, 20 s limits, 2000 files).
Raw result dirs: `workshop/reports/sdbench-xo1-stock-2026-12-20/`. All six runs completed. A seventh card, the SanDisk
Extreme PRO 32 the owner bought as a reference, ran on 2026-12-21 on the same XO, same settings, and completed.

Every card came up as "high speed SDHC" with DMA. The old kernel also handled the 64 GB Samsung (SDXC): it ran the
test fine, so docs/SDBENCH.md's warning about 64 GB cards on old kernels was too cautious (whether it saw the full
64 GB isn't recorded). The old kernel decodes the CID date wrongly (2003-2005, months 13/14), so use smarty's dates.

| card | seq read MB/s | seq write MB/s | rand 4K read IOPS (p50 / max ms) | rand 4K sync write IOPS (p50 / p99 / max ms) | small files written per s |
|---|---|---|---|---|---|
| SanDisk Ultra 32 A1 | 17.1 | 10.2 | 1085 (0.89 / 2.2) | **551** (1.21 / 5.7 / 46) | 453 |
| Kingston Canvas Select Plus 32 A1 | 17.1 | **11.5** | 990 (0.97 / **154**) | **626** (1.19 / 5.0 / 45) | **529** |
| SanDisk Industrial 16 | 16.6 | 7.9 | 941 (0.91 / 2.0) | 384 (1.64 / 7.8 / 143) | 452 |
| SanDisk Ultra 16 A1 | 16.6 | 7.7 | 997 (0.92 / 3.7) | 379 (1.64 / 12.4 / 116) | 369 |
| Samsung EVO 64 | 17.2 | 8.7 | 1000 (1.00 / 2.2) | 307 (3.10 / 6.8 / **14**) | 312 |
| SanDisk Extreme PRO 32 (2026-12-21) | 17.3 | **12.1** | **1159** (0.86 / 2.5) | 537 (1.45 / **3.6 / 7**) | **555** |
| **Patriot 32 (.152's old card)** | 16.1 | 8.0 | 980 (0.97 / 30) | **86** (5.91 / **50** / 157) | **34** |

## What it shows

1. **Reads are the same on every card.** Sequential 16.1-17.2 MB/s is the XO-1's slot limit, the same figure our 6.18
   kernel got (K20, 17.1), so the 2008 kernel doesn't hold reads back. Small reads take about 0.9-1.0 ms on every
   card; the XO itself sets that (Python is 0.067 ms of it). smarty's 2-3x spread between cards disappears here.
2. **Writes are where cards differ, by up to 15x.** Journal saves and log writes are small writes.
   - **The Patriot, .152's card until today, is by far the worst:** 86 small writes a second against 300-626, and
     34 small files a second against 312-529. Its CID (MID 0x28, OID "BE", blank name and date) matches the K20/K22
     card exactly. That ID is the one commonly listed for Lexar-made controllers, so it's a budget card rather than
     the fake K20 suspected; A-148 already softened that. In this run, with the test area freshly written, its reads
     didn't stall (worst 30 ms); K22 found the stalls in never-written and two weak areas. This card explains much of
     what the XO felt like.
   - **Best on the XO-1: SanDisk Ultra 32 A1 and Kingston Canvas Select Plus 32 A1.** The Kingston writes fastest
     but again had one long pause (a 154 ms read here; a 110 ms write and a slow stat walk on smarty). The SanDisk
     Ultra 32 A1 is close behind with no spikes. **It's the card now in .152: the right pick.**
   - **Samsung EVO 64:** middling write speed but the steadiest (worst write 14 ms).
3. **Sequential writes are 8-11.5 MB/s against 16-34 on smarty.** A run under our 7.3 kernel (the owner's USB stick
   plan) will show whether that's the old kernel or the slot.
4. **CPU:** about 40-60 µs of process CPU per 4K read and 65-67 µs for a cached read in Python 2.5, so the 431 MHz
   Geode spends real time per I/O but is not the main cost of a ~0.9 ms read.

**The SanDisk Extreme PRO 32 (added 2026-12-21):** the best all-round card on the XO-1, but only by a little. It
has the fastest sequential writes (12.1 MB/s), the most small files written per second (555, vs 529 for the
Kingston and 453 for the SanDisk Ultra 32 A1), the fastest small reads (1159 a second), and by far the steadiest
writes (worst 7 ms, vs 14 ms for the Samsung and 45-46 ms for the other good cards). Its small-write rate (537 a
second) sits between the SanDisk Ultra 32 A1 (551) and the Kingston (626). Reads are the XO's slot limit, as for
every card. CID: name SP32G, MID 0x03 (SanDisk), OEM "SD"; the old kernel shows its date as 08/2006, wrongly as
usual. **The advice doesn't change:** a SanDisk Ultra A1 gets you most of the way; the Extreme PRO is the smoothest
card we've measured if you have one spare, but it isn't worth buying for an XO-1.

**Card advice, settled:** for XO-1s, a name-brand A1 card (SanDisk Ultra A1 or Kingston Canvas Select Plus A1);
nothing faster helps reads, and small-write speed is what matters. Retire the Patriot.
