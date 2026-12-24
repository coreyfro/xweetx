# K19 — v0.1 kernels A/B on the real XO-1 (.152): core benchmark, 3 runs (2026-12-20)

**Run:** cron-1000, 2026-12-20 ~10:12–10:47 PST. **Vehicle:** `tools/kernel-ab.sh 192.168.3.152 xo1 618 73d61`, BENCH=1, three consecutive runs per the SPEC 6 medians-of-3 protocol (A-156 §2; D64 runbook step 2). **Card:** the v0.1 candidate `199f048b` in .152 (identity chain: workshop/reports/bench-xos.md ledger + the ~09:10 probe entry). Agent key installed per A-156 §1 minutes before the first run (entry above).

## What ran

For each run: k618 (= active) plain reboot → smoke (+ bench); k73d61 = one-shot trial (`xo-kernel try 73d61`, reboot, OFW boots bzalt, flag consumed) → smoke (+ bench) → return reboot lands on k618 by design. The serial broker logged every boot (RX confirmed, K24-redo; console banner captured for all 6 boots + 3 returns: `serial-logs/serial-20261220T181229Z.log`, gitignored dir — banners quoted below).

| run | start (UTC) | report | k618 | k73d61 | end |
|---|---|---|---|---|---|
| 1 | 18:12 | `workshop/reports/kernel-ab-xo1-20261220T1812Z.md` | BOOTED 6.18.68-olpcmodern | BOOTED 7.3.9-olpcmodern-k73d61 | running 618 |
| 2 | 18:25 | `workshop/reports/kernel-ab-xo1-20261220T1825Z.md` | BOOTED | BOOTED | running 618 |
| 3 | 18:36 | `workshop/reports/kernel-ab-xo1-20261220T1836Z.md` | BOOTED | BOOTED | running 618 |

**6/6 boots, zero failures, zero unreachable trials, zero manual intervention.** Raw key=value files: `workshop/reports/kernel-ab-raw/xo1-20261220T{1812,1825,1836}Z/`.

## Medians of 3 (per kernel)

| key | k618 median | k73d61 median | read |
|---|---|---|---|
| uptime_s (smoke moment) | 56.66 | 57.85 | smoke timing jitter, not a kernel signal |
| init_s | 2.08 | 2.16 | +0.08 s on 7.3.9 |
| sshd_up_s | 19.60 | 19.60 | **identical** |
| mem_available_kb | 181956 | 181896 | equal (±0.03 %) |
| bench_awk_loop_s | 52.69 | 52.82 | equal (0.2 %) |
| bench_py_loop_s | 8.01 | 8.33 | ranges overlap fully (618: 7.77–8.33; 73d61: 7.60–8.45) |
| bench_py_start_x5_s | 2.12 | 2.12 | identical |
| bench_md5_64mb_s | 5.58 | 5.61 | equal |
| bench_sha1_64mb_s | 12.39 | 12.45 | equal |
| bench_sha256_64mb_s | 17.77 | 17.83 | equal (0.3 %) |
| bench_dd_zero_mbps | 1003 | 1003 | identical |
| bench_swap_used_kb | 0 | 0 | no swap on either |
| bench_mem_used_kb | 43388 | 42272 | 73d61 ~1.1 MB leaner at the bench point (slab 8808 vs 7676 kB in run 1 flips between runs — noise-level) |

Health identical on both kernels every run: identity ok, gateway ping ok, time sync ok, `olpc_dcon` + `usb8xxx` modules present, touchpad + backlight + wifi interfaces present, default route via 192.168.3.1. `dmesg_errors=3` identically on both kernels in every run; the fresh 618 boot after the runs shows ZERO error-or-worse lines (`dmesg | grep '^<[0-3]>'` empty) → transient/systemic to the capture window, flagged not chased. `services_missing=crond` on both, every run — an image fact (crond not in the image), not kernel-dependent; noted for the R1 pack.

## Verdict (kernel-level, card)

1. **Both v0.1 kernels boot and come up healthy on the real XO-1, every time** (6/6) — the direct card evidence for "v0.1 runs on today's LTS and today's mainline" at the boot level.
2. **Performance equal within noise** on every measured axis; the only repeatable deltas are init_s +0.08 s and sshd 0.00 s on 7.3.9 — smaller than the D62 VM delta (+0.38 s to login, shipped-bytes basis) and consistent with its "kernels equal" verdict. No regression from the kernel switch.
3. **The one-shot trial mechanism works on the real card** exactly as D64 rehearsed in the VM: `try` → OFW boots bzalt → flag consumed → return reboot lands on 618 without any `xo-kernel use` call. Verified end state after every run: running 618 = active 618, `trial: not armed`, lock free.
4. Console RX path alive through all reboots (broker banners: `OLPC Modern serial console (6.18.68-olpcmodern)` / `(7.3.9-olpcmodern-k73d61)` / back) — a failed trial would have a diagnosis path (A-154 §3).

## Flags (rule 12 — recorded, not acted on)

- **Stock-recon comparison shape mismatch:** the 2026-11-09 stock recon figures quoted in `tools/xo-bench.sh`'s header (awk_loop 8.84 s, py_loop 10.80 s, …) do not line up in shape with today's numbers on either kernel (awk ~52.7 s both). Protocol/interpreter difference (which awk/python the recon ran under) must be verified before ANY stock-comparison claim in R1. Today's numbers are valid for the 618-vs-73d61 comparison, which is what K19 needs.
- **BENCH_SUGAR_IDLE was not set** (bench ran with the Sugar session up but the flag unset; `bench_sugar_idle=0`, `bench_sugar_procs=0` rows) — the memory rows are "session up, not labeled idle-Home". Fine for A/B (same condition both kernels); the SPEC idle-RAM target needs the SUGAR_IDLE=1 protocol when measured against stock.

## Still open on K19 (row scope beyond the core benchmark)

- Start-to-Home + Calculate/Paint launch legs (Sugar-level; need the xtest/o12 harness session on the card — D65/D67 rehearsals are the template).
- Pad-pointer movement, F9/F10 brightness effect, DCON mono toggle — functional checks per kernel (presence confirmed on both by smoke; function untested on card).
- First-boot intro visual state (no fb capture yet; Sugar session was running normally as user `olpc` at the 10:08 pre-check).
- Then: K19 row → done; R1 gate updates (the O14 hand test remains the owner's).

## Hygiene

Owner absent throughout (`who` empty at every pre-check and close); lock held by kernel-ab itself per run (taken/released, verified free between runs); no reboot outside the runs (boot_ids: `0dc21167…` → `6559cda0…` → run2 → `49d9997b…` after run 3's return boot); broker stopped at close-out; nothing written on the card beyond kernel-ab's own operation (trial flag + the system's own journaling); no locks, servers or background jobs left running.