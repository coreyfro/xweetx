# SD card benchmark (`tools/sdbench.py`)

Owner request, 2026-12-20: profile SD cards on smarty's built-in reader (fast to test many cards) and on a
stock XO-1 running from its internal storage (so the SD slot is free), to see whether the XO's reader or the
card is the bottleneck. The same script runs on both.

**It erases the card.** Each run writes the same test pattern over the same 1 GiB span and then puts a fresh
ext2 filesystem on the card, so every card starts from the same state. Raw writes to cards are the owner's
(SPEC): agents don't run this. It refuses partitions, mounted cards, swap, the root disk, non-removable
disks and sizes outside 1–512 GiB, and it asks you to type the device name.

## What it measures

| Test | What it tells us |
|---|---|
| `seq_write` (1 MiB, fsync'd) | sequential write speed; also the "format" |
| `seq_read_1M`, `_64k`, `_4k` | sequential read speed; the 1 MiB figure against the bus ceiling shows a reader limit |
| `rand_read_4k` (readahead off) | small random reads, latency p50/p90/p99: what loading Python and Sugar does |
| `rand_read_64k` (readahead off) | a random 64 KiB spot read as 16 separate 4 KiB page reads (readahead off splits it); close to 16 × the 4 KiB latency, not one 64 KiB request |
| `rand_write_4k_sync` (fsync each) | what a Journal or datastore commit costs |
| `hot_read_4k` (cached) | the syscall + Python floor per I/O, to subtract on the slow XO CPU |
| `files_*` (ext2, 2000 `.pyc`-sized files) | cold stat walk and cold reads in random order: import-like traffic through a filesystem |

Every test records wall time, this process's CPU (user + sys) and system-wide busy, interrupt and iowait time,
so results include CPU ms per MB and CPU µs per I/O. A high `proc_sys` share on the XO means the CPU is copying
the data itself (PIO) and the CPU, not the card, is the limit.

## Running it

Find the card: run `lsblk` before and after inserting it. A built-in reader shows up as `/dev/mmcblkN` (a PCIe
SD controller) or `/dev/sdX` (a USB-attached reader). Unmount anything the desktop auto-mounted.

On smarty (Python 3):

```bash
sudo python3 tools/sdbench.py /dev/mmcblk0 --destroy mmcblk0 --label sandisk-ultra-32-a1
```

On a stock XO (Python 2.5 and later are supported): copy `tools/sdbench.py` to a USB stick, then as root:

```bash
python sdbench.py /dev/mmcblk0 --destroy mmcblk0 --label sandisk-ultra-32-a1
```

Use the same `--label` for the same card on both machines. Expect about 2 minutes per card on smarty and
10–20 on an XO-1. Results go to `./sdbench-<host>-<label>-<time>/` (`summary.md`, `results.txt`,
`env.txt`); send those directories back.

On smarty, `env.txt` also records the bus mode (`mmc_ios`: clock, bus width, timing) if debugfs is mounted.

## Reading the results

- **Same card, smarty against the XO:** if `seq_read_1M` is many times faster on smarty, the XO's reader caps
  sequential reads. The XO-1's ceiling is 12.5 MB/s at default speed and 25 MB/s in high-speed mode.
- **Card against card on the XO:** if `rand_read_4k` latency barely changes between an old card and an A1 card,
  the reader (or the CPU) is the limit for small reads too, and buying cards won't help.
- **CPU per I/O on the XO** minus `hot_read_4k` is the kernel's and driver's cost per request.

## What an old stock XO may limit artificially

The stock OS's kernel and Python are much older than ours (OLPC OS 8.2 on the XO-1 is kernel 2.6.25 and
Python 2.5, as far as we know; check `env.txt`).

- **Older SD driver.** The 2.6-era driver may run the XO-1's controller at a lower clock, without high-speed
  mode or without DMA, where Linux 6.18 might do better. `env.txt` records the dmesg lines that show it. So the
  stock XO gives a lower bound for the XO-1's reader, not our image's number; the card test on our image (K20)
  gives the real one.
- **64 GB (SDXC) cards worked on the 2008 kernel** in the 2026-12-20 run (it calls them SDHC). It decodes the CID
  date wrongly, so take card dates from smarty.
- **Slower Python.** Python 2.5 adds interpreter time per I/O; `hot_read_4k` measures that floor so it can be
  subtracted.
- **Auto-mount.** The stock desktop mounts inserted cards; unmount before running.
- **Root.** You type the stock OS's root password yourself; agents never do.

## Card class column (D80, added 2026-12-21)

`sdbench-compare.py` now shows one **class (SSR)** cell per card, decoded from the
sysfs `ssr` field that modern-kernel runs record in `env.txt` (`card_ssr`). The
stock XO's 2.6 kernel does not expose `ssr`, so cards measured only there show `—`
unless a smarty run of the same card supplied it.

Fields and bit ranges per the D80 row / A-179, against the 512-bit SD Status read
as one integer H from the hex string: `UHS_SPEED_GRADE [399:396]`,
`VIDEO_SPEED_CLASS [391:384]`, `APP_PERF_CLASS [339:336]`,
`PERFORMANCE_ENHANCE [335:328]` (spec bit N = H's bit N; anchor: A-179's "byte 21
low nibble" for APP_PERF_CLASS). Verified against known cards — see
`workshop/reports/d80-a2-card-prep-2026-12-21.md` §1 for the decode table and the two
caveats (Ultra 16 label-vs-SSR verdict; the UHS-grade field encoding).

Note for interpreting the column: the XO-1's CaFe controller is pre-UHS (no 1.8 V
signalling, K20/A-148), so the UHS marking says nothing about what the XO-1 can
use; the app-performance class (A1/A2) and the stability numbers are what matter
there.

## Fair test plan: A2 vs SanDisk Ultra 32 A1 on .152 (D80; gated on O20 + the owner's card write)

Purpose (A-179/D80): decide whether the owner's new A2 microSD is worth writing
our image for, against the SanDisk Ultra 32 A1 already in hand — measured on the
XO-1's real reader (CaFe, ~17 MB/s ceiling), at file level, without destroying
anything. `sdbench.py` stays the destructive whole-card tool (owner-run); this
plan's measurement tool is `tools/home-fair-test.py` (non-destructive, file-level,
runs inside one working directory it creates and removes itself).

Sequence (owner-gated steps marked):

1. **O20 first (owner, at the bench):** when the A2 card arrives — sdbench on
   smarty (blank card, per SDBENCH.md), then on the stock XO (.93) with the same
   commands as the Extreme PRO run; upload both tarballs. That gives the
   whole-card numbers on both readers and the SSR class for the A2 card.
2. **Decision point (owner):** whether to also write our image to the A2 card
   (O20's last question). Nothing gets written to a card by an agent, ever.
3. **Fair test proper (after 2, owner writes the card):** boot .152 with our
   v0.1-era image on the A2 card; run `python3 tools/home-fair-test.py` (defaults:
   200 × 4 KiB append+fsync, 500 × 2 KiB file creates + cold stat walk, 20
   simulated Journal saves of 64 KiB with the atomic write+fsync+rename+dirfsync
   pattern). Repeat with our image on the Ultra 32 A1 card. Keep both
   `fairtest-results.txt` files (the script prints where; use `--keep`).
4. Compare the three numbers per card: synced-write p50/p95/max (Journal-commit
   cost), file-create mean + stat-walk rate (import-like traffic), journal-save
   p50/max (save latency). The script records card identity, filesystem and
   mount options, scheduler/readahead in each results file, so the runs stay
   attributable.

Reading the results, honestly:

- The CaFe caps sequential throughput (~17 MB/s measured, K20); neither card can
  show its sequential headroom on this machine. The discriminating numbers are
  the random/synced ones and their tails.
- If a card implements the SD performance-enhancement extensions and the kernel
  enabled its cache, fsync-heavy legs include CMD49 flush stalls — visible as
  journal-save max ≫ p50. There is no userspace readout of the cache state in
  6.18/7.4 (report §2d measures instead of introspects); the A2 card is also the
  first chance to see whether the CaFe honors CMD48/49 at all (`dmesg | grep -i
  "ext reg\|Cache"` after boot: any error text means unsupported/broken, and the
  kernel leaves the cache off — harmless either way).
- A1/A2 classes rate app-style random I/O; on this bench the measured tail
  behaviour (K20/K22 findings: stalls under sustained random reads) is the
  evidence that matters, not the printed mark alone.
- **XO-side A2 data now exists (A-183, owner's run 2026-12-21, use it):** the
  A2 64 GB card ran on the XO-1 under 7.4 (workshop/reports/sdbench-xo1-74-2026-12-21.md;
  O20's XO-1 leg is DONE on 7.4 — the smarty leg below remains, plus the owner's
  optional 6.18 comparison). Result: the A2 **trails** the Extreme PRO A1 on
  small synced writes (530/s, worst 19 ms vs 634/s, worst 3 ms) and is level
  with the best A1 on random reads (1408 IOPS, p50 0.66 ms) — as expected
  without command queueing (§2c). Consequence for this plan: on this hardware an
  A2's advantage can only show up as cache/flush behaviour (CMD48/49, latency
  tails), never as raw small-write IOPS; when the fair test runs, weigh its
  numbers against this XO-side baseline — an A2 that wins only where the cache
  story predicts is the whole decision, and an A2 that merely matches the best
  A1 here buys nothing on an XO-1. **A-184 refinement:** the A2's SCR advertises
  CMD48/49 (bits[35:32]=0x7; the only card of the seven that does), so 7.4 almost
  certainly ran it cache-on — its 530/s synced writes include the per-fsync
  cache-flush wait (D80 §2a4). The smarty leg must therefore record the ext-reg/
  cache state via `dmesg | grep -i -E "ext reg|cache"` at insert so both ends are
  compared like-for-like (addendum in workshop/reports/d80-a2-card-prep-2026-12-21.md).
