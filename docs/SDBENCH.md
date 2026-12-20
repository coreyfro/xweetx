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
- **No SDXC (cards over 32 GB).** SDXC support arrived in Linux around 2.6.34, so the 64 GB cards may not be
  recognised on an 8.2 XO. That's the old kernel, not the reader.
- **Slower Python.** Python 2.5 adds interpreter time per I/O; `hot_read_4k` measures that floor so it can be
  subtracted.
- **Auto-mount.** The stock desktop mounts inserted cards; unmount before running.
- **Root.** You type the stock OS's root password yourself; agents never do.
