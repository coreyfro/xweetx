# D60 — The card's dark gap: what of the 27.4–28.6 s is ours

**Row:** TASKS.md D60 (P2, DESK, 1 h) — A-124. **Run:** cron-2300, 2026-12-18.
**Verdict: DONE** — (a) `boot/olpc.fth` contains **zero wait primitives** (§2): no
delays, no menu, no key polling, no DCON work, exactly one kernel loaded per boot;
expected saving from the script ≈ 0 s. (b) The XO-1 kernel on XOBOOT (`edcc9629`)
is **5,317,120 B (5.07 MiB)**, LZ4'd from a 9,299,376 B payload (§3); **no published
OFW SD/FAT read rate exists to cite** — derived bound + scenarios instead, and a
two-kernel A/B that pins the rate R (§5). Kernel size is the **only our-side
candidate with multi-second potential** (Δsize/R). (c) LZ4 decompression of the
8.87 MiB payload on the 433 MHz Geode ≈ **0.03–0.2 s = 0.1–0.7 % of the gap** (§4)
— two orders of magnitude too small to be where the dark gap lives. The bulk of
the gap is OFW POST + SD init + the FAT layer = firmware side, untouched per the
row. K18 measurement list at §6 (extends D53 §5 with two new items).

## §1 Evidence inventory (all on disk or read-only; nothing fetched from the card)

| Fact | Value | Source |
|---|---|---|
| Dark gap (stop tail + firmware/OFW + bootloader + kernel load → kernel t0) | 27.4–28.6 s, four v02-era cycles, spread ~1.2 s; full dark window on the wire 30.6–31.9 s | D53 §3 (`workshop/reports/d53-card-boot-phase-table-2026-12-18.md`) |
| `boot/olpc.fth` on the card | `BOOT/OLPC.FTH`, 5,174 B | D55 image audit of `edcc9629` (line quoted in §3 below) |
| XOBOOT kernels | `BZIMAGE.XO1` = `BZALT.XO1` = `K618.XO1`, **5,317,120 B each** | D55 audit (same line); build tree agrees: smarty `xo1-v02chat/build/linux-6.18.66/arch/x86/boot/bzImage` = 5,317,120 B, Dec 17 13:15 |
| LZ4 payload / uncompressed payload | `vmlinux.bin.lz4` = 5,284,116 B; `vmlinux.bin` = **9,299,376 B (8.87 MiB)** → ratio **1.76×** | smarty build tree (ls, Dec 17 13:15); build log `n20-v02chat-20261216.log` shows the `OBJCOPY vmlinux.bin` → `LZ4 vmlinux.bin.lz4` → `MKPIGGY` chain |
| Compression config | `CONFIG_KERNEL_LZ4=y`; GZIP/BZIP2/LZMA/XZ all unset | `board/xo1/linux-6.18.config` lines 50–55 |
| CPU | AMD Geode LX **433 MHz**, i586-class, MMX/3DNow!, no SSE | `docs/SPEC.md:91` |
| VM reference (no firmware chain) | qemu launch → kernel t0 = **+2.5 s** total | D35 §table (`workshop/reports/d35-boot-to-home-vm-2026-12-17.md`) |
| OFW facts | Q2F20 default boot-device = NAND; OFW console = keyboard+screen (USB serial carries only the Linux console); Esc/countdown stage exists; FAT32-boundary + 8.3-name findings | `docs/M0-BOOT-TEST.md` |
| Boot mechanism of the hand-test card | written by SDCARD-BY-HAND, booted by hand: `ok boot sd:\boot\olpc.fth` | `docs/SDCARD-BY-HAND.md` line 64; M0 step |

## §2 (a) olpc.fth, word by word — nothing waits

The full 106-line script read end to end. Complete word inventory:
`find-package`, `get-package-property`, `get-encoded-string`, `dn-buf`/`place`,
`left-parse-string`, `2nip`, `place`, `$=`, `expand$`, `to boot-device` /
`boot-file` / `ramdisk`, `boot`, `cr ."` output, `[ifdef]`/`[then]`.

- **No delay primitives anywhere**: no `DELAY`, no ms/us ticks (stock OFW Forth
  has no millisecond-wait word to use), no retry loops.
- **No menu, no key polling**: nothing like `KEY?`/`DOKEY?`/input waits. The only
  conditional is `om-alt?` — a read of the firmware's one-shot alternate flag
  (CMOS byte / RTC RAM), instant, and it only switches which kernel path string
  gets set.
- **No DCON work**: the DCON is initialised kernel-side — on the wire it appears
  at `[10.214]` ("olpc_dcon"), *after* kernel t0, i.e. outside the gap entirely
  (D53 §3). OFW's own display init is firmware-side and milliseconds-scale.
- **Exactly one kernel per boot**: `bzimage.xo1`, or `bzalt.xo1` only when the
  firmware's alternate flag is set (the `xo-kernel try` trial path, b957025).
  XOBOOT holds three kernels (15.2 MiB total) but the FAT directory scan over a
  handful of 8.3-name entries is negligible; only the chosen one is read.
- The script's entire cost: three OFW property reads + string manipulation
  (microseconds), then `boot` — which *is* the size-dependent kernel load,
  accounted for in §3. **Expected saving from any change to olpc.fth: ≈ 0 s.**
  The only structural alternative — pointing the firmware's boot-device straight
  at the kernel and skipping olpc.fth — would save one 5 KB FAT open (≈ ms) and
  would break the alternate-slot/trial mechanism. Not recommended; recorded for
  completeness.
- **Boot-mechanism caveat for K18**: the hand-test card is booted by hand per
  SDCARD-BY-HAND/M0 (`ok boot sd:\boot\olpc.fth`), and M0 records an
  Esc/countdown stage in OFW. Whether the owner's card auto-boots (boot-device
  set) or is typed at `ok` changes what a "power-on → kernel t0" window contains
  (human typing time). K18 must record which mechanism each boot used (§6 item 4).

## §3 (b) Kernel size on XOBOOT, and what OFW's read rate makes of it

**Sizes (edcc9629, verified twice):** the shipped image's XOBOOT holds
`BZIMAGE.XO1`/`BZALT.XO1`/`K618.XO1` at 5,317,120 B each (D55 audit, against the
image itself, ×3 verifications); smarty's build tree carries the identical
5,317,120 B `bzImage` (linux-6.18.66, built Dec 17 13:15, same session as the
sdimage). Per boot, exactly one 5.07 MiB file is read through OFW's FAT32 + SD
path (bootpath of record on the bench unit: `/pci/sd@c,1/disk@1:...`).

**OFW's SD/FAT read rate — no published figure found.** Checked: repo docs and
all reports (none carries an OFW read-rate measurement); OLPC web sources — not
retrievable this run (the search backend was down: firecrawl connection refused;
retry when it is back, §7); stock-OS boot timings — unavailable (.118/.65
offline, S1/C8 hardware-blocked; the one adjacent data point, X6's Q7P01 loading
a 6.5 MB kernel from USB, is a different platform and was never timed).

**What the measured gap does allow (arithmetic, labelled as such):**

    gap (27.4–28.6 s) = P (OFW POST + SD init + FAT layer)
                      + T_load (5.07 MiB at rate R)
                      + T_decomp (§4: 0.03–0.2 s)
                      + ε (olpc.fth exec: ≈ 0)

Since P > 0 and T_decomp > 0, T_load < 27.4 s, hence **R ≥ ~190 KB/s** — if OFW
read slower than that, the load alone could not even fill the whole gap, so the
true rate is at least ~190 KB/s and the load's share is unknown until split.
Scenario column (not observations):

| R | T_load for 5.07 MiB | reading of the gap |
|---|---|---|
| 200 KB/s | ~26 s | load dominates; P small |
| 500 KB/s | ~10.4 s | P ≈ 15–17 s |
| 1 MB/s | ~5.2 s | P ≈ 21–22 s |

The four-cycle stability (spread ~1.2 s) says the dominant component is
deterministic; the existing data cannot say which row above is the truth.

**Expected saving from shrinking the kernel** (config trim etc. — a rule-12
design decision, noted not proposed): ΔT = Δsize / R. Per 1 MiB removed:
**≈ 5.1 s at R = 200 KB/s, ≈ 2.0 s at 500 KB/s, ≈ 1.0 s at 1 MB/s.** A realistic
0.5–1.5 MiB trim ⇒ ~0.5–7.5 s depending on the true R — the only our-side lever
with multi-second potential, but **unquantifiable until K18 pins R** (§5
experiment). Do not spend build effort on a trim before then.

## §4 (c) LZ4 decompression on the 433 MHz Geode

- Work: decompress 5,284,116 B → **9,299,376 B** (8.87 MiB payload; ratio 1.76×
  — LZ4's known trade of ratio for speed).
- Throughput anchor: LZ4 decompresses at multiple GB/s on modern x86-64 (lz4
  project benchmarks; decompression runs several times faster than compression
  on the same hardware). The Geode LX800 @ 433 MHz is an in-order 586-class core,
  ~7× lower clock, older microarchitecture, 128 KB L2 (WORKPACKAGES:643) →
  assume 10–40× slower ⇒ **~50–300 MB/s** (ASSUMPTION, labelled; it sits inside
  the LX's memory-bandwidth envelope).
- Time: 8.87 MiB ÷ 50–300 MB/s = **31–190 ms (~0.03–0.2 s)**. Even a 10×
  pessimism factor on the worst end stays ≤ ~2 s.
- Cross-checks: (i) D35's VM runs this same kernel under QEMU **TCG** (i586
  emulated on aarch64 — far slower than a real Geode at equal clock): the entire
  qemu-launch→t0 chain is +2.5 s, so decompression under emulation is at most
  ~1–2 s, hence sub-second on real hardware — consistent. (ii) 0.03–0.2 s is
  0.1–0.7 % of the 27.4–28.6 s gap.
- **Verdict: decompression is not where the dark gap is, and LZ4 is already the
  right default.** A better-ratio format would shrink the file OFW must read —
  at R ≈ 200 KB/s–1 MB/s every 1 MiB smaller is worth ~1–5 s, against a
  decompression penalty that stays sub-second-scale on this CPU — so the trade
  direction is plausible, but it is a kernel-config change (rule 12) and should
  wait for R (§5). No action now; recorded as a candidate pending measurement.

## §5 Verdict table, and how to pin R

| Candidate | Share of the 27.4–28.6 s gap | Expected saving | Action |
|---|---|---|---|
| olpc.fth (delays / menu / DCON / extra loads) | none exist — proven by full read (§2) | 0 s | none |
| LZ4 decompression | 0.1–0.7 % (0.03–0.2 s) | ~0 | none — LZ4 stands |
| Kernel size (5.07 MiB read via OFW FAT/SD) | unknown split; multi-second potential iff R is low | Δsize/R: ~1–5 s per MiB at R = 200 KB/s–1 MB/s | pin R first (§5 experiment); trim only after, architect's call |
| OFW POST + SD init + FAT layer (+ any auto-boot countdown) | the rest — the bulk | untouchable per the row (firmware stays untouched) | K18 splits P vs T_load via screen video (§6 item 3) |

**Pinning R (needs the architect's approval — rule 12 — and card writes are the
owner's hands):** boot two kernels whose XOBOOT sizes differ by ≥ 2 MiB (e.g.
the current 5.07 MiB build vs a trimmed ~3 MiB build), on otherwise identical
cards, ×2–3 timestamped power-on→kernel-t0 runs each; then R = Δsize / Δgap.
The existing three slot kernels are all 5,317,120 B today, so no free A/B exists
on the current card — a second card (or the boot stick) would be needed.

## §6 What K18 must time (extends D53 §5; items 1–2, 5–6 unchanged there)

1. **Cold power-on from fully off ×3** (D53 §5.1 — every cycle on record is a
   reboot; the true cold POST may differ).
2. **Serial broker running from the button press** (D53 §5.2) — fills both wire
   ends of the gap per boot.
3. **Timestamped screen video through the whole boot — NEW.** The XO-1's OFW
   console is keyboard+screen (M0), invisible to the serial broker; video shows
   when OFW finishes and the kernel's first screen output appears — the first
   P-vs-T_load split obtainable without OFW debug output (which D53 §5.2 already
   flagged as likely out of scope forever).
4. **Record the boot mechanism per boot — NEW.** Auto (boot-device) vs the
   manual `ok boot sd:\boot\olpc.fth` of SDCARD-BY-HAND/M0: if manual, typing
   time sits inside every power-on→t0 number and must be excluded or annotated.
5. Read-only `dmesg` at the serial `#` prompt + `/var/lib/xo-log/messages` dump
   (D53 §5.3/§5.4 — kernel→init and rcS rows; unchanged).
6. First-jarabe-window detection (D53 §5.5 — unchanged).

## §7 Limits

- **R is not measured anywhere on this bench.** §3's scenario rows are arithmetic
  on the unsplit gap, not observations; the bound R ≥ ~190 KB/s follows only from
  P > 0.
- The decompression throughput band is an assumption scaled from modern-x86 LZ4
  numbers (labelled); the verdict (negligible) survives a 10× wider band.
- The TCG cross-check bounds decompression from above only.
- Published-OFW-rate search degraded this run (firecrawl backend down); if a
  real figure surfaces later, §3's scenario column collapses to one number and
  the §5 trim arithmetic becomes decision-ready.
- The captured cycles (Dec 12–16) predate `edcc9629` (N26 card built Dec 17);
  the structure carries over, the exact numbers await K18 on the hand-test card.
- Evidence re-runs: sizes via `ssh smarty ls` on
  `~/Build/Apps/buildroot/output/xo1-v02chat/build/linux-6.18.66/arch/x86/boot/`
  (read-only); olpc.fth analysis reproducible from `boot/olpc.fth` in this repo.