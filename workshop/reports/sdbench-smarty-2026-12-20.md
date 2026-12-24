# sdbench on smarty, first run (owner, 2026-12-20)

Five microSD cards in smarty's built-in reader, run by the owner with `tools/sdbench.py` (1 GiB span, 20 s
limits, 2000 files). Raw result dirs: `workshop/reports/sdbench-smarty-2026-12-20/`. The "Sandisk32" dir's label inside
reads "test1" (the first run, renamed afterwards).

The reader is PCI-attached and ran every card at **UHS-I SDR104 (200 MHz, 1.8 V)**. The XO-1's CaFe controller can't do UHS:
it runs SD High Speed (50 MHz, 3.3 V), about 25 MB/s raw and 17 MB/s measured (K20). So smarty's sequential numbers
say nothing about the XO-1. What carries over is the card's own latency for small reads and writes.

| card (CID name, date) | seq write MB/s | seq read 1M MB/s | rand 4K read IOPS (p50/p99 ms) | rand 64K read MB/s | rand 4K sync write IOPS (p50/p99/max ms) | cold stat walk (files/s) |
|---|---|---|---|---|---|---|
| Samsung EVO 64 (BC1S5, 03/2021, SDXC) | 28.2 | 83.6 | **4003** (0.27/0.32) | **23.7** | 688 (1.37/4.24/41) | 11274 |
| SanDisk Ultra 32 A1 (SD32G, 09/2022) | 33.5 | 83.4 | 3600 (0.29/0.43) | 15.2 | **767** (0.86/5.32/46) | 14609 |
| SanDisk Ultra 16 A1 (SL16G, 06/2023) | 10.5 | 80.0 | 2687 (0.36/0.65) | 13.3 | 515 (1.24/7.30/66) | 15552 |
| Kingston Canvas Select Plus 32 A1 (SD32G Phison, 10/2019) | 15.9 | 62.8 | 2631 (0.39/0.58) | 14.7 | **786** (0.80/4.74/**110**) | **1060** |
| SanDisk Industrial 16 (SA16G, 02/2023) | **34.5** | 81.7 | 2449 (0.31/1.03) | 10.6 | 452 (1.16/7.96/**11.6**) | 14818 |
| SanDisk Extreme PRO 32 (SP32G, 02/2026; added 2026-12-21) | **62.2** | **84.4** | 3942 (**0.26**/0.42) | 18.3 | **865** (**0.67**/**2.53**/9.6) | **16293** |

## What it means for the XO-1

1. **Every good card here reads small blocks in about 0.3 ms.** On the XO-1, K20 measured a 1.05 ms median for a
   4 KiB read, even on the bad card's good reads. So about 0.7 ms of each read is the XO-1's own cost: its CPU,
   the driver and the slower bus. A better card can only trim the remaining ~0.1-0.3 ms. **For reads on the XO-1,
   these five cards should be within roughly 20 % of each other**; the XO's own sdbench run will confirm it.
2. **None of them stalls.** The worst 4 KiB read on any card was 14 ms. .152's current no-name card stalls for
   3.2 s at a time (K20). Replacing it with any of these fixes the real problem.
3. **Writes are where they differ**, and writes are what a Journal save does. The SanDisk Ultra 32 A1 is the best all-round
   (767 IOPS, worst 46 ms). The Kingston is as fast on average, but its worst write took 110 ms and its cold stat
   walk ran 14 times slower than the others'. That walk came right after the file-write burst, so the card was probably still
   busy flushing. That is one run and needs a repeat, but it is the kind of pause a person feels. The Industrial is the slowest but the
   most even (worst 11.6 ms).
4. **Pick for v0.1's hand test: the SanDisk Ultra 32 A1** (as already planned). The Samsung EVO 64 has the best
   reads but is SDXC; whether the XO-1's firmware boots from a 64 GB card is untested, so keep it for later.
5. **No order needed.** A faster sequential card (Extreme, Pro, A2) can't help the XO-1: its bus caps sequential at
   about 17 MB/s and its own overhead dominates small reads.

## Added 2026-12-21: SanDisk Extreme PRO 32 (owner's run, after the script changes)

Run `sdbench-smarty-SandiskExtreme-20261221T194809Z`, SDR104 like the others, on the current script (so its card
was zeroed first; the five above were not). Bold in its row means best of all six.

- **It is the best card on smarty in almost every column.** Sequential write 62 MB/s (nearly twice the next),
  4K reads level with the Samsung EVO (3942 vs 4003 IOPS, same 0.26-0.27 ms median), and the best 4K sync writes:
  865 IOPS with a 2.5 ms p99 and a 9.6 ms worst, the steadiest write tail measured so far.
- **It agrees with its XO-1 run** (`workshop/reports/sdbench-xo1-stock-2026-12-20.md`): best all-round there too, but only by a
  little, because the XO-1's bus and CPU hide most of the card. Its real gain on the XO is the steady write tail.
- **Advice unchanged.** The Ultra 32 A1 stays the hand-test card; the Extreme PRO is a fine choice if you have it,
  not a reason to buy one. Point 5 above still holds for the XO-1.

## Script changes after this run (tools/sdbench.py)

- It now zeroes the first 16 MiB (untimed) before the test. The old partition table survived the first runs:
  dmesg showed `p1 p2 p3` on cards that had been "formatted". Now every card starts the same way and nothing stale
  gets auto-mounted afterwards.
- The summary gains a max-latency column and two notes: seq_read_4k is buffered with readahead, and "busy CPU"
  counts the whole machine, which is noise on smarty.

## Label correction (2026-12-20, after the first stock-XO run)

`rand_read_64k` is a random 64 KiB spot read as **16 separate 4 KiB page reads**, because readahead is off during
the random tests (on smarty its p50 is about 16 × the 4k p50; on the XO, 14.5 ms ≈ 16 × 0.91 ms). It is not one
64 KiB request. The owner chose to keep the measurement unchanged so every run stays comparable, and to relabel
it instead: the script and docs/SDBENCH.md now call it "16 x 4K pages, no readahead". The table column above
headed "rand 64K read MB/s" means that.
