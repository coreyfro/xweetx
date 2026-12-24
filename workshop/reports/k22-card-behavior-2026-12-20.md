# K22 — What is the card doing during the stalls? (A-148 §2)

**Date:** 2026-12-20, cron-0100 session (~01:05–02:05 PST / 09:05–10:05 UTC)
**Runner:** Hermes (systems agent), Raspberry Pi 5 (agent) → SSH root@192.168.3.152 (`xo1-sys`)
**Machine:** XO-1, kernel 6.18.66-olpcmodern i586, BEETX 2026.02.3-dirty, uptime 2d12h at start, load 0.00
**Card:** the current .152 card — 29.8 GiB (32,026,656,768 B), RCA 0xb368, CID `2842452020202020100000073c003100` (the K20 card; no-name/rebranded per K20 §1 + A-148 §1.c — **now identified as the owner's Patriot 32, MID 0x28 "BE" — A-155 §1; see `workshop/reports/sdbench-xo1-stock-2026-12-20.md`**)
**Rules:** READ-ONLY throughout — O_DIRECT/O_RDONLY reads of `/dev/mmcblk0` plus sysfs/procfs reads only; nothing written on the card or the XO. Identity verified before and after (i586, os-release, MAC `10:9a:dd:42:c6:4d`, partition layout). Lock: `xo-lock take systems "cron 0100 K22 …" --ttl 120` at ~01:16 PST; a second short take for the k22c follow-up; released after each, `xo-lock show` → free. boot_id `80b71024-a2b2-4d0c-b2bf-d4e958a6d5ec` identical at start, between, and end (no reboot). Owner not at the XO (`who` empty). No launch, no card writes, no capacity probe (A-148 §1.c).

## TL;DR

The stalls reproduce — but they are not one phenomenon. Two distinct behaviors, both ~3.1–3.3 s:

1. **The unpartitioned tail (27.9 GiB = 93.7 % of the card): diffuse, transient stalls.** 3.5–5.0 % of random 4 KiB reads stall — reproduced across four sessions (4.2 %, 5.0 %, 3.8 %, 3.5 %) — at addresses scattered over the whole tail, **not address-pinned** (re-reads of 35 previously-stalled offsets: 1 and 0 re-stalled ≈ chance), and with **zero system-write activity** (k22c: 0 writes completed during any of 7 stalls).
2. **The rootfs p2: two address-pinned weak spots.** Offsets 598,454,272 (438.7 MiB into p2) and 668,917,760 (505.9 MiB into p2) stall ~3.1–3.2 s **on every read**, reproduced exactly across sessions 85 min apart (same 500-offset sequence → the same two offsets stall).

p3 (the real /home, 256 MiB): clean — 0 stalls in 303 reads. Beyond the two pinned spots, p2 is clean too: 0 stalls in 351 non-pinned p2 reads.

Of A-148 §2's three hypotheses: **H1 (the system's own small writes cost ~3.2 s inside the card) REFUTED** — 0 writes during stalls, and the window's 2 writes neither stalled nor systematically preceded them; **H2 (mapping-cache misses / address-specific defect) REFUTED for the tail** (not address-pinned) **but CONFIRMED for the two p2 spots**; **H3 (continuous background work) UNSUPPORTED as a periodic job** — the tight per-read fixed-duration clustering (3.05–3.30 s regardless of position in the phase) fits each stalling read triggering its own internal fixed-budget operation, not reads colliding with a busy period.

The kernel sees nothing in any window: zero mmc/sdhci dmesg events (all 15 lines are boot-time), read accounting exact every run (sectors read = our reads exactly), io_ticks deltas ≈ the stall windows, max in-flight = 1.

**Practical upshot:** the card-replacement recommendation is unchanged and now sharper — the rootfs itself contains two reproducible ~3.2 s read spots (a concrete freeze mechanism if anything reads those blocks), and 93.7 % of the card's capacity is a diffusely weak region. Buy name-brand A1 (A-148 §3). D66 note: the fixed-duration (~3.1–3.3 s) internal card operation now appears on the READ side too, consistent with the write-side stall pattern behind the freeze UI (write side still unmeasured — K21/O19).

## Layout correction found in prep (→ K20 report Corrections item 4)

The K20 report recorded p3 as 30.3 GB. It is not: **p3 = 256 MiB** (524,288 sectors, start 3,416,064). Four independent sources on the card agree: `/proc/partitions` (mmcblk0p3 = 262,144 KB), sysfs (`mmcblk0p3/size`), `df` (/home = 229.9M), and the raw MBR — which decodes p1/p2/p3 to exactly the sysfs starts/sizes. Consequence: the card has **27.9 GiB (93.7 %) unpartitioned** past p3's end, and K20's "p3" bucket (20 of 22 stalls; "95 % of sampled addresses") was 94 % that raw tail (471 of 500 run-2 offsets). K20's card-internal verdict stands; the region labels are corrected in the K20 report (Corrections item 4). This is also why K22 measures p2 / real p3 / tail as three separate labelled regions.

## Method

Three harnesses, all extending `tools/k20-sd-profile.py` (imported via importlib; k20 stays byte-identical — sha256 `f3b1b579…` matches the K20 report's citation):

| Script | sha256 (both ends verified) | Role |
|---|---|---|
| `tools/k22-card-behavior.py` | `01dda473…` | run 1: phases a/b/b2/e/d + 50 ms diskstats sampler (aggregates) |
| `tools/k22b-card-repro.py` | `00b7b5b7…` | part A: K20 run 2's exact 500-offset sequence (seed 20261220); part B: re-reads of 15 K22-b2 + 20 K20 tail stall offsets + 30 stride controls |
| `tools/k22c-card-writes.py` | `2324d666…` | 200 tail reads (seed 20261224) with the sampler's RAW timeline emitted alongside the read records → per-stall write correlation |

Deviations from the row's letter (rule 3, disclosed): phase order a,b → e → d (e right after a/b keeps the address reuse fresh; d last lets the card rest); added b2 (tail) as its own labelled region after the layout correction; added k22b/k22c as follow-ups under the same lock and rules. Phase (e) as specified ("re-read 50 offsets that stalled in (a)") had nothing to work with — (a) produced 0 stalls — so (e) re-read 50 control offsets ((a)'s highest-latency non-stalled ones; all fast, 0.83–7.40 ms). The sharper address-persistence test became k22b part B: re-reading the offsets that ACTUALLY stalled (in run 1 b2 and in K20 run 2). k22b's embedded offsets were generated programmatically from the committed evidence files and verified list-for-list against them before the push — not typed.

Runs: python3 on the XO from /tmp (tmpfs); scripts pushed over SSH pipe with sha256 verified both ends; output captured to /tmp JSONL and pulled back with sha256 verified both ends; scripts deleted from the card afterwards (the output JSONLs were left in tmpfs — harmless, gone at reboot; the verified repo copies are the evidence).

## Results

### 1. Stall rate per region (run 1, 980 reads, 09:14:38–09:17:45Z)

| Phase | Region | Reads | Stalls ≥100 ms | Rate | Mean | Max | Window | Stalled share |
|---|---|---|---|---|---|---|---|---|
| a | p2 rootfs | 300 | **0** | 0 % | 0.98 ms | 2.85 ms | 0.52 s | 0 % |
| b | p3 /home (real, 256 MiB) | 300 | **0** | 0 % | 0.96 ms | 2.77 ms | 0.51 s | 0 % |
| b2 | unpartitioned tail | 300 | **15** | 5.0 % | 134 ms | 5.57 s | 40.6 s | **97.9 %** |
| d | p2 idle-spaced (5 s gaps) | 30 | **0** | 0 % | 1.01 ms | 1.20 ms | 151.6 s | 0 % |
| e | re-read controls (from a) | 50 | **0** | 0 % | — | 7.40 ms | — | — |

phases a/b sustained ~580 IOPS with zero stalls — the healthy-sub-population estimate from K20 (~577 IOPS) confirmed for the filesystem regions. b2's 15 stalls: 9 in the 3.0–3.5 s band (3060.8–3223.7 ms), 2 long (5356.2, 5574.8 ms — K20's 5.99 s outlier family), 4 short (129.8–166.1 ms). Stall starts ~3.2 s apart (9 of 14 gaps in the band) — K20/A-148's "back to back" signature reproduced exactly, confined to the tail. Stall addresses scattered over the whole 27.9 GiB (3.8–26.0 GiB into the tail; normalized nearest-neighbour gaps 0.003–0.18) — no bad-region concentration.

Cross-session tail stall rates: K20 run 2: 20/471 = 4.2 % · K22 run 1 b2: 15/300 = 5.0 % · K22b part A: 18/471 = 3.8 % · K22c: 7/200 = 3.5 %. Stable at ~4–5 %.

### 2. Exact-sequence reproduction (k22b part A, 09:23:50–09:24:56Z)

Today's 500-read whole-card sequence with K20's seed produced **offsets list-identical to the committed `k20-run2.jsonl`** (verified in analysis) and **20 stalls ≥100 ms** (K20 run 2: 22; K20 run 1: 19) — 18 tail + 2 p2. One 149 ms short stall + 19 in the 3068–3257 ms band. The phenomenon is stable across sessions.

### 3. The two pinned p2 spots

Part A's two p2 stalls were at offsets **668,917,760** (3232.6 ms) and **598,454,272** (3088.4 ms) — the *same two offsets* that stalled in K20 run 2 (3235.7 / 3255.4 ms), same ~3.1–3.2 s band, 85 min apart. They sit 438.7 and 505.9 MiB into the 1.5 GiB rootfs partition. K22 run 1's 330 p2 reads never sampled these offsets (300 draws from ~385 k blocks), so there is no contradiction with p2's clean rate — the spots surface when a draw hits them (2 of 23 p2 draws per whole-card window, in both sessions). Which files sit on those blocks was not mapped (no debugfs/e2fsprogs on the XO; read-only rules; byte offsets recorded instead — architect follow-up if wanted).

### 4. Address persistence (k22b part B) — the H2 verdict

Re-reads ~8 min (K22's stalls) and ~85 min (K20's stalls) after the originals:

| Group | n | Re-stalled | Latencies |
|---|---|---|---|
| K22 b2 stall offsets | 15 | **1** (3222.9 ms) | other 14: 0.83–2.62 ms |
| K20 run 2 tail stall offsets | 20 | **0** | 0.73–7.20 ms |
| Controls (fast in run 1 b2) | 30 | **0** | 0.72–6.59 ms |

If the tail stalls were address-pinned, all 35 would have re-stalled. 1/35 ≈ the ~4 % random baseline (expected 1.4) — consistent with chance, or with a slow state that decays in under 8 min. **Tail stalls are transient, not address-pinned.** The two p2 spots behave oppositely (§3): pinned and persistent.

### 5. Write correlation (k22c + run 1 sampler) — the H1 verdict

k22c: 200 tail reads, 7 stalls (4 long: 3047.0–3068.9 ms; 3 short: 102.3–165.3 ms), window 13.2 s. System activity in the window: **2 writes completed** (24 KB — a journal pair 26 ms apart), baseline 9.1 writes/min. Per-stall, with the raw sampler timeline (264 samples @ ~50 ms): **0 writes completed during any stall**; 1 of 7 stalls (i=43) had a write within the preceding 1 s (135–161 ms before its start); the other six had zero write activity within 1 s before. The two writes themselves completed without stalling anything around them (read i=6 ended 37 ms before the pair; the following reads were fast). Run 1's aggregate agrees: 20 writes / 240 sectors (120 KB) across the whole 190 s window — during which b2's 40.6 s ran 97.9 % stalled.

Read accounting exact in every run (run 1: 7840 sectors = 980×8; k22b: 4520 = 565×8; k22c: 1600 = 200×8 — zero unexplained reads). io_ticks deltas track the stall windows (run 1: +41.0 s ≈ the 41.7 s sampler span dominated by b2; k22c: +13.0 s ≈ its 13.2 s window). Max in-flight = 1 everywhere (serial O_DIRECT as expected).

**H1 refuted as the trigger:** stalls occur with zero concurrent and zero recent write activity; the rare system writes neither stall nor systematically precede them. (Limitation disclosed: run 1's raw sampler timeline was not emitted — aggregates only; k22c exists precisely to close this, and its raw timeline is in the evidence.)

### 6. Kernel side

dmesg: all 15 mmc/sdhci lines are boot-time (0.5–3.0 s); zero events during any K22 window (checked after run 1 and after k22c). Same as K20: the stalls are invisible to the kernel — no retries, no timeouts, no errors. The card serves the data after its internal ~3.2 s operation without the host seeing anything.

## Verdict on A-148 §2's three hypotheses

| Hypothesis | Verdict | Evidence |
|---|---|---|
| H1 — the system's own small writes cost ~3.2 s each inside the card (allocation-unit copy) | **REFUTED as the read-stall trigger** | 0 writes during all 7 k22c stalls; 1/7 with a write in the preceding 1 s; the window's 2 writes completed without stalling; run 1: 120 KB journaling vs 97.9 % tail-busy |
| H2 — mapping-cache misses / address-specific defect | **REFUTED for the tail; CONFIRMED for the two p2 spots** | Tail: 1/15 + 0/20 re-stalls ≈ chance; addresses scattered over 27.9 GiB. p2: the same two offsets stall every read, reproduced across sessions |
| H3 — continuous background work inside the card | **UNSUPPORTED as a periodic job** | Per-read fixed-duration clustering (3.05–3.30 s regardless of phase position; stall starts ~3.2 s apart because each stall consumes ~3.2 s) fits each stalling read triggering its own internal fixed-budget operation, not reads colliding with a periodic busy period |

The exact firmware-internal operation remains undecidable remotely (K20's position, sharpened): the fixed ~3.05–3.30 s budget across two distinct behaviors (pinned p2 spots, diffuse tail) and four sessions points to one internal mechanism with a fixed retry/refresh budget hitting marginal cells — ECC retry escalation and read-disturb refresh both fit (the refresh family also fits the re-read behavior: a refreshed block reads fast afterwards, as 14/15 did). Which cells and why cannot be probed read-only. **Data-content correctness of post-stall reads was not verified** (out of scope for read-only profiling; raw-tail space has no known-good reference; ext4 checksums would catch p2 corruption at the fs level, but O_DIRECT reads bypass that path).

## Implications

1. **Owner's card question (A-148 §3):** unchanged — replace with a name-brand A1 (SanDisk Ultra 32 GB A1 class). Sharpened: this card has (a) two reproducible ~3.2 s weak spots inside the rootfs partition itself — a concrete mechanism for occasional freezes if anything reads those blocks — and (b) a diffusely weak 27.9 GiB tail (harmless to normal operation: the OS never reads unpartitioned space, but indicative of overall card quality). Keep nothing important only on it (A-148 §1.c).
2. **K20's framing refined:** "the card is the bottleneck for random I/O" holds for whole-card/raw-space reads; the running system's actual pattern (rootfs + small /home) is near-clean today except the two pinned spots. K20's 2/23 p2 stalls (2026-12-19) vs today's 0/351 non-pinned: either a low p2 rate (≤~1 %, K22's n cannot exclude) or context-dependent (K20 run 2 followed run 1's ~1.4 GiB heavy pass). Not resolvable with the data at hand — flagged, not chased.
3. **D66 note:** the fixed-duration internal card operation appears on the read side too (~3.1–3.3 s), consistent with the write-side stall pattern behind the freeze UI. Write-side measurement still pending (K21/O19 — owner-gated).
4. **K21 (card shoot-out)** unchanged: this card's profile — stable ~4–5 % tail stall rate + two pinned rootfs spots — is exactly the baseline the shoot-out should rank the owner's cards against.

## Evidence

All in `workshop/reports/k20-evidence-2026-12-19/` (per the row):

- `k22-run1.jsonl` — sha256 `64724e32…` (980 read records + sampler aggregates + summary; 09:14:38–09:17:45Z)
- `k22b-out.jsonl` — sha256 `a195827b…` (part A 500 + part B 65 read records + summary; 09:23:50–09:24:56Z)
- `k22c-out.jsonl` — sha256 `381bd40f…` (200 read records + 264 raw sampler samples + summary; 09:33:16–09:33:30Z)
- `k22-hashes.txt` — the three output hashes (verified identical on the card and the Pi at collection)

Harness shas (verified both ends at push): k22 `01dda473…`, k22b `00b7b5b7…`, k22c `2324d666…`; k20 `f3b1b579…` (unchanged, matches the K20 report's citation).

Reproduction on the XO (read-only): push the three scripts + `k20-sd-profile.py` to /tmp, then `python3 /tmp/k22-card-behavior.py`, `python3 /tmp/k22b-card-repro.py`, `python3 /tmp/k22c-card-writes.py` (each ~1–4 min), capturing JSONL. Lock protocol and identity checks as in the header.