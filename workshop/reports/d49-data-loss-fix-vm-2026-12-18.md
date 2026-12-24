# D49 — Data-loss fix: VM kill proof + quarantine proof + rebuild-cost A/B (VM, report-only)

Date: 2026-12-18 (cron run, DESK lane) · Task: `workshop/TASKS.md` D49 (P1) · Authority: A-117 ③
Rule 12 honoured: the fix patch stays under `patches/ask/`; all VM work is report-only;
nothing wired into any recipe or built flavour before R1/K18.

## 0. Result (one paragraph)

The D49 checklist is closed. **Kill proof (3 kills at different doccounts): PASS** —
with the series arm (0001 batching + 0002 fsync/quarantine, the intended ship
configuration) injected into the 2000-seed VM image, killing the datastore service
mid-rebuild at doccount 50 / 700 / 1500 and hard-stopping the guest (power-cut
equivalent) left **all 2000 entry directories standing in every run**, **zero
zero-length property files** in the post-kill offline dumps, and the next start
correctly saw the index stale and rebuilt it in full (doccount 2000, both flags,
quarantine count 0 — the fsync fix prevents the corruption, so the handler never
had to fire). Against the unfixed baseline (D47: 79+78 empty files, **122 of 2000
entries rmtree'd**) this is the fix doing its job at the source. **Quarantine
handler proof: PASS** — 3 deliberately zeroed `creation_time` files were quarantined
(moved aside, logged with running count), never deleted, and the next rebuild
listed the remaining 1997. **Rebuild-cost A/B**: the fsync'd write path costs nothing on index construction
(driver-metric spans series 8.07–8.12 s vs batch-only 8.07–8.09 s — identical);
its cost lands entirely on the rebuild's metadata write-back phase: the natural
2000-entry rebuild goes from 19.1–20.3 s (batch-only) to 23.6–26.0 s (series), a
median **+4.8 s (+24 %)** with no overlap between arms — the durability tax, and
still faster than the shipped stack's estimated ~32 s natural rebuild (§4.3). The upstream issue text is
drafted at `patches/upstream-drafts/sugar-datastore-issue-note-unclean-stop-entry-loss.md`
(duplicate check: no existing upstream issue; owner sends).

## 1. What is proven, and on which arm

The row's proof spec: *"3 kills at different doccounts: entry dirs stay at 2000
every time, and after the next rebuild the Journal lists every entry that is not
quarantined, with the quarantine count logged. A/B the rebuild time cost of (a),
and run it together with the D47 batching patch."*

**The proof runs the SERIES arm (0001 + 0002 together), not shipped code alone.**
Two reasons, both evidence-backed:

1. Shipped code cannot show the proof outcome: D47's control-arm kill
   (`killrun-A-ctrl`, verdict `FAST-PATH-PARTIAL-UNSAFE`, killed at doccount 5)
   showed the shipped `indexstore` fast-pathing onto the partial index after a
   kill — *no next rebuild happens*, so neither the fix nor the handler is
   observable. 0001's flag deferral is what makes "the next rebuild" occur.
2. The series IS the ship configuration: K18's card A/B test flavour already
   includes 0001 + "D49 if done by then", and A-117 ② gave 0001 a second reason
   to ship. Proving the shipped-together stack is the honest target.

The handler half of the proof therefore gets its own deterministic run (§3.4):
with (a) preventing the corruption, a kill run never produces anything to
quarantine — so 3 entries are corrupted offline (zeroed `creation_time` value
files via debugfs on the frozen copy) and the rebuild's handling of them is
observed directly.

## 2. Harness — `tools/d49-killrun.sh` (+ `tools/d49-ab.sh`, `tools/d49-natspan.sh`)

Repo copies of the smarty harnesses (`~/d49/d49-killrun.sh` etc.), precedent
`tools/d36/`, `tools/d38/`:

- **Kill mechanics verbatim from D47 killrun v2/v3**: `kill -9` the
  datastore-service AND move its dbus activation aside in ONE remote command (else
  dbus reactivates within ~2 s and completes the rebuild); stop = QMP
  `system_powerdown` → 20 s → TERM → KILL (`vxo-nosnap.sh` do_stop — the TERM
  path logged "power-down timed out; TERM" in every run = genuine hard stop =
  page cache + journal state lost, power-cut equivalent); activation restored +
  boot log moved aside before the reboot leg.
- **Injection**: the guest ships only `.pyc` under `carquinyol/`; the series pycs
  are compiled from the patched v0.122 tree on smarty (Python 3.14.8 both sides;
  magic `2b0e0d0a` verified against all three shipped originals — metadatastore's
  taken straight from the seed image since D47's `orig/` backup predates it) and
  written with debugfs rm+write, sha-verified per file (D47's inject pattern,
  mode-check-not-sif lesson included).
- **Fresh sparse copy of the 2000-seed per run** (A-117 ⑤): the seed original
  `~/vxo-d40/rootfs.img.2000seed-1797610206` stays untouched; `~/vxo-d47k/` left
  in place for the owner's deletion one-liner (§6).
- **Offline forensics, K1 lesson applied**: after a hard stop the image's
  inode-bitmap block can be torn ("Inode bitmap checksum does not match") and
  debugfs refuses to open it (D47's rdumps got lucky with crash timing). The
  harness now rdumps an **e2fsck-repaired copy** (journal replayed — the most
  consistent crash-time view); the frozen original is kept. K1b's e2fsck log:
  "recovering journal" + free-block/free-inode count fixes only — genuine
  post-crash state, no data-file repair.
- **Entry counts are shard-scoped**: `find <store>/[0-9a-f][0-9a-f] -mindepth 1
  -maxdepth 1 -type d` — K1's first attempt counted 2001 with a raw depth-2 find;
  the extra directory was diagnosed as `checksums/queue` (the filestore's
  checksum queue, not an entry) and excluded.
- **Completion detection**: doccount-stability polling replaced D47's log-quiet
  heuristic after K1-run-1 measured mid-rebuild (see §2.1); the A/B uses a
  guest-side 2 s poller hitting a known target (§4).

### 2.1 Harness faults found en route (all root-caused, ledger for reuse)

1. **K1 run-1 FAIL was a harness artifact, not a product result**: the log-quiet
   heuristic fired mid-rebuild (the fsync'd series rebuild is slower, so log
   gaps exceeded the 20 s quiet window) → measured doccount 1600 of a still-running
   rebuild; plus the raw depth-2 count (2001 = 2000 entries + `checksums/queue`).
   Both fixed (§2); the FAIL row stays in `~/d49/summary.tsv` as honest history.
2. **Staging-before-ssh in the first A/B script**: `cat | ssh` staging ran before
   the guest sshd was up → every pipe failed silently → the doccount probe spun
   900 s on a missing `/tmp` file. Fixed (wait_ssh before staging) + a zero-byte
   staging check added (D47 fault #3 pattern). The aborted attempt is renamed
   `ab-S1-ABORTED-staging-bug-*` in the results dir.
3. **pgrep self-match**: checking "is my qemu still running" with a pattern that
   appears in the checking shell's own command line matched the shell itself
   (two false positives + one accidental self-kill during recovery). Use the
   bracket trick (`qemu-system-i38[6]`) or `ps w | grep ... | grep -v grep`.

## 3. Kill-proof results (series arm, fresh seed copy per run)

Baseline for comparison — **unfixed v0.122, D47 killrun-B** (batch patch, killed
at doccount 100): post-kill dump 79 empty `uid` + 78 empty `creation_time` files;
next start's rebuild rmtree'd **122 of 2000 entries** (`ValueError: int(b'')` ×122).

| run | killed at doccount | hard stop | boot-2 verdict | final doccount | live entry dirs | quarantined | empty metadata files (live) | post-kill dump (offline) | verdict |
|-----|-------------------:|-----------|----------------|---------------:|----------------:|------------:|----------------------------:|--------------------------|---------|
| K1  | 50  (early)  | TERM ✓ | REBUILD-TRIGGERED | 2000 | 2000 | 0 | 0 | 2000 entries, 0 empty | **PASS** |
| K2  | 700 (mid)    | TERM ✓ | REBUILD-TRIGGERED | 2000 | 2000 | 0 | 0 | 2000 entries, 0 empty | **PASS** |
| K3  | 1500 (late)  | TERM ✓ | REBUILD-TRIGGERED | 2000 | 2000 | 0 | 0 | 2000 entries, 0 empty | **PASS** |

- Every boot-2 log: `Trigger index rebuild` (0001's flag deferral working — the
  killed run's partial index was correctly seen as stale), then a full rebuild to
  doccount 2000 with both flags set; K1b's boot-2 log carried **zero**
  tracebacks/corrupt-handler lines.
- Boot-2 was a genuine cold boot each time (K1b `/proc/uptime` = 9.99 s at first
  measurement).
- Post-kill offline dumps (fsck-repaired copies): 2000 uuid entry dirs, **0**
  zero-length metadata files, **0** empty `uid`/`creation_time`, **0** `.key`
  leftovers. The D47 signature (empty files → `b''` → rmtree) does not occur.
- Quarantine count logged: 0 lines in every run — nothing to quarantine because
  (a) prevented the corruption. That is the fix working at the source.

### 3.4 Quarantine-handler proof (corrupt injection, run C1)

3 entry dirs' `creation_time` value files zeroed offline (debugfs, frozen copy),
then boot + rebuild:

- `Quarantined corrupt entry ... running count` logged **3×** (running count
  visible in the log lines);
- all 3 moved to `<store>/quarantine/<uid>` (live count 3 = offline count 3) —
  **moved, not deleted**;
- live entry dirs 1997, final doccount **1997** — the Journal/index lists every
  entry that is not quarantined, exactly the row's requirement;
- the 3 zeroed files survive inside the quarantine dir (0 empty files outside it).

## 4. Rebuild-cost A/B of (a), run together with the 0001 batching patch

Two metrics, because (a)'s cost lands in a specific phase. First, what the code
does (v0.122 `datastore.py.__update_index_cb`, read on smarty):

```python
if not self._index_store.contains(uid):
    props = self._metadata_store.retrieve(uid)
    if 'filesize' not in props:      ... update_metadata = True
    if 'timestamp' not in props:     ... update_metadata = True
    if 'creation_time' not in props: ... update_metadata = True
    if update_metadata:
        self._metadata_store.store(uid, props)   # <- (a) fsync's THIS path
    self._index_store.store(uid, props)          # <- 0001 batches THIS path
```

Metadata write-back fires only for **missing** props. The seed lacks some, so the
first (natural) rebuild pays the write-back; a driver rebuild after a natural
warm-up finds every prop present and never touches the fsync'd path. Verified:
the S-arm driver span (8.08 s) equals D47's batch-only driver spans while the same
arm's natural rebuild took ~48 s to settle.

### 4.1 Driver metric (`drv47.py`, construct→done — index construction)

Same methodology as D47 §3 (same seed, same timed driver, `-snapshot` boots,
arms interleaved in one workspace): `tools/d49-ab.sh`, summary `~/d49/summary-ab.tsv`.

| run | arm | span (s) | doccount | flags |
|-----|-----|---------:|---------:|-------|
| S1 | series (0001+0002) | 8.08 | 2000 | ✓/✓ |
| B1 | batch-only (0001)  | 8.09 | 2000 | ✓/✓ |
| S2 | series | 8.12 | 2000 | ✓/✓ |
| B2 | batch-only | 8.07 | 2000 | ✓/✓ |
| S3 | series | 8.07 | 2000 | ✓/✓ |

**Index-construction cost is identical between arms (Δ < 0.05 s)** and matches
D47's batch-only band (6.06–8.09 s): (a) adds nothing here — the fsyncs are in
the metadata store, not the xapian commit path. (D47's control arm, 20.11–20.17 s,
measures the per-entry forced-commit cost that 0001 removes; not re-run.)

### 4.2 Natural-span metric (trigger→completion — where (a)'s fsyncs land)

`tools/d49-natspan.sh` + guest-side `spol.py` (xapian doccount every 2 s; span =
HIT epoch − trigger epoch, both guest clock — exact, no ssh noise, no log-quiet
heuristic). Interleaved S B S B S B, one workspace. Summary
`~/d49/summary-natspan-clean.tsv` (committed: `workshop/reports/d49-evidence/`).

| run | arm | natural span (s) | doccount | flags | quarantine lines |
|-----|-----|-----------------:|---------:|-------|-----------------:|
| S1 | series (0001+0002) | 26.0 | 2000 | ✓/✓ | 0 |
| B1 | batch-only (0001)  | 20.1 | 2000 | ✓/✓ | 0 |
| S2 | series | 24.9 | 2000 | ✓/✓ | 0 |
| B2 | batch-only | 20.3 | 2000 | ✓/✓ | 0 |
| S3 | series | 23.6 | 2000 | ✓/✓ | 0 |
| B3 | batch-only | 19.1 | 2000 | ✓/✓ | 0 |

### 4.3 Reading

- **The fsync'd metadata writes of (a) cost a median +4.8 s (+24 %) on the full
  natural 2000-entry rebuild**: series 23.6–26.0 s vs batch-only 19.1–20.3 s —
  **no overlap between arms** (every S run slower than every B run), so the delta
  is real, not noise. The cost sits entirely in the metadata write-back phase
  (~2000 entries × several props × file-fsync + dir-fsync each): index
  construction itself is identical (§4.1, Δ < 0.05 s).
- **Framing for the ship decision**: D47's control arm (shipped code) pays
  ~20.1 s of per-entry forced commits *alone* (driver metric) — its natural
  rebuild would be commits + write-back ≈ ~32 s (estimate: B's natural-minus-
  driver delta of ~12 s added to 20.1 s). The series stack does the same job in
  a ~24.9 s median natural rebuild: **still faster than shipped despite the
  fsync tax**, plus the stale-flag safety (0001) and the durability (0002).
- **VM storage flatters (a)**: these are virtio-disk fsyncs on a warm host cache;
  the card's eMMC/USB will cost more per fsync. The VM number is a lower bound —
  K18's card A/B (D49 flavour) is the real-storage measurement, per the row.
- All six runs ended doccount 2000, both flags set, zero quarantine lines — the
  fsyncs change *when* data lands, not *what* lands.

## 5. Upstream issue draft + duplicate check

Draft: `patches/upstream-drafts/sugar-datastore-issue-note-unclean-stop-entry-loss.md`
(house format: paste-ready title+body, provenance, owner notes). Covers: the
five-step failure chain with v0.122 line refs, the VM reproduction, impact
(child's work silently deleted after a power cut), the two-part fix with the
verified kill-proof numbers, the cost note, and the related same-family findings
(`migration.py` truncate-then-write, `filestore._AsyncCopy` no-fsync, reader-side
tolerance) explicitly marked as separate concerns; the staleness-flag bug is
mentioned in one sentence with its own patch available separately (architect/owner
can split).

**Duplicate check (2026-12-18, GitHub search API)**: no existing issue covers
this bug. Queries: `corrupt`, `rmtree`, `fsync`, `metadata loss`, `journal deleted`
against `repo:sugarlabs/sugar-datastore`. The two closed near-misses are unrelated:
#21 (2020) = rejected `_preview`/`filesize` type-conversion PR; #23 (2022) = the
CPython `PY_SSIZE_T_CLEAN` ABI bug ("Failed to convert metadata value to bytes"
in `metadatareader.retrieve`) — a build defect, not crash durability.

## 6. Residual risks, notes, and the owner queue

- **VM storage flatters (a)**: virtio-disk fsyncs here are cheap; on the card's
  eMMC/USB the write-back fsyncs could cost more. The VM number is a lower bound —
  the K18 card A/B (with the D49 flavour) is the real-storage measurement, per
  the row's plan.
- **`.key` leftovers**: post-fix, a crash can leave a `.key` temp file (never an
  empty final file); `store()`'s listdir loop removes them on the next pass
  (patch header documents this).
- **Out of scope by design** (patch header): `migration.py:79` truncate-then-write
  and `filestore._AsyncCopy`'s no-fsync data writes — same family, different blast
  radius; listed in the issue draft for the maintainers.
- **smarty disk** (/home 98 %, ~25 G free): this run added `~/vxo-d49/` +
  `~/vxo-d49ab/` (1.5 G sparse each), `~/d49/work-fsck.img` (480 M), rdump trees
  (~64 M × runs). Deletions are walled for cron (A-107) — owner one-liners below.
- **Owner queue** (unchanged + new): (1) N27 deletion unblocks N28/N22; (2) v0.1
  write kit ready (`workshop/RELEASE-v0.1.md` for `edcc9629`; A-117 ④: ship as-is OR
  wait for this D49 fix — the owner's call, and the fix is now VM-proven);
  (3) push of the queued commits stays walled for cron; (4) **new** — cleanup
  one-liners when convenient: `rm -rf ~/vxo-d47k ~/vxo-d49 ~/vxo-d49ab
  ~/d49/work-fsck.img` on smarty (all re-creatable; the seed original and
  `~/d47*` evidence stay); (5) **new** — the upstream issue draft awaits the
  owner's review + send (identity placeholders per standing rule).

## Evidence pointers

- smarty `~/d49/summary.tsv` (kill runs), `~/d49/summary-ab.tsv` (driver metric),
  `~/d49/summary-natspan.tsv` (natural spans), run logs `~/d49/run-*.log`
- smarty `~/d49-results/kill-K{1,2,3}-*/` (per-run: result.txt, forensics,
  e2fsck logs, boot logs, dsdir listings), `corrupt-C1-*/`, `ab-*/`, `ns-*/`
- Unfixed baseline: `~/d47-results/killrun-B-20261218T190818Z/` (D47 report §4.3)
- Repo: `workshop/reports/d49-data-loss-trace-2026-12-18.md` (trace), this report,
  `tools/d49-{killrun,ab,natspan}.sh`, `patches/upstream-drafts/sugar-datastore-issue-note-unclean-stop-entry-loss.md`,
  `workshop/reports/d49-evidence/` (small text extracts committed)