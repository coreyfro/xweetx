# Baseline: where we stand against stock, honestly, and milestone M2a

*Status at v0.1 (2026-12-24): this is the record of the first comparisons, made on the early classic-Sugar build.
v0.1 ships modern Sugar instead, and hasn't been timed against the original OS yet; that comes from the everyday-tasks
benchmark (`BENCH-REALWORLD.md`). What v0.1 already matches: the original's 16-bit display and its sound levels.
The bench XOs have changed since (several XO-1s now; see `../workshop/reports/bench-xos.md`).*

*Update 2026-12-24: the same `tools/xo-bench.sh` ran on a v0.1 candidate (`199f048b`, Python 3.14) on the main XO-1,
2026-12-20, three runs (`../workshop/reports/k19-kernel-ab-card-2026-12-20.md`). It replaces section 2's "ours" for v0.1:*

| | v0.1 candidate, 6.18 (median of 3) | OLPC 11.3 (one run, same XO) | OLPC 8.2 (one run, another XO) |
|---|---|---|---|
| Python loop | 8.01 s | 10.80 s | 10.25 s |
| Python start, 5 times | 2.12 s | 1.87 s | 0.55 s |
| awk loop | 52.69 s | 8.84 s | 8.68 s |
| md5 / sha1 / sha256, 64 MB | 5.58 / 12.39 / 17.77 s | 2.77 / 6.95 / 12.80 s | 3.10 / 7.75 / 12.91 s |
| dd from /dev/zero | 1003 MB/s | 576 MB/s | 1044 MB/s |

*The v0.1 release image itself, 2026-12-24 (K39, the same XO-1, three cold boots, 10 minutes idle at Home before each; medians):
Python loop 8.05 s, Python start 2.04 s, awk loop 54.06 s, hashes 5.56 / 12.33 / 17.79 s, dd 1066 MB/s. Memory in use with
Sugar idle: **66.9 MB, against 93.4 MB on OLPC 8.2** (one run, another XO-1, the same formula). Our kernel keeps 3.6 MB more for
itself, so the whole saving is about 23 MB. The awk loop is slow because ours is BusyBox awk.*

*So "Python starts faster" was true of the early Python 2 build only, and the `dd` gain disappears against 8.2.*

*Written 2026-12-06 by the architect at the owner's request. Every number here was measured on the real XO-1 (our
main unit, serial redacted in the recon), none in a VM: QEMU is only used to check that things start.*

## 1. What the 9 November recon actually measured

`workshop/recon/2026-11-09/xo-recon2-xo-1-*.tar.gz`, run by Hermes on the XO-1's own OS from internal storage:

- **OS:** OLPC OS **11.3.0** (build 883, Fedora 14), kernel 2.6.35, **Sugar 0.94.1**, firmware Q2F20. (Earlier docs
  called it 13.2: wrong, that's the XO-4's OS. Corrected 2026-12-06.)
- **State:** Sugar idle (the recon's own note; the exact screen wasn't recorded), **uptime ~48 hours**, the recon
  script itself running.
- **Benchmarks** (`16_bench.txt`): awk loop 8.84 s, Python loop 10.80 s, 5 Python startups 1.87 s, md5/sha1/sha256
  of 64 MB 2.77/6.95/12.80 s, dd zero 576 MB/s.
- **Memory** (`03_memory.txt`): MemTotal 231,460 − MemFree 12,996 − Cached 95,392 = **123,072 KB (~123 MB)**.

## 2. Honest assessment of our claims so far

| Claim | Ours: where, state | Comparable to the recon? | Verdict |
|---|---|---|---|
| Python starts faster (1.08 vs 1.87 s for 5) | real XO-1, 2-3 min after boot, with and without Sugar | close: same machine, same command; different uptime and load | **probably real**, re-measure in M2a |
| Python loop faster (8.7 vs 10.8 s) | same | close | **probably real**, re-measure |
| dd zero ~1.85x (1066 vs 576 MB/s) | same | partly: BusyBox dd vs coreutils dd | real for "what ships", not a kernel claim |
| awk 6x slower, hashes 1.4-2x slower | same | yes | **real, and against us**: BusyBox tools. SPEC's sha256 target (≤ 12.8 s) is currently **missed** (17.8 s) |
| Idle RAM 58 vs 123 MB | Sugar's **first-run screen**, ~3 min after boot, no activities, from a USB drive | **no**: different screen, 3 min vs 48 h uptime, Sugar 0.96 vs 0.94 | **withdrawn** until M2a |
| Boot to home view, activity start time | not measured on either | - | open |

What's unequal by design, and stays that way: our tools are BusyBox, stock's are GNU; our Sugar is 0.96.3, stock's
0.94.1; our kernel 6.18, stock's 2.6.35. That's the comparison we want ("what a kid gets"), as long as reports say so.

## 3. Milestone M2a: recon parity on the XO-1

**Done when** our build reaches the state the recon measured, and both systems are measured **the same way, on the
same XO-1, close together in time**:

1. Our Sugar reaches its **home view** on the XO-1 (Instruction 3; the owner's photo of the screen is the proof).
2. The protocol below is run **3 times on ours and 3 times on stock**, each from a cold boot.
3. A report `workshop/reports/baseline-ab-xo1-<date>.md` gives the median per row, both sides, with every caveat that
   still applies. Only then do the README and the post get memory or speed claims again.

### The protocol (both systems, identical)

- **Same unit, same conditions:** the main XO-1, on AC, battery seated, same USB Ethernet adapter, room temperature,
  nothing else plugged in.
- **Cold boot.** Ours: card in, `boot sd:\boot\olpc.fth`. Stock: no card, normal power-on (it boots its own OS; we
  only *read* there).
- **Reach the home view** and touch nothing for **10 minutes** (idle settles).
- **Measure over SSH, writing nothing:** `ssh <xo> 'SUGAR_IDLE=1 sh -s' < tools/xo-bench.sh` (on stock as in WP-HW1:
  the `olpc` user, `su` for root). Also capture, read-only: `uptime`, `/proc/meminfo`, `free`, `ps` with RSS for
  every process, `/proc/loadavg`, and `/proc/swaps` (**ours has zram swap; if any swap is used, the memory row is
  not comparable and the report says so**).
- **Same services running, or the run doesn't count:** stock runs `mission-control-5`, `telepathy-salut` and two
  `avahi-daemon` processes with Sugar idle (recon `15_userspace.txt`); ours must show the same in the process list.
  Our Telepathy is the Sugar 0.96 era (telepathy-glib 0.18.2, Mission Control 5.12.3, Salut 0.8.1); stock 11.3's is
  the 0.94 era (0.11.16, 5.6.1, 0.4.0). Same jobs, different versions: the per-process table shows each one's share.
- **Record:** OS build, kernel, Sugar version, uptime at measurement, the time of day.

### Differences we can't remove yet (say them in the report)

- **Our Sugar runs from a USB drive in a chroot** until it's in the card image. That inflates nothing in the memory
  formula (file pages count as cache on both) but makes any *time* measurement (boot to home view, activity start)
  unfair. So M2a measures memory and the CPU rows only; timings wait for Sugar on the card.
- **Stock's home view has its activities in the ring; ours is empty** (no activities built yet). A few MB at most:
  noted, not corrected.

## 4. After M2a: the A/B loop

From then on every change that claims speed or memory is measured A/B: our build and the stock OS on the same
XO-1, same protocol, medians of 3. Next rows to add, once Sugar is on the card: power button to home view (phone
video of the screen plus serial timestamps, as SPEC section 12 planned), and Write activity tap-to-typing.

## 5. More XO-1s

The owner has **7 XO-1s, 5 XO-4s and two beta hardware versions**. The betas are **older than the XO-1** (pre-production
boards). One has 128 MB and glossy plastic all over: a **B1** (white letters on the keys) or a **B2-1** (black letters), with the older
Geode GX processor. The other has 256 MB and is half glossy, half textured: probably a **B3** or **B4**, with the Geode LX of the
production XO-1 (the B2 had no textured plastic yet). To confirm: the label under the battery, and the firmware's banner.
**Change nothing on either, and never the firmware:** it can brick a B1 or B2. Our kernel's processor type covers the GX too, but its screen driver (`FB_GEODE_GX`) isn't
switched on. The 128 MB unit is the target of BEETX with Enlightenment (SPEC, table of versions). They're outside "every XO" (SPEC section 1); the 128 MB unit is a useful memory stress test. **Today (owner, 2026-12-07 ~01:45 UTC; one agent since 2026-12-08): one BEETX XO-1.** OLPC's wiki page with the persistent developer
key firmware now needs a password, so neither locked unit can be unlocked yet (the owner is asking OLPC's admins).
Until then **xo1-sys (.152) is the only XO-1 that boots our card, and the agent guards it** with `xo-lock`
(WORKPACKAGES rule 10): kernels and M2a as well as the Sugar runs, each Sugar from its own tree on .152's one
USB drive (`XO_SUGAR_TREE`: `classic`, the default, or `modern`; all of .152's ports are in use). .118 goes back to being the stock 8.2 control (xo1-82);
the spare card can wait in the Pi's drawer. The plan below stands for when an unlock comes through.
**The XO-1s planned (owner, 2026-12-07):** **xo1-sys** (192.168.3.152, BEETX card, stock 11.3 inside, firmware
Q2F20, developer key): Hermes (systems)'s unit, and the one every headline A/B and M2a/M2b measurement runs on.
**xo1-apps** (192.168.3.118, the BEETX card moved here by the owner 2026-12-07): Hermes (apps)'s unit. Inside it
runs stock **OLPC OS 8.2** (Sugar 0.82, kernel 2.6.25, firmware Q2E45; the 2008 release most kids actually had),
whose stock numbers are already in `workshop/reports/baseline-raw/stock82-1/`. It is **locked**, like xo1-132: its recon
(`workshop/recon/2026-12-06/xo-recon2-*`) shows mfg-data `wp` and no `/security/develop.sig`. Until it is unlocked (OLPC's
persistent developer key firmware, the owner's decision and the owner's hands; `docs/BUILDING.md`) it can't boot the
card. Its firmware's `boot-device` already lists `sd:\boot\olpc.fth` before `nand:`, so once unlocked it should
boot the card with no keys pressed. **xo1-132** (192.168.3.65 per the owner; to be confirmed read-only from `/etc/olpc-release` once SSH is set up): the control, testing only. It runs **OLPC OS
13.2.11**, the last OLPC release for the XO-1, with a GTK3 Sugar (0.112, Python 2), and is locked (mfg-data `wp`,
no `develop.sig`, no Esc prompt). It stays stock: the reference for the modern track (M2b's A/B: our modern Sugar
on an unlocked XO-1 against stock 13.2.11's GTK3 Sugar). (xo1-sys has `wp` *and* a 1260-byte `develop.sig`.)
The 8.2 data point is a "what kids had" reference;
the headline A/B stays on the main unit against 11.3. How the fleet helps, in order:

1. **A second unit stays on its stock OS as the control**, so stock runs don't need the main unit rebooted, and A/B
   can run in parallel. The headline A/B still uses one unit (same hardware both sides); the second **replicates**
   it, which shows unit-to-unit spread.
2. **Their stock OS versions.** If one runs a newer OLPC release (12.1 or 13.2 for the XO-1), that's a fairer
   "latest stock" baseline. Read it at the `ok` prompt or from `/etc/olpc-release`; change nothing.
3. **Coverage:** another board revision, firmware and battery, as a contributor would have.

Rules unchanged for every unit: never write internal storage or firmware, run recon read-only, and a unit needs a
developer key to boot our card (check it; don't request or install one without the owner). Installing OLPC's
persistent developer key firmware is the one firmware change allowed, and only the owner does it, at the laptop.
