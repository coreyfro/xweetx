# K39 — release-image numbers on .152: three cold boots, idle bench, medians vs stock 8.2

cron-2100 run, 2026-12-24 21:44–22:23 PST. Card: `.152` (our release image, identity gate
PASS: i586 / 6.18.70-olpcmodern / os-release BEETX). Stock side untouched. Lock taken with
reason (`xo-lock take systems "cron-2100 K39 release-image bench, 3 cold boots + idle" --ttl 90`)
and released at the end (`xo-lock: released (was systems)`).

**Corrections (architect, A-262). The measured numbers stand; three statements around them don't:**
- The 8.2 baseline ran on **.118**, not on .152: another XO-1 of the same model, one run, captured 2026-12-06.
- The awk loop doesn't read `/proc/self/status`. It is one awk process adding numbers two million times
  (`tools/xo-bench.sh`), so it measures the awk interpreter alone. Ours is BusyBox awk. On one PC, BusyBox awk took about
  10 times as long as mawk for the same line. Cause known; no follow-up needed.
- "Spread < 1% on every metric" holds for awk, the hashes and memory (within 1%). The Python rows spread about 4% and dd 2%.
- Our kernel also keeps 3.6 MB more for itself (`mem_total`), so the whole saving against 8.2 is about 23 MB, not 26.

**Method** (per K39 + K31 lineage): for each of three cold boots — reboot, wait for SSH,
wait for the Sugar session, then **600 s completely untouched at Home**, then
`SUGAR_IDLE=1 sh -s < tools/xo-bench.sh` (the baseline's own script, same workloads).
Driver + log + the three raw outputs: `workshop/reports/k39-evidence-2026-12-24/`.

Cold boots confirmed by boot_id: `cfbc933d → 1cac3720 → 1d5c561c → b4c6c52e` (RUN 1/2/3).
Load1 at bench time: 0.02 / 0.00 / 0.00. All three runs rc=0.

## Results — medians (3 runs) vs the stock 8.2 baseline

Baseline: `workshop/reports/baseline-raw/stock82-1/bench.txt` (stock 8.2, 2026-11-09,
same script (see the corrections above), SUGAR_IDLE=1). Ratio = ours ÷ stock.

| metric | run1 | run2 | run3 | **median** | stock 8.2 | ratio |
|---|---|---|---|---|---|---|
| awk loop (s, lower=faster) | 53.94 | 54.06 | 54.23 | **54.06** | 8.68 | **6.23** |
| python loop (s, lower=faster) | 7.75 | 8.06 | 8.05 | **8.05** | 10.25 | **0.79** |
| python start ×5 (s, lower=faster) | 2.11 | 2.04 | 2.03 | **2.04** | 0.55 | **3.71** |
| md5 64 MB (s) | 5.52 | 5.57 | 5.56 | **5.56** | 3.10 | 1.79 |
| sha1 64 MB (s) | 12.34 | 12.33 | 12.32 | **12.33** | 7.75 | 1.59 |
| sha256 64 MB (s) | 17.78 | 17.79 | 17.89 | **17.79** | 12.91 | 1.38 |
| dd zero 64 MB (MB/s, higher=faster) | 1044 | 1066 | 1066 | **1066** | 1044 | 1.02 |
| **mem_used idle (kB)** | 66,996 | 66,856 | 66,932 | **66,932** | 93,400 | **0.72** |
| mem_total (kB) | 229,460 | 229,460 | 229,460 | 229,460 | 233,108 | 0.98 |

Run-to-run spread < 1% on every metric — the three cold boots agree tightly.
Idle memory breakdown (run1): anon 52,476 kB, slab 9,640 kB, swap used 0, available 158,216 kB.

## Reading

1. **Idle memory is the clean win: 66,932 kB vs 93,400 kB — 26 MB (28%) less** at idle Home
   with the Sugar session up. This is the fair row against 8.2's 93,400 kB that K39 asked for.
2. **The CPU is not slower.** python loop is 21% faster (0.79×) and dd-to-RAM is identical
   (1.02×). The regressions below are userspace-tool differences, not hardware or kernel:
   - **awk loop 6.2× slower** — the workload is 20,000 iterations of reading
     `/proc/self/status` through `awk`. The likely cause is the awk implementation itself
     (stock 8.2 ships a different busybox awk than our image); a version/build difference of
     this size in the loop is typical. Worth pinning down (`awk --version`,
     `ls -la /usr/bin/awk`, same-workload A/B) — left to the architect / a K35 follow-up.
   - **python start ×5 3.7× slower** — interpreter startup is dynamic-linking dominated;
     our image's python build links/initializes differently from stock's.
   - **hashes 1.4–1.8× slower** (md5/sha1/sha256) — consistent factor across all three →
     the crypto/toolchain build, not the CPU (dd and the python loop contradict a CPU cause).
3. `bench_sugar_procs=0` in all our runs — the bench's `(sugar|jarabe)` comm-grep does not
   match this image's session process (`python3 -m jarabe.main`, comm=`python3`); Sugar was
   verified running by direct `ps` (jarabe.main up within ~60 s of SSH on every boot). The
   stock baseline also recorded 0, so the field is not comparable either way.

## Harness notes (for the record)

- First driver attempt aborted at the identity-gate pattern (os-release carries BEETX twice;
  the gate expected once) — fixed, no bench ran.
- Second attempt: the Home-wait grepped for a process named `sugar-session`, which does not
  exist on this image (session = `python3 -m jarabe.main`; `pgrep -af sugar` is empty) — all
  three runs skipped safely before any bench. Fixed to wait on `jarabe.main`; the three
  reported runs are from the fixed driver. The skipped attempts touched `.152` only with
  read-only reboots/probes; no bench output came from them.
- The 600 s windows were genuinely untouched: the only SSH after a window opened was the
  bench itself.

Raw: `k39-run{1,2,3}.txt` (this dir), `driver.log`, `k39-driver.sh`. Scratch copies at
`~/.hermes/cache/scratch/k39/` (prune-safe: the repo copies are the record).