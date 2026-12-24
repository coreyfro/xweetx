# D49 trace: why the metadata fields come out empty after an unclean stop

Date: 2026-12-18 (cron-1300 run). Task: D49 row (A-117 ③), first checklist
item — "trace why the fields come out empty (metadatastore's write path; a
file truncated on open and never written is the likely cause)". Status:
**traced**; the architect's suspicion is close but needs one refinement
(below). Patch staged from this trace; VM proof pending.

Source under analysis: sugar-datastore **v0.122** tag archive
(sha256 `2c91b8ac…d9cf81`, the exact source `package/sugar3-datastore.mk`
ships), fetched fresh from GitHub for this trace.

## 1. The failure chain, end to end

1. **The rebuild writes metadata back.** `_update_index` →
   `__update_index_cb` (datastore.py:205-251) processes one entry per idle
   tick: `retrieve(uid)` (:215) → fill missing `filesize`/`timestamp`/
   `creation_time` (:216-235) → `if update_metadata: metadata_store.store(uid, props)`
   (:236-237). This is the one code path that creates/updates those fields
   for many entries in a burst — at boot, exactly when an XO loses power.
2. **The write path has no fsync.** `MetadataStore._set_property`
   (metadatastore.py:27-65): value encoded → written to `.key` temp file →
   `close()` → `os.rename(tpath, fpath)`. No `fsync` on the file, none on
   the directory. Durability is left entirely to ext4's background commit
   (default ~5 s) + journal ordering.
3. **The D47 kill test stopped the guest hard — a power-cut equivalent.**
   The harness killed `datastore-service` with `kill -9` and moved its dbus
   activation aside (so no auto-restart could finish the rebuild), then
   asked qemu to power down. With the DS service dead the guest's shutdown
   hung; the driver log records it: `vxo: power-down timed out; TERM`
   (smarty `~/d47-results/killrun-B-20261218T190818Z/driver.log`). SIGTERM
   to qemu = hard stop: the guest's page cache — including every non-fsynced
   write and the ext4 journal state — is gone.
4. **Result on disk: zero-length files with the right names.** With delayed
   allocation, ext4 can commit a directory entry (the rename) while losing
   the data blocks. Direct evidence — the offline post-kill dump
   (`killrun-B-20261218T190818Z/rdump-killed/`, debugfs-based):
   **79 empty `uid` + 78 empty `creation_time` value files** under
   `datastore/<shard>/<uuid>/metadata/` (plus `index_updated`, `ds_clean`,
   `flintlock` — those three are intentionally-empty existence markers,
   not corruption). Entry dirs themselves survived the kill (the loss
   happened on the NEXT boot, via step 6).
5. **The read path turns an empty file into `b''`.**
   `metadatareader.c add_property` (:49-59): a 0-byte property file yields
   `PyBytes_FromString("")`.
6. **…and into a fatal ValueError.** `MetadataStore.retrieve`
   (metadatastore.py:82-88) converts `filesize`/`creation_time`/`timestamp`
   with `dbus.Int32(value)` → `ValueError: invalid literal for int() with
   base 10: b''` — the exact D47 signature (×122 in the reported run). An
   empty `uid` file does NOT raise (string keys decode to `''`); the empty
   `creation_time` is the fatal one.
7. **The handler deletes the whole entry.** datastore.py:239-251: the broad
   `except Exception` logs "corrupt entry" and `shutil.rmtree(entry_path)` —
   recoverable metadata damage became total entry loss (122 of 2000 in the
   reported killrun; ~79 entries carry empty fields in the dumped run).

## 2. Refinement of the row's hypothesis

"a file truncated on open and never written" — **almost**. The truncation
does happen on open (`open(tpath, 'wb')`), but on the `.key` TEMP file;
the final file is only ever replaced by rename, which is atomic w.r.t. the
name. A process-level `kill -9` alone cannot empty the final file. The
empty final file needs the **unclean stop of the whole guest** (step 3)
combined with the **missing fsync** (step 2): the rename's directory entry
reaches the journal, its data blocks do not. On the XO the two always come
together — power cut kills both at once — which is why this is the P1 the
architect named ("a child's work deleted after a power cut").

Two adjacent findings, NOT in the patch scope (architect's call):

- `migration.py:79` (`_migrate_metadata`) writes properties directly to the
  final path, `open(final, 'w')` — truncate-then-write, genuinely
  non-atomic; reachable only during a 0.96 → modern layout migration, not
  on the rebuild path traced here. Same disease, different door.
- `filestore.py _AsyncCopy` (filestore.py:225-226) writes the entry's data
  file with no fsync either — a crash can leave a truncated activity file.
  Different blast radius (one activity's file vs. the entry's whole
  existence), same family.
- Reader-side tolerance (empty Int32 field treated as "missing" → re-fill)
  would make pre-patch corruption self-healing instead of quarantining the
  entry; listed for the architect, not implemented (row scopes (a)+(b)).

## 3. Why the rebuild maximizes the exposure window

Before any rebuild, the seed entries already carried their metadata (written
once, long ago, by the saving activity — durable by now). The rebuild's
write-back is the moment those fields are (re)created in bulk: 2000 entries
× several properties in ~20 s, every one a rename without fsync. Kill or
power-cut inside that window and the exposed set = the entries processed so
far — which is why the corrupted count tracked the kill-time doccount in
D47 (122 ≈ doccount 100 + pending batch + in-flight).

## 4. The fix (staged this run)

`patches/ask/sugar3-datastore-0002-atomic-metadata-writes-and-quarantine-corrupt-entries.patch`:

- **(a) metadatastore.py**: `_set_property` flushes + `fsync`s the temp
  file before the rename, then `fsync`s the directory so the rename itself
  is durable. After this, an unclean stop can at worst leave the OLD value
  or a `.key` leftover (which `store()`'s listdir loop removes) — never an
  empty final file.
- **(b) datastore.py**: the corrupt-entry handler calls the new
  `_quarantine_entry(uid)` — the entry directory moves (same filesystem =
  rename) to `<store root>/quarantine/<uid>`, logged with a running count;
  existing destinations get an `.<epoch>` suffix. Nothing is ever deleted.
  Quarantined entries stay out of the index; `find_all()` scans only
  two-char shard dirs, so the quarantine dir does not disturb indexing.

Verified: `patch -p1` clean standalone on the pristine v0.122 tarball and
after 0001 (series order 0001→0002; the handler hunk shares context with
0001's second hunk — fuzz 1, offset 2, documented in the patch header);
`py_compile` OK on both changed files.

Cost note for the A/B: (a) adds one file-fsync + one dir-fsync per changed
property. In the rebuild write-back that is ~3-5 properties × 2000 entries;
on the card's USB this is the number the row asks to measure. Optimization
options if it stings (per-store-dir batched dir-fsync; fsync only during
rebuild windows) are the architect's call, not this patch's.

## 5. Next (D49 row, remaining checklist items)

- [x] VM kill proof: 3 kills at different doccounts on the 2000-entry seed;
      entry dirs stay 2000 every time; next rebuild lists every
      non-quarantined entry; quarantine count logged. Harness: reuse the
      D47 killrun machinery (smarty `~/d47/`); fresh image copy per A-117 ⑤
      (`~/vxo-d47k/` deletion then goes to the owner — cron deletion wall).
      **DONE 2026-12-18** — series arm (0001+0002, the ship configuration;
      shipped code can't show the proof: D47's killrun-A-ctrl fast-pathed onto
      the partial index, no next rebuild): kills at doccount 50/700/1500, all
      2000 entry dirs standing, 0 empty metadata files (vs unfixed 79+78 empty
      / 122 rmtree'd), every boot-2 REBUILD-TRIGGERED -> doccount 2000;
      quarantine-handler leg via corrupt injection (C1): 3 zeroed
      `creation_time` files quarantined + logged (running count), never
      deleted, next rebuild listed the remaining 1997. Evidence:
      `workshop/reports/d49-data-loss-fix-vm-2026-12-18.md` §2-3 +
      `workshop/reports/d49-evidence/kill-K*/`, `corrupt-C1/`; harness
      `tools/d49-killrun.sh`.
- [x] A/B the rebuild time cost of (a); run together with the D47 batching
      patch (series order verified above).
      **DONE 2026-12-18** — two metrics: driver (index construction): series
      8.07-8.12 s == batch-only 8.07-8.09 s, (a) adds nothing there; natural
      span (where (a)'s fsyncs land): batch-only 19.1-20.3 s vs series
      23.6-26.0 s = median +4.8 s (+24 %), no arm overlap; VM storage is a
      lower bound (K18 card A/B measures real storage). Evidence:
      `workshop/reports/d49-data-loss-fix-vm-2026-12-18.md` §4 +
      `workshop/reports/d49-evidence/{summary-ab.tsv,summary-natspan-clean.tsv}`;
      harnesses `tools/d49-ab.sh`, `tools/d49-natspan.sh` + `spol.py`.
- [x] Draft the upstream issue text (owner sends; nothing public from here).
      **DONE 2026-12-18** — `patches/upstream-drafts/sugar-datastore-issue-note-unclean-stop-entry-loss.md`
      (paste-ready title+body, provenance, owner notes; duplicate check via
      GitHub search API: no existing issue — #21/#23 near-misses unrelated and
      documented in the draft).

Evidence pointers: smarty `~/d47-results/killrun-B-20261218T190818Z/`
(`rdump-killed/`, `driver.log`, `boot2-datastore-log.txt`),
`~/d47/d47-run.sh` (killrun phase), `~/d47/vxo-nosnap.sh` (do_stop: QMP
powerdown → 20 s → TERM → KILL). D47 report §4.3
(`workshop/reports/d47-rebuild-batching-ab-vm-2026-12-18.md`).