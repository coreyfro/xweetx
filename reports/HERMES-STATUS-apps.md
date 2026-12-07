Instruction: 4
State: working — steps 1-2 done and verified (NINJA_OPTS= -j4 via printvars); step 3 build RUNNING
since 01:47:00 UTC and already past the kill point: **harfbuzz (target) and host-harfbuzz both
rebuilt and installed with the cap in effect**. One MemoryPeak touch of the 4G cap, survived via
page-cache reclaim (anon only 177 MB). Stop rule still armed.
Updated: 2026-12-07 02:00 UTC

## Instruction 4 progress

- **Step 1 done:** git pull (73571a5 = external.mk append + SMARTY.md rule 1 update; reviewed:
  `NINJA_OPTS += -j$(PARALLEL_JOBS)` with the incident comment — clean, and the file's other
  overrides (xapian --disable-sse, gnutls --disable-hardware-acceleration, X-drivers -z lazy)
  untouched). rsync to smarty: RSYNC_OK.
- **Step 2 done:** `make O=output/xo1-modern printvars VARS=NINJA_OPTS` → **`NINJA_OPTS= -j4`**
  exactly as instructed.
- **Step 3 in progress:** same capped build resumed 01:47:00 UTC (no dirclean; scope
  `run-p1106846-i1161944.scope`; tmux apps-modern; log
  `apps-modern-probe-2026-12-06.log`).
  - **The fix works in the field:** target harfbuzz 12.3.2 — the package that OOM-killed at
    [17/107] with 34 uncapped jobs — rebuilt (ninja resumed incrementally) and **installed to
    staging + target with all stamps present**. host-harfbuzz 12.3.2 also built and installed.
  - **cc1plus observation (honest note):** I missed the live harfbuzz window by seconds — my first
    check (01:49:45) landed right as harfbuzz finished (cc1plus=0, host-freetype configuring).
    A 15s poller is now running (Pi: `~/Build/Apps/build-logs/cc1plus-poll-2026-12-07.log`,
    cc1plus+cc1 counts) and will capture real numbers for later builds; I'll put them in the
    final status. The deterministic evidence stands regardless: printvars shows -j4 on every
    ninja invocation, and 34-job harfbuzz died twice where capped harfbuzz passed.
  - **MemoryPeak touched the cap again (4294967296) — and survived:** memory.stat at 01:57 UTC:
    anon=177 MB, file=2.27 GB, slab=168 MB, pgscan=1,712,213, pgsteal=1,385,888 (81% reclaim
    success). The peak was page-cache pressure under heavy build I/O; the kernel reclaimed and no
    process was killed (contrast attempt-4: anon reached the cap → oom-kill). MemoryCurrent
    2.64 GB. The cap is doing its job.
  - Build progressing: harfbuzz → host-harfbuzz → htop → ifupdown-scripts → initscripts → libnl →
    iw → iwd → network-manager → host-xapp_xkbcomp (01:57:33). Log growing (2.86 MB).
  - Stop rule armed: first error + 30 lines, stop; another oom-kill with 4 ninja jobs → stop,
    report, no rerun.
- Steps 4-5 (checks 1-4 incl. `gi.require_foreign("cairo")`, report with wall time, Pi cleanup):
  pending build completion.

## Done (newest first)
- 02:00 UTC: this status; pushing. Watcher (build end) + cc1plus poller armed.
- 01:57 UTC: memory.stat verified (anon 177 MB vs cache 2.27 GB; reclaim healthy; no kill).
- 01:55 UTC: harfbuzz + host-harfbuzz confirmed built+installed; build at network-manager.
- 01:47 UTC: build relaunched (Instruction 4 step 3).
- 01:46 UTC: Instruction 4 pulled; external.mk + SMARTY.md reviewed; printvars = `-j4` (step 2).

## Blocked / problems
- (none — build running past the old kill point with the cap verified in place)

## Questions for the owner
- (none)