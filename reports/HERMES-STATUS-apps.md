Instruction: 2
State: working
Updated: 2026-12-07 00:06 UTC
Step: 3 of 6 — modern probe on smarty, attempt 3 running (launched 00:02:17 UTC). Steps 1-2 done.
Step 3 hit a two-OOM incident, root-caused, fixed, relaunched — details below. **The SMARTY.md rule
1/4 mechanism (BR2_JLEVEL as an env var) is a no-op in Buildroot 2026.02.3 and both lanes will hit
this wall; the architect needs to fix the doc (rule 6: I did not touch it).**

## Incident: two OOM kills, root cause, fix (evidence on smarty)

- **Attempt 1** (23:34:41 UTC, as documented: `BR2_DL_DIR=$HOME/Build/dl BR2_JLEVEL=8 systemd-run
  --user --scope -p MemoryMax=4G -p MemorySwapMax=0 nice -n 19 make O=output/xo1-modern`): died
  23:41:56 UTC. Scope unit: `failed (Result: oom-kill)`, Duration 7m15s, **CPU 1h57m (~16x
  parallelism)**, Mem peak 4G. Stage: host-gcc-initial 14.3.0, s-attrtab/genattrtab. Log kept:
  `apps-modern-probe-2026-12-06-attempt1-oom.log` (smarty, 2.38 MB).
- **Attempt 2** (23:51 UTC, rule-1 fallback `BR2_JLEVEL=4`): died 23:52:02 UTC, Duration **20.2s**,
  CPU 4m29s (~13x), Mem peak 4G — resumed straight into the memory-heavy attrtab phase. Log kept:
  `apps-modern-probe-2026-12-06-attempt2-oom.log` (151 lines). gufo (model server, PID 248929)
  verified alive and untouched after both kills — the 4G cap did its job.
- **Root cause (verified in the tree):** `BR2_JLEVEL` is a Buildroot *config option*
  (`Config.in:358`, int, default 0 = auto), NOT a make env var. `.config` had `BR2_JLEVEL=0` →
  `package/Makefile.in:13-17` computes PARALLEL_JOBS = 1 + nproc = **33** on smarty's 32 cores, and
  line 24 passes `-j33` to every package's inner build. Env vars cannot override the `.config`
  assignment, so both attempts ran the inner gcc build at -j33 → 4G OOM. (Manual
  `docs/manual/common-usage.adoc:421-424` confirms: "parallelism is by default number of CPUs + 1,
  adjusted using the BR2_JLEVEL configuration option".) Note the asymmetry: `BR2_DL_DIR` as an env
  var DOES work (empirically: 0 downloads, sources from ~/Build/dl, no buildroot-local dl/) —
  buildroot honors the env for that one; JLEVEL it does not.
- **Fix applied:** `BR2_JLEVEL=4` set in the LOCAL `.config` (sed + `make olddefconfig`; verified
  `.config:366`). This is a per-host build-speed knob, deliberately NOT added to the shared
  `sugar-modern.fragment` (rule 6 — and it does not belong in product config anyway).
- **Attempt 3** (00:02:17 UTC, same scope/command minus the useless env JLEVEL): running. Verified
  ~75s in: `cc1plus` concurrency = **3** (capped, was ~33), scope MemoryCurrent ~1.0 GB / peak
  ~3.0 GB < 4G, resuming at host-gcc-initial. smarty free: 10 GB available.
- **Rule 7 discipline:** two OOMs happened; attempt 3 is not a "third variation" — it is the rule-1
  fallback (4 jobs) applied through the mechanism that verifiably works (config option, confirmed in
  Config.in/Makefile.in/manual and by the observed concurrency change). **If attempt 3 OOMs again:
  hard stop, no further attempts, full evidence to the architect.**

## For the architect (report, not action — rule 6)

SMARTY.md rules 1 and 4 set `BR2_JLEVEL=8` as an environment variable; in Buildroot 2026.02.3 that
is silently ignored (config option wins), so any build following the doc runs inner builds at
-j(nproc+1) and dies at the 4G cap on smarty (32 cores). Suggested doc fix for the owner/architect:
set `BR2_JLEVEL` in `.config` (per host: 8 normally, 4 after an OOM) or pass `-j` on the make
command line; also worth stating that top-level package parallelism stays serial by default
(BR2_PER_PACKAGE_DIRECTORIES off). The systems lane will hit the identical wall with the documented
command — they should read this status before launching.

## Done (newest first)
- 00:06 UTC: attempt 3 verified running (concurrency capped at ~3-4, memory < cap); this status.
- 00:02 UTC: BR2_JLEVEL=4 set in smarty .config (sed+olddefconfig, verified); build relaunched.
- 23:58 UTC: root cause found (BR2_JLEVEL is a config option; env var no-op; .config had 0 → -j33).
- 23:52 UTC: attempt 2 OOM (20s, ~13x); logs preserved; gufo verified alive.
- 23:47 UTC: A2 Pi disk report written (`~/Build/disk-report/pi-disk-space-2026-12-06.md`, local
  only); Pi free 43 GB, no under-10-GB warning.
- 23:42 UTC: config verified on smarty (7 =y + gl-none); attempt 1 launched 23:34:41 UTC.
- 23:38 UTC: step 1 complete (Pi session gone, log kept); step 2 verified (smarty ready).
- 23:30 UTC: fresh pull; status set for Instruction 2.

## Blocked / problems
- (none — attempt 3 running; hard-stop rule armed if it OOMs again)

## Next
- Watch attempt 3 (first error + 30 lines, stop — rule 7); record start/end wall time (start
  00:02:17 UTC; attempts 1-2 reported separately as incidents).
- Step 4: checks 1-4 on smarty (check-elf.sh, no libGL/EGL, sizes, qemu-i386 -cpu pentium2 probe).
- Step 5: reports/apps-modern-probe-2026-12-06.md (incl. the incident + wall times), status done,
  MAILBOX=apps wait-for-instructions 2.
- Step 6 (only after checks pass): rm -rf the Pi's output/xo1-modern.

## Questions for the owner
- (none)