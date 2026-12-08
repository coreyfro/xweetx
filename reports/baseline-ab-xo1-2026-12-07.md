# XO-1 baseline A/B — milestone M2a (INTERIM): our BEETX build vs stock OLPC OS 11.3

**Date:** runs measured 2026-12-07 23:05 → 2026-12-08 00:03 UTC · **Unit:** xo1-sys, 192.168.3.152 — the only XO-1 that boots our card (BASELINE §5) · **Agent:** Hermes (apps lane), by owner Instruction 12.

> **Lane note:** BASELINE §5 lists M2a under *systems*; the owner assigned it to *apps* (Instruction 12). Run on .152 under the apps `xo-lock`, which kept systems out. Disclosed per the owner's "report to architect" rule rather than silently assumed.

**STATUS: INTERIM.** Ours: 3/3 cold-boot runs complete, all three pass the three-process gate. Stock: **BLOCKED** — §3 requires three stock cold-boot runs with *"no card, normal power-on"*, which means physically removing the BEETX card from .152 (owner-only action; owner away, Signal escalation channel down). **M2a is NOT done** until stock is re-measured under protocol. This report gives ours in full and uses the 2026-11-09 stock recon as a clearly-flagged placeholder.

---

## 0. What "done" requires, and what is missing

BASELINE §3: M2a is *"done when … the protocol below is run **3 times on ours and 3 times on stock**, each from a cold boot"*, and the report gives the **median per row, both sides**.

- **Ours — complete.** Each run: cold reboot (fresh `boot_id`) → `xo-sugar-chroot mount` + `start` → Sugar reaches its home view → **10 minutes untouched** → measure over SSH writing nothing (`SUGAR_IDLE=1 sh -s < tools/xo-bench.sh`, plus read-only `uptime`/`meminfo`/`free`/`ps` RSS/`loadavg`/`swaps`).
- **Stock — blocked.** §3's stock measurement is *"no card, normal power-on (it boots its own OS; we only read there)"* — i.e. pull the card and boot .152's internal stock 11.3. That is a physical action (the owner's hands); it cannot be done over SSH.
- **Placeholder used:** the stock column below is the 2026-11-09 recon (**~48 h uptime**) — **not** an M2a-protocol run. Per BASELINE §2 the direct memory A/B against it stays **withdrawn**.

**To finish M2a:** owner removes the card → normal power-on → run §3 on stock 3× (cold boot → home view → 10 min idle → read-only measure) → reseat the card. Then this report gains stock medians and a valid A/B, and (per §3 line 40) the README/post may carry memory or speed claims again.

---

## 1. Ours — the three M2a runs (protocol: BASELINE §3)

| run | boot_id (8) | measured (UTC) | gate mc5 / avahi / salut | load1 | swap | mem_used kB |
|---|---|---|---|---|---|---|
| 1 | cd607154 | 2026-12-07 23:05:26 | 1004 / 971 / 1006 | 0.13 | 0 | 69992 |
| 2 | 050eab3c | 2026-12-07 23:33:02 | 544 / 512 / 546 | 0.00 | 0 | 68920 |
| 3 | 21d6f464 | 2026-12-08 00:03:34 | 546 / 514 / 548 | 0.07 | 0 | 68924 |

- Kernel (all): `6.18.60-olpcmodern-k618d` · tree: **classic** (Sugar 0.96, python2) · MemTotal 229508 kB · **swap used 0** in every run (zram configured but unused → the memory row is comparable, per §3's swap rule).
- All three runs idle at measurement (load1 ≤ 0.13) after the 10-minute untouched window.

**Gate self-match artifact (harmless).** Each run's capture also logs a second `MC5_pid` (1262 / 651 / 839). That is the gate scan's **own shell** matching the literal `mission-control-5` pattern in `/proc/*/cmdline` — not a second Mission Control. Proof: the pid is absent from the post-bench per-process RSS list, and exactly one `mission-control` exists. Runs 2–3 were additionally cross-checked with a `/proc/*/comm`-based scan (immune to self-match), confirming exactly one each of mc5 / avahi / salut.

### avahi process-count flag (run-gate nuance — needs a ruling)

§3's gate: *"stock runs `mission-control-5`, `telepathy-salut` and **two** `avahi-daemon` processes … ours must show the same."* Our `xo-sugar-chroot start` launches avahi **once**, with `--no-drop-root` (the card rootfs has no `avahi` user for the drop-root fork). **All three services are present in all three runs**; the avahi *process count* is 1 where stock shows 2. Flagged for the owner/architect to rule on — not silently passed, not silently failed.

---

## 2. Stock side — recon placeholder (NOT protocol)

Source: `recon/2026-11-09/xo-recon2-xo-1-20130103T131407Z.tar.gz` (`01_identity`, `03_memory`, `16_bench`).

- Identity: **OLPC OS 11.3.0 for XO-1 (build 883)**, Fedora 14 base; kernel **2.6.35**, Sugar **0.94.1** (BASELINE §2).
- Memory: MemTotal 231460, MemFree 12996, **Buffers 0**, Cached 95392 → SPEC formula = **123072 kB ≈ 120 MB**, at **~48 h uptime**.
- Bench (recon's own note: *"run with Sugar idle; numbers are baselines for old-vs-new comparison"*): awk 8.837 s · py_loop 10.804 s · py_start×5 1.866 s · md5 2.772 s · sha1 6.946 s · sha256 12.802 s · dd 576 MB/s.

**Caveat:** a ~48 h-uptime recon snapshot — **not** a cold-boot + 10-min-idle protocol run. This is the single biggest gap to a valid A/B.

---

## 3. Row-by-row comparison + verdict (using BASELINE §2's own classifications)

| bench | stock 11.3 (recon) | ours median (n=3) | §2 verdict |
|---|---|---|---|
| Idle memory (kB, SPEC formula) | 123072 | **68924** (≈67 MB) | **A/B withdrawn** — see below |
| awk loop 2e6 (s) | 8.84 | 53.87 | **real, and against us** (BusyBox awk) |
| Python loop 1e6 (s) | 10.80 | 8.96 | **probably real** (ours faster) |
| Python start ×5 (s) | 1.87 | 1.08 | **probably real** (ours faster) |
| md5 64 MB (s) | 2.77 | 5.60 | **real, and against us** (BusyBox/crypto) |
| sha1 64 MB (s) | 6.95 | 12.34 | **real, and against us** |
| sha256 64 MB (s) | 12.80 | 17.82 | **real, and against us**; SPEC ≤12.8 s target **missed** |
| dd zero 512 MB (MB/s) | 576 | 1066 | **real for "what ships"** (BusyBox dd vs coreutils) |

### Memory — what we can and cannot claim

- **Can claim (absolute):** our idle **≈67–69 MB passes the SPEC ≤100 MB target** (docs/SPEC.md:348, XO-1 column: *"RAM in use, Sugar home view idle (MemTotal − free − cache) … ≤ 100 MB"*). The architect's 2026-12-06 bench independently recorded ours passing (58 MB at ~3 min). This is our measurement against an absolute target and holds regardless of stock.
- **Cannot claim (A/B):** any "we are X% lighter than stock" line. BASELINE §2 (line 26) **withdrew** the 58-vs-123 comparison — different screen, **3 min vs 48 h uptime**, Sugar 0.96 vs 0.94. Our M2a runs fix *our* conditions (cold boot, home view, 10 min idle), but **stock's 123 MB is still a 48 h recon**, not a protocol run. A valid A/B needs stock re-measured (blocked). So **no memory-vs-stock claim goes in the README/post yet** (§3 line 40).

### Timing rows — out of M2a scope

Boot-to-home-view and activity-start times are **open** (§2 line 27: "not measured on either"). §3 excludes them from M2a: our Sugar runs from USB in a chroot, which makes any *time* measurement unfair — *"M2a measures memory and the CPU rows only; timings wait for Sugar on the card"* (§3 lines 61–63).

---

## 4. Caveats (every one that still applies)

1. **USB/chroot:** our Sugar runs from the USB drive in a chroot (not yet in the card image). Inflates nothing in the memory formula (file pages count as cache on both), but makes *timings* unfair → M2a is memory + CPU rows only (§3 61–63).
2. **Empty ring:** stock's home view has its activities in the ring; ours is empty (no activities built yet). A few MB at most; noted, not corrected (§3 64–65).
3. **Stock = 48 h recon, not protocol:** the memory A/B is withdrawn until stock is re-measured (3 cold boots, no card) — blocked on physical card removal (§2 line 26).
4. **BusyBox vs GNU** (awk, md5/sha1/sha256, dd): unequal by design — *"what a kid gets"* (§2 29–30). Reported as-is; against us on awk and the hashes.
5. **Sugar 0.96 vs 0.94.1; kernel 6.18 vs 2.6.35:** unequal by design (§2 29–30).
6. **avahi count:** ours 1 (`--no-drop-root`, no `avahi` user) vs stock's 2 — all three services present; flagged for ruling (§1).
7. **Cold-boot trigger:** our runs used `ssh 'sync; reboot'` (the firmware re-boots the card from `sd:`; fresh `boot_id` each time, ~48 s back to SSH) — a warm reboot trigger versus §3's literal `boot sd:\boot\olpc.fth` firmware command. Functionally equivalent for measurement (fresh kernel boot, idle, settled); disclosed, not hidden.
8. **MemTotal:** ours 229508 kB vs stock 231460 kB (~2 MB less visible to userspace on our kernel).
9. **Run-gate self-match artifact:** see §1 — harmless, cross-checked with `/proc/*/comm`.

---

## 5. Reproducibility

- Raw captures: `reports/baseline-raw/ours-{1,2,3}/run{1,2,3}-measurement.txt` (119 lines each: gate + SPEC bench + meminfo/free/RSS/loadavg/swaps/bootid/kernel).
- Comparison tool: `tools/m2a-compare.py` (parses `ours-*`, computes medians, vs the recon) — re-run once the stock runs land to regenerate §3 with both sides.
- **Spread is tight** (mem 68920–69992 kB; awk 53.65–53.94 s; sha256 17.81–17.95 s; dd 1066 in all three) → the measurement is reproducible, not a one-off.

## 6. Next steps

1. **Stock side (BLOCKED — owner action):** remove the card from .152, normal power-on, run §3 on stock 3×, reseat the card. Then finalize §3 with stock medians + a valid A/B.
2. **Ours:** complete (3/3). Run 3 recorded 2026-12-08 00:03:34 UTC.
3. Once both sides are under protocol: finalize this report; the README/post may carry memory/speed claims again (§3).
4. **Separate, not M2a:** Instruction 10 (modern track: pyexpat rebuild → home-view shot) is not started; the modern tree (Sugar 0.122) still cannot reach its home view (`xml`/pyexpat missing). That is M2b territory (modern vs stock 13.2.11 on an unlocked unit, §5).