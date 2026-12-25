# D57 — zygote A/B: activity launch times + idle memory, v02zy vs v02chat (VM)

- **Row:** `workshop/TASKS.md` D57 (WP-19): repeat D56 on the v02zy (zygote) rootfs —
  same activities, same method, 2 rounds; report per-activity launch times
  v02zy vs v02chat, and resident memory at Home with the zygote up. **VM numbers.**
- **Dates:** run 2026-12-19 ~07:00–08:00 PST (cron-0631); evidence timestamps UTC.
- **Status:** DONE.
- **VM LABEL.** TCG i440fx, pentium2, 256 MB, Xvfb+socat (:17), virtio test kernel
  (`output/qemu-d35-src/arch/x86/boot/bzImage`, sha `ac2a62cd…` — the D35/D56 harness
  kernel, NOT a shipped v0.1 kernel; see the Q-D62-1 finding in HERMES-STATUS for why
  shipped kernels cannot render Sugar in QEMU at all). Touchpad/Wi-Fi/audio/suspend
  NOT represented. Nothing here predicts card timings; this is the software-side
  zygote A/B K18/D58 build on.
- Harness: the D56 harness (`workshop/reports/d56-evidence/harness/d56-run.sh`), parameterised
  for reuse (`3783ed7`, `b9c2e8f` — env-overridable paths, D35_IMG follows VXO_DIR;
  defaults unchanged). Working dir smarty `~/d57/`, results `~/d57-results/`.

## Headline numbers (VM; 7 activities × 2 rounds = 14 clean cycles per side)

| metric | v02zy (this run) | v02chat (D56 baseline) | Δ |
|---|---|---|---|
| Δ1 click→first window, median (s) | **4.46** | 5.07 | **−0.61 (−12 %)** |
| Δ1 mean (s) | 4.35 | 5.00 | −0.65 (−13 %) |
| Δ1 min–max (s) | 3.50–4.99 | 4.03–5.97 | — |
| Δ2 click→toolbar in AT-SPI, median (s) | 6.02 | 6.24 | −0.22 (upper-bound metric) |
| Idle memory at Home, production-equiv Σ PSS | **100.2 MiB** | 91.8 MiB (D44) | **+8.4 MiB** |
| Zygote resident (PSS) | 10.5 MiB (PID 441, session user) | n/a | — |

**The trade, quantified:** the WP-13 zygote buys a consistent **~0.6 s per activity
launch** (fork from a preloaded, audited process instead of a cold import) at a cost
of **~8.4 MiB extra resident memory** at Home. Per-activity Δ1 improvement is
−0.54…−0.75 s — every one of the seven, with round-to-round spread ≤0.25 s, so the
effect is 2–3× the noise floor. This matches the STATUS.md expectation that the
fork-based zygote beats the "~1 s at most" compiled-Sugar figure (it skips the import
phase entirely, not just speeds it up). The 150 MB idle budget still passes with
headroom (production Σ PSS 100.2 MiB; MemTotal−MemAvailable 72.5 MiB; swap untouched).

## 1. Method (identical to D56 — the A/B differs in nothing else)

- Rootfs: `xo1-v02zy/images/rootfs.ext4` sha256 `0b6fef79…` (verified this run;
  ≠ v02chat's `234ec37f…`). Seeded throwaway copy `~/vxo-d57/rootfs.img` (`-snapshot`),
  D40 intro pre-seed, D35 watcher injected (harness `inject` mode, RC=0 15:03:33 UTC).
- Kernel: the D35/D56 virtio test kernel — the same kernel D56's v02chat baseline was
  taken on, so the only variable between the two sides is the rootfs.
- Seven tiles from the ring (Read/Terminal are `favorite:false` via upstream
  `activities.hidden` — D56 §4, Q-D56-1 still open; they record FAIL-NOICON rows
  exactly as D56 did, both rounds).
- Calibration: geometry re-derived this run (`d56-20261219T150752Z-calibrate`, RC=0);
  tiles matched D56's map (Calculate 605,265 … Write 444,342 — same jarabe/screen);
  validate_table re-verified against live extents before the rounds.
- Rounds: `measure 1` (15:16:07–15:19 UTC), `measure 2` (15:19:52–15:23 UTC), fresh
  `-snapshot` boot each, watcher persisted via the `$RUN/injected` marker.
- Memory leg (`workshop/reports/d57-evidence/harness/d57-mem.sh`): own boot (15:23:41 UTC),
  settle wait, then d44-mem.py PSS table (sha-verified staging, both ends), meminfo /
  free / swaps+zram / ps / loadavg×2 / window-tree / screenshot + zygote presence.
  Boot-to-capture 419 s; load1 = 0.07 at capture; datastore index quiescent (0 lines).

## 2. Zygote presence (the premise check) — CONFIRMED RUNNING

The v02zy rootfs ships the WP-13 zygote: `/usr/bin/sugar-zygote` (session starter,
0755) + `/usr/lib/sugar-zygote/zygote.py` + the D26 `sugar-activity3` client
("zygote hit" marker; build-time probe proved AUDIT clean + LISTENING — build.sh
v02zy section). The image's `/usr/bin/xweetx-session` starts the zygote once, as the
session user, before the first activity launch (N25 block, lines 59–68 of the shim).

In the running guest (memory leg): **PID 441, USER olpc**,
`/usr/bin/python3 /usr/lib/sugar-zygote/zygote.py --socket /tmp/sugar-zygote-1000.sock
--log /home/olpc/.sugar-zygote.log`, **PSS 10,702 kB / RSS 17,604 / PrivDirty 7,980**
(`mem/pss-table.txt`, `mem/ps.txt`). The starter wiring works end-to-end.
Two evidence gaps, both closed by other artifacts: `zygote-check.txt` is empty
(busybox pgrep has no `-a`/`-c` flags — harness note, the PSS table and ps.txt are
the proof), and the zygote's own log wasn't captured in the mem leg (build-time
probe covers AUDIT/LISTENING; the socket path in the cmdline shows it reached
LISTEN state at session start).

## 3. Launch times — full table (Δ seconds; r1/r2 = the two rounds)

| activity | Δ1 v02zy | Δ1 v02chat | Δ | Δ2 v02zy | Δ2 v02chat | Δ | second clicks | close |
|---|---|---|---|---|---|---|---|---|
| Calculate | 4.96 / 4.88 | 5.37 / 5.97 | −0.75 | 6.15 / 6.12 | 7.27 / 7.37 | −1.19 | 0 | stopbtn-name |
| Chat | 3.65 / 3.90 | 4.42 / 4.38 | −0.63 | 4.87 / 4.90 | 6.03 / 6.02 | −1.14 | 0 | stopbtn-name |
| Maze | 3.60 / 3.50 | 4.03 / 4.30 | −0.62 | 4.69 / 4.72 | 4.83 / 6.03 | −0.72 | 0 | stopbtn-name |
| Memorize | 4.42 / 4.21 | 4.84 / 5.23 | −0.72 | 6.04 / 6.01 | 6.08 / 6.27 | −0.15 | 0 | stopbtn-name |
| Paint | 4.59 / 4.55 | 5.02 / 5.20 | −0.54 | 6.01 / 5.97 | 6.12 / 6.22 | −0.18 | 0 | stopbtn-name |
| TurtleBlocks | 4.24 / 4.49 | 4.92 / 5.12 | −0.65 | 8.31 / 8.52 | 8.92 / 9.18 | −0.64 | 0 | stopbtn-name |
| Write | 4.92 / 4.99 | 5.69 / 5.57 | −0.68 | 6.03 / 6.12 | 7.17 / 7.25 | −1.13 | 0 | stopbtn-name |
| Read | FAIL-NOICON ×2 | FAIL-NOICON ×2 | — | — | — | — | — | not on ring (D56 §4) |
| Terminal | FAIL-NOICON ×2 | FAIL-NOICON ×2 | — | — | — | — | — | not on ring (D56 §4) |

Per-activity Δ = mean(r1+r2) v02zy − mean(r1+r2) v02chat. Round-to-round spread
per activity (Δ1): 0.04–0.25 s. **Zero second clicks, zero dialogs, all 14 closes
via the name-matched Stop button** (top of the ladder; alt-F4/pkill never needed) —
the zygote client's stop path (SIGTERM to the client, forwarded to the child)
behaved exactly as D26's proof predicted, through the real jarabe launch stack.

Notes:
- Δ2 is an **upper bound** at poll granularity (~5 s cadence + AT-SPI walk); its
  deltas are noisier than Δ1's and should not be over-read. TurtleBlocks' 8.3–8.5 s
  is walk cost, as in D56.
- Δ1 medians: v02zy 4.46 vs v02chat 5.07 (−0.61 s, −12 %); means 4.35 vs 5.00.
- The effect is uniform across activities (−0.54…−0.75 s), consistent with skipping
  a per-launch import phase rather than any activity-specific optimisation.

## 4. Idle memory at Home (D44 method, settle-waited, screenshot-confirmed Home)

| view | v02zy | v02chat (D44, 2026-12-18) | Δ |
|---|---|---|---|
| Σ PSS all procs (incl. harness) | 107.0 MiB (109,534 kB) | 99.0 MiB (101,381 kB) | +8.0 MiB |
| harness procs excluded (d35-watch + d44-mem) | **100.2 MiB** | 91.8 MiB | **+8.4 MiB** |
| jarabe.main PSS | 47.1 MiB | 48.4 MiB | −1.3 MiB |
| zygote (new) | 10.5 MiB | — | +10.5 MiB |
| MemTotal − MemAvailable | 72.5 MiB | 62.1 MiB | +10.4 MiB |
| zram swap used | 0 | 0 | — |

The +8.4 MiB production-equivalent delta ≈ the zygote's own 10.5 MiB PSS minus
~1.3 MiB lighter jarabe.main (preloaded pages charged to the zygote instead, plus
noise). **150 MB idle budget: still PASS** on every view; card-comparable view
(with the in-guest X server, measured separately per D44) would add ~10 MiB more —
worth re-checking the budget headroom when K-row card numbers exist.
Home rendered: `mem/home.png` (icon ring + owner mark + toolbar, vision-confirmed),
window tree shows the 1200×900 main.pyc frame + Journal + metacity.

Harness honesty note: the mem script's settle gate never logged MET — its post-loop
timeout check used `≥420` while the loop dies at 419, so the gate's exit was silent
(script bug, committed as-run for provenance). The measurement conditions were met
anyway: 419 s elapsed, load1 = 0.07, index rebuild count 0 and quiescent, Home
screenshot-confirmed. The gate exists to avoid capturing mid-boot/mid-rebuild;
nothing here was mid-anything.

## 5. Findings / notes for the architect

1. **The zygote A/B is a real, measurable trade**: −0.6 s/launch (−12 %) for
   +8.4 MiB resident. Whether that trade is worth it on a 256 MB card is a design
   call (K18/D58 territory) — the VM numbers say the software side is clean either
   way: stop/resume paths behaved, zero failures, budget passes.
2. **Q-D56-1 still open** (seven-from-ring vs nine): D57 inherited the same scope
   decision as D56; Read/Terminal recorded FAIL-NOICON both sides. Nothing in D57
   changes the options.
3. **Shipped-kernel VM ceiling (Q-D62-1)**: this run re-confirms why the D35/D56
   harness kernel is mandatory for any Sugar-rendering VM work — the shipped v0.1
   kernels have neither an emulatable NIC nor a framebuffer for QEMU displays.
4. Harness fixes landed for reuse: `3783ed7` + `b9c2e8f` (d56-run.sh parameterisation),
   `0010257` (vxo.sh file-mode serial regression from `0c87a91`, caught by this run's
   first boot — socket mode had been tested, file mode had not; both branches now).
5. tmux gotcha recorded in the chain script: `has-session -t <prefix>` prefix-matches
   longer session names — the first chain deadlocked waiting on its own session;
   `=name` forces exact match.

## 6. Evidence

Repo (committed): this report; `workshop/reports/d57-evidence/` — `summary-r1.tsv`,
`summary-r2.tsv` (raw round tables), `calib-map-d57.tsv`, `chain-console.log`
(full driver log incl. both rounds' CYCLE-DONE lines), `harness/` (d44-mem.py
reconstruction, d57-mem.sh as-run), `mem/` (pss-table, meminfo, free, swaps-zram,
ps, zygote-check, context, home.png, window-tree, guest-console-tail, loadavg×2,
console.log).
Smarty (retained): `~/d57-results/` — `d56-20261219T150752Z-calibrate`,
`d56-20261219T151607Z-r1`, `d56-20261219T151952Z-r2`,
`d57-mem-20261219T152341Z`, chain/step1/calibrate console logs.