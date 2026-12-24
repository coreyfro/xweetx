# D47 — Datastore rebuild batching: A/B + kill-mid-rebuild proof (VM, report-only)

Date: 2026-12-18 (cron run, DESK lane) · Task: `workshop/TASKS.md` D47 · Authority: A-115
Rule 12 honoured: source read + patch staged under `patches/ask/`, A/B in the VM only;
nothing wired into any recipe or built flavour before R1.

## 0. Result (one paragraph)

The card's question is answered in §1: v0.122 forces a commit+fsync per entry
(`store()` → `_flush(True)`); the 0.96.0 flush threshold is dead code, not bypassed;
2002 = 2000 + 1 + 1, exact match with D43's profile. The drafted patch
(`patches/ask/sugar3-datastore-0001-…`, §2) batches the rebuild's commits to every 50
entries and defers the `index_updated` flag to the final flush; normal writes are
byte-identical. A/B on the idle D40-seeded VM, 3+3 interleaved cold 2000-entry
rebuilds: **control 20.11–20.17 s vs batched 6.06–8.09 s — 2.49–2.72× faster
(−60–63 %)**, 6/6 runs end doccount 2000 + flags set. Kill-mid-rebuild proof (§4):
killed at doccount=100 with the flag suppressed (patch working), next start saw the
index stale and rebuilt in full — **the card's safety requirement passes**. But the
proof also surfaced a **pre-existing upstream data-loss hazard, independent of this
patch**: the kill interrupted the rebuild's per-entry metadata write-back, and the
vanilla corrupt-entry handler then *deleted* 122 of 2000 entry directories
(`ValueError: int(b'')` → rmtree). A control-arm kill (shipped pycs) was run to
confirm the hazard is patch-independent — result in §4.4. Recommendation in §5.

## 1. The card's question, answered from the sources

**Card:** "Read sugar-datastore 0.96.0's indexstore.py/datastore.py and explain why
commit runs 2002 times (a flush threshold bypassed during the rebuild, or none)."

**Version note first.** The card names 0.96.0, but the guest stack ships
**sugar3-datastore v0.122** (`package/sugar3-datastore/sugar3-datastore.mk`,
`SUGAR3_DATASTORE_VERSION = 0.122`; the classic `package/sugar-datastore` 0.96.0 is
python2 and not in the xo1-v02chat image). Confirmed by the D43 cProfile line refs:
`datastore.py:202/205` for `__update_index_cb` match v0.122 exactly (in 0.96.0 that
function sits at line 127). Both trees were extracted and read on smarty
(`~/d47/src/sugar-datastore-{0.96.0,0.122}/`).

**Why 2002 commits — there is no bypassed threshold; the threshold is dead code.**

- v0.96.0: `IndexStore.store()` ended with `self._flush()` — *no force*. `_flush()`
  committed only when `force or _pending_writes > _FLUSH_THRESHOLD` (threshold 20),
  else armed a 5 s `gobject.timeout_add_seconds(_FLUSH_TIMEOUT, ...)` fallback. So
  0.96.0 genuinely batched: one commit per 21st write + a 5 s idle net.
- v0.122: `store()` (indexstore.py:300) and `delete()` end with `self._flush(True)`
  — **forced**. Every mutation commits immediately and resets `_pending_writes` to 0,
  so `_pending_writes` never exceeds the threshold: the batching branch can never
  fire. The `_FLUSH_THRESHOLD = 20` / `_FLUSH_TIMEOUT = 5` machinery is inherited
  scaffolding from 0.96.0, unreachable during normal operation.
- Count reconciliation against D43's cProfile (2002 `commit` calls):
  **2000** forced commits from the 2000 per-entry `store()` calls
  **+ 1** forced commit from `close_index()` during `_rebuild_index` setup
  **+ 1** final `flush()` when the entry list empties = **2002, exact match**.
- Cost (D43 §5, profiled VM pass): `commit` self 9.33 s (44 %) + `fsync` self
  1.11 s (5 %) ≈ **49 % of the profiled wall**, ~5.2 ms per entry pair. The card's
  "49 %" is these two rows.

So: the rebuild pays a full xapian commit+fsync **per entry** because v0.122 forces
it, not because a threshold was bypassed. A safe batching point exists: the rebuild's
own write loop (`DataStore.__update_index_cb`, one uid per idle tick) — every write
there goes through `IndexStore.store()` → `_flush()`, and the rebuild ends with a
single forced `flush()` before `_index_updating = False`.

## 2. The patch — `patches/ask/sugar3-datastore-0001-batch-the-index-rebuild-commits-every-50-entries.patch`

Two parts, one reason (git-format-patch form; applies clean with `patch -p1` from the
v0.122 sdist root; `py_compile` OK on both files):

1. **Batching (the speed part).** `IndexStore` gains `_REBUILD_COMMIT_EVERY = 50` and
   `begin_rebuild_batching()` / `end_rebuild_batching()`. During a rebuild:
   `store()` calls `_flush(force=False)` instead of forcing; `_FLUSH_THRESHOLD` becomes
   an instance attribute set to 49, so the 50th pending write commits; the rebuild's
   final `flush()` commits the remainder (< 50 entries). The existing 5 s flush timeout
   still nets any stall. `DataStore._rebuild_index()` turns batching on before
   `_update_index()`; `__update_index_cb` turns it off and force-flushes when the
   entry list empties. **Normal writes are unchanged**: outside a rebuild
   `_rebuild_batching` is False and `store()` forces a commit per write exactly as
   before (byte-identical behaviour; only the threshold constant moved to an
   instance attribute with the same value 20).
2. **Stale-flag deferral (the safety part — required for part 1 to be safe, and it
   fixes a latent marker bug).** Today every commit re-creates the `index_updated`
   flag — *including mid-rebuild*: the marker claims "index up to date" while a
   rebuild is in progress, and the flag sits at a ~50 % duty cycle (removed at the top
   of each `_flush`, re-created after each commit). Kill the service mid-rebuild and
   the next start can take the fast path onto a **partial** index. With batching on,
   intermediate commits suppress the flag; only the rebuild's final flush sets it.
   Any kill during the rebuild therefore leaves the index marked stale → next start
   rebuilds in full. This is exactly the card's safety requirement, and it matters
   because XOs lose power uncleanly (A-115).

Residual risk (reported, not engineered around): if the idle callback dies on an
unexpected exception before the final flush, batching stays on — subsequent writes
still commit via the 5 s timeout net, but `index_updated` stays unset until some later
rebuild ends (extra rebuilds on following starts). Upstream carries the same class of
hazard for `_index_updating`.

## 3. A/B results — 3+3 cold 2000-entry VM rebuilds, interleaved

Harness: `~/d47/d47-run.sh` on smarty (phases prep/aron/aroff/run/killrun). Both arms
boot the **same** kept-aside 2000-seed image (`~/vxo-d40/rootfs.img.2000seed-1797610206`,
verified off-image: 2000 uuid entry dirs, NO index, NO `index_updated`/`ds_clean`
flags → every boot pays a full rebuild), via `tools/vxo.sh` (-snapshot, throwaway).
Arm B = the two patched `carquinyol` pyc injected into the image (debugfs rm+write,
sha-verified; mode check added after harness fault #2 below); arm A = the shipped
pyc restored (sha-verified against `~/d47/orig/SHA256SUMS`). Order: A1 B1 A2 B2 A3
B3, swapped between every boot.

Each run: let the service's natural rebuild finish, SIGTERM it, move the index+flags
aside in-guest, then relaunch the rebuild under the timed driver (`drv47.py`, the D43
part-2b route minus cProfile — wall time is the metric) and pump a GLib main loop
until `_index_updating` flips False. The driver prints the seed authority
(`ENTRIES-ON-DISK`) and verifies the outcome (on-disk doccount + flags).

| run | arm | span (construct→done) | doccount | index_updated | ds_clean |
|-----|-----|----------------------:|---------:|---------------|----------|
| A1  | shipped | 20.17 s | 2000 | True | True |
| B1  | patched |  8.09 s | 2000 | True | True |
| A2  | shipped | 20.11 s | 2000 | True | True |
| B2  | patched |  8.08 s | 2000 | True | True |
| A3  | shipped | 20.12 s | 2000 | True | True |
| B3  | patched |  6.06 s | 2000 | True | True |

- **Control is rock-steady: 20.11–20.17 s (σ ≈ 0.03 s)** — consistent with D43's
  unprofiled ~20 s on this VM.
- **Batched arm: 6.06–8.09 s (mean 7.41 s, median 8.08 s)** → **2.49–2.72× faster,
  a 60–63 % wall reduction**; even the slowest B run beats the fastest A run by 2.5×.
- Predicted commit count for arm B: 2000 stores ÷ 50 = 40 batch commits + 1
  close_index commit + 1 final flush = **42 vs the control's 2002** (arithmetic from
  §1; not re-profiled — the wall-time A/B is the card's deliverable).
- Every run ended with doccount 2000 and both flags set — the batching changes
  *when* commits happen, not *what* lands.
- B3's 6.06 s vs B1/B2's 8.08/8.09: within-run host noise; reported as-is.

**Natural (service-path) spans — inconclusive, reported honestly.** The same boots
also measured the service's own rebuild via the D43 quiet-heuristic (stop of
"Index updating" fallback lines + 20 s quiet): arm A 24.98/31.09/25.18 s, arm B
30.69/30.96/30.88 s at quiet-detection. Same-arm spread is ±6 s, so the heuristic
cannot resolve the difference here; it also lags completion by the quiet window and
depends on jarabe's concurrent query pattern (D43 established heavy load sensitivity:
~95 s under load vs tens of seconds idle). The driver-path numbers above are the
direct measurement (`_index_updating` flip on a quiesced VM).

### Harness faults found and fixed en route (D43 §6 precedent)

1. `doccount.py` probe used `~`, which under the root ssh wrapper resolves to
   `/root` → every probe returned `-1` → killrun v1 killed an idle service 150 s
   *after* the rebuild had completed; boot 2's fast path was then correct behavior.
   Fixed: absolute default path + explicit argv.
2. `debugfs sif <file> mode 0644` writes bare permission bits with no `S_IFREG` →
   guest kernel rejected the inode (`EXT4-fs error ... bogus i_mode (644)`, inode
   #2500 = datastore.pyc) and the carquinyol import died → no DS trigger. Fixed:
   plain debugfs `write` (lands a regular 0664 root-owned inode) + a stat/mode
   assertion after every injection. B1 was lost to this fault; A1–A3 unaffected
   (control arm needs no injection).

## 4. Kill-mid-rebuild proof (the card's safety requirement, A-115)

**Card:** "kill the datastore service mid-rebuild once; the next start must still
see the index as stale and rebuild in full, with all 2000 entries listed after it."

Harness: a second persistent copy (`~/vxo-d47k`, `vxo-nosnap.sh` — no `-snapshot`, so
the post-kill state survives the reboot), seeded fresh from the 2000-seed original
before every attempt. Kill = `kill -9` on `datastore-service` at the **first poll that
sees a partial on-disk index** (0 < doccount < 2000); the dbus activation file is moved
aside **in the same remote command as the kill** (lesson v2 below) and restored before
the reboot. After boot 2 settles: verdict from the DS log (trigger line?) + flag +
doccount; a third boot verifies the steady state.

### 4.1 Three attempts on the patched arm — two harness faults root-caused first

| attempt | EV (smarty `~/d47-results/`) | killed at | flag at kill | boot-2 verdict |
|---|---|---|---|---|
| v1 | `killrun-B-20261218T185319Z` | (idle, 150 s late) | PRESENT | fast path — **correct** for a completed index |
| v2 | `killrun-B-20261218T190250Z` | doccount 50 | **ABSENT** | fast path — **hijacked** (auto-restart completed the rebuild) |
| v3 | `killrun-B-20261218T190818Z` | doccount 100 | **ABSENT** | **REBUILD-TRIGGERED** ✓ |

- **v1 — probe fault.** The guest doccount probe used `~`, which under the root ssh
  wrapper resolves to `/root`: every read returned `-1`, the ≥300 wait timed out at
  150 s, and the kill landed ~3.5 min **after** the rebuild had completed. Boot 2's
  fast path was then correct behavior onto a complete, healthy index (my first verdict
  label called it "unsafe" — wrong; fixed in v3 to classify by doccount). Fix: absolute
  default path + explicit argv.
- **v2 — dbus auto-restart hijack.** A genuine mid-rebuild kill finally landed
  (doccount 50, flag **ABSENT** — first direct evidence the patch suppresses the flag
  mid-rebuild). But within ~2 s jarabe's next D-Bus query **re-activated the service**;
  the restarted instance logged `Index is not up-to-date` → `Trigger index rebuild`
  (live proof the staleness check works on a killed-and-restarted service) and
  completed the rebuild before QEMU stopped — so boot 2 again fast-pathed, this time
  onto a *complete* index. Post-kill doccount had already climbed 50 → 150 while the
  zombie-restarted service worked. Fix: move the activation file aside in the same
  remote command as the kill; restore it before the reboot leg.
- **v3 — valid run** (timeline below).

### 4.2 v3 result — the card's staleness requirement passes

1. Boot 1: natural trigger at epoch 1797620918.4; kill poll catches the partial index
   at **doccount 100**; `kill -9` + activation-disable in one command.
2. Post-kill state (verified in-guest): partial `index/` present, **`index_updated`
   ABSENT** (the patch's suppression — the shipped code would have re-created it with
   the last commit), `ds_clean` present (harmless: the staleness check prefers the
   index flag).
3. Reboot → boot 2: DS log shows `Index is not up-to-date` → **`Trigger index rebuild`**
   → full rebuild runs → completes; `index_updated` set by the final flush
   (flag-final PRESENT, captured 19:10:28).
4. Verify boot (boot 3, `killrun-B-verify-20261218T191344Z`): **fast path** — zero
   trigger lines in the boot window, flag mtime = boot-2's rebuild, `ds_clean`
   re-marked → steady state restored; later boots skip the rebuild.

**So: kill mid-rebuild → next start sees the index stale → rebuilds in full. PASS.**

### 4.3 …but "all 2000 entries listed after it" fails — an upstream data-loss hazard

The verify boot's doccount probe read **1878**, and an offline rdump count of the
post-kill image found **1879 uuid entry dirs vs the seed's 2001** — **122 entries
were deleted** between the kill and the verify boot. Boot 2's DS log (744 lines)
carries the signature ×122:

```
ERROR datastore: Error processing '9b830724-…'
ValueError: invalid literal for int() with base 10: b''
WARNING datastore: Will attempt to delete corrupt entry '9b830724-…'
```

Mechanism — **all vanilla v0.122 code; the D47 patch touches none of it**:

- The rebuild is not read-only: for each entry it fills missing props and
  **writes metadata back** (`datastore.py:215` retrieve → `:216-235` fill →
  `:236-237` `metadata_store.store(uid, props)`).
- The `kill -9` interrupted that write-back stream. Boot 1 had processed ≈100–150
  entries when killed (doccount 100 + pending batch + in-flight); the corrupted
  records number 122 — the counts track each other.
- Boot 2's rebuild then hit those records: an empty int field → `ValueError` inside
  the per-entry `try` → the broad handler at `:239-251` logs "corrupt entry" and
  **`shutil.rmtree`s the entry directory**. Deletion, not quarantine.
- The A/B runs never lost entries (6/6 doccount 2000) because nothing was killed —
  the hazard needs an unclean kill *during* the rebuild's write-back window.

This is exactly the scenario A-115 names ("XOs often lose power uncleanly"), and it
predates and sits orthogonal to the batching patch: the diff changes commit cadence
and flag timing only — neither the write-back (`:236-237`) nor the corrupt handler
(`:239-251`). (Why the interrupted records carry *empty* int fields rather than old
values lives inside the metadatastore backend/C extension — not traced here; flagged
as an open item.)

### 4.4 Control-arm kill — the shipped code fails the safety requirement outright

Same kill procedure, shipped pycs restored (`killrun-A-ctrl-20261218T192303Z`):

- Killed at **doccount 11** (first partial read; the control indexes slower).
- Flag at kill: **PRESENT** — the shipped per-entry commits re-create it after every
  write (the ~50 % duty cycle from §2; also the mechanism behind D46's unresolved
  "flags flip-flopped mid-run" observation — that open item is closed here).
- Boot 2: **no trigger — fast path onto the 11-doc index** (verdict
  `FAST-PATH-PARTIAL-UNSAFE`; index dir mtime = boot-1's, `ds_clean` re-marked).
  The Journal would serve 11 of 2000 entries as if complete — silent data
  unavailability, exactly the latent marker bug part 2 of the patch fixes.
- Entry dirs: 2001 — intact (the kill was too early to corrupt much, and the fast
  path never ran the corrupt handler; any corrupted records stay latent until the
  next rebuild).

| | patched (v3) | shipped (control) |
|---|---|---|
| killed at | doccount 100 | doccount 11 |
| flag at kill | **ABSENT** (suppressed) | **PRESENT** (per-entry commit) |
| next start | **sees stale → rebuilds in full** | **fast path onto partial index** |
| entries after | 1878 indexed / 1879 dirs (§4.3 loss) | 2000 dirs intact; 11-doc index served |

### 4.5 Verdict against the card

- "next start must still see the index as stale and rebuild in full" — **PASS with
  the patch** (v3), and demonstrated live on a restarted service too (v2's
  auto-restarted instance). **FAIL with the shipped code** (control: fast path onto
  a partial index).
- "with all 2000 entries listed after it" — **not met, for an upstream reason**: the
  interrupted metadata write-back plus the corrupt-entry rmtree handler cost 122
  entries (§4.3). No batching implementation can avoid this on the current code; the
  handler is the culprit, not the commit cadence.

## 5. Notes, caveats, handoff

**For the architect (rule 12 — nothing wired anywhere):**

1. **Approve/stage the batching patch** (`patches/ask/sugar3-datastore-0001-…`): the
   speedup is real and repeatable (2.49–2.72×, §3), correctness held 6/6, and the
   kill proof shows it converts a silent-partial-index failure into a full rebuild.
   Normal writes are byte-identical by construction.
2. **New hazard needs its own work package** (§4.3): an unclean kill during a rebuild
   can destroy ~6 % of entries via the upstream corrupt-entry handler. Candidate fix
   directions (not drafted — architect's call): quarantine-and-log instead of rmtree;
   treat a single-field parse error as "skip", not "corrupt"; or make the rebuild's
   metadata write-back atomic/tolerant of interruption. A K-row on card hardware
   (power-cut during rebuild) would quantify the real-world rate.
3. **D46 open item ③ closed**: the mid-run flag flip-flop was the shipped code's
   duty-cycle flag (removed/re-created around every forced commit); §4.4 shows the
   flag state at kill time is timing-dependent for the shipped code and deterministically
   absent mid-rebuild with the patch.

**Caveats:**

- Commit-count reduction (2002 → ~42 predicted, §3) is arithmetic from the profile,
  not re-profiled; a cProfile pass on arm B is a cheap follow-up if wanted.
- The natural service-path spans are inconclusive (§3) — load-sensitive heuristic;
  the driver-path numbers are the measurement.
- n=1 per kill arm. The v3 PASS is structural (flag suppressed ⇒ staleness check
  fires — the check itself is 60 lines of straight-line code), but a second patched
  kill would harden it; the control FAIL is likewise n=1.
- Smarty artifacts (all kept): `~/d47/` (harness `d47-run.sh`, `drv47.py`,
  `doccount.py`, `d47-verify.sh`, `count-entries.sh`, `chain.sh`, `orig/` shipped-pyc
  backups + SHA256SUMS, `inject/` patched pycs, `verify/` patch-applied sdist),
  `~/d47-results/` (every run + killrun EV incl. rdump counts), `~/vxo-d47/` (A/B
  copy, shipped pycs restored), `~/vxo-d47k/` (kill copy, **shipped pycs + post-control-kill
  state — do not reuse without a fresh seed restore**), the untouched 2000-seed original
  at `~/vxo-d40/rootfs.img.2000seed-1797610206`. Re-run: `~/d47/d47-run.sh {prep,run,killrun} [A|B]`.
- /home on smarty at 98 % (25 G free) — the d47 copies add ~3 G actual; cleanup is
  owner-run (deletions are walled for me).