# Sugar-datastore issue draft — unclean stop during the index rebuild loses entries (DRAFT for the owner to review and send — never the agent)

Recipient: GitHub **sugarlabs/sugar-datastore** (our `sugar3-datastore` buildroot
package builds from its `v0.122` tag; the code below is `src/carquinyol/`). Added
2026-12-18 per **D49 / architect note A-117 ③**. The companion fix patch lives at
`patches/ask/sugar3-datastore-0002-atomic-metadata-writes-and-quarantine-corrupt-entries.patch`
(**under ask** per A-117 ② — the architect's shipping ruling comes before anything
is sent; filing the issue text does not commit the patch).

Duplicate check (2026-12-18, GitHub search API): no existing issue covers this bug.
The two closed near-misses are unrelated — #21 (2020) is a rejected `_preview`/
`filesize` type-conversion PR; #23 (2022) is the CPython `PY_SSIZE_T_CLEAN` ABI bug
("Failed to convert metadata value to bytes" in `metadatareader.retrieve`), a build
defect, not a crash-durability one. Queries run: `corrupt`, `rmtree`, `fsync`,
`metadata loss`, `journal deleted` against `repo:sugarlabs/sugar-datastore`.

## The issue text (paste-ready)

**Title:** Unclean stop during the index rebuild can zero metadata fields, after which the corrupt-entry handler deletes the whole entry

**Body:**

On v0.122, an unclean stop (power cut) while the index rebuild is writing metadata
back can leave zero-length property files in the datastore. On the next start the
rebuild reads them, fails to parse them, and the corrupt-entry handler's
`shutil.rmtree()` deletes the entire entry — activity file and metadata gone. On a
device where power loss is routine (an XO laptop on battery), this turns a transient
power event into permanent, silent loss of a child's work.

**The chain, end to end (all v0.122, line refs from the tag):**

1. **The rebuild is not read-only.** `__update_index_cb` (`datastore.py` ~205-251)
   processes one entry per idle tick and writes missing metadata back with
   `metadata_store.store(uid, props)` (~236-237). At boot — exactly when the device
   can lose power — this is a burst of many metadata writes (in our 2000-entry test
   store: 2000 entries × several properties over ~20 s).
2. **The write path has no fsync.** `MetadataStore._set_property`
   (`metadatastore.py` ~27-65) encodes the value, writes it to a `.key` temp file,
   `close()`s it, and `os.rename()`s it over the final path. No `fsync` on the file,
   none on the directory. Durability is left entirely to ext4's background commit
   (~5 s) plus journal ordering.
3. **An unclean stop turns that into a zero-length file.** With delayed allocation,
   ext4 can commit the directory entry (the rename) while losing the data blocks:
   what remains on disk is a 0-byte file with the right name. (A process-level
   `kill -9` alone cannot do this — the rename is atomic w.r.t. the name; it takes
   the stop of the whole machine, which on a handheld is the normal case.)
4. **The read path turns an empty file into `b''`.** `metadatareader.c`
   `add_property` (:49-59) yields `PyBytes_FromString("")` for a 0-byte file;
   `MetadataStore.retrieve` (`metadatastore.py` ~82-88) converts `filesize`,
   `creation_time` and `timestamp` with `dbus.Int32(value)` →
   `ValueError: invalid literal for int() with base 10: b''`. (An empty `uid` file
   does not raise — string keys decode to `''`; the empty `creation_time` is the
   fatal one.)
5. **The handler deletes the entry.** The broad `except` in `__update_index_cb`
   (~239-251) logs "corrupt entry" and calls `shutil.rmtree(entry_path)`:
   recoverable metadata damage becomes total entry loss.

**Reproduction (VM harness, QEMU i386, ext4, 2000-entry seeded store):**

1. Boot and wait for the natural index rebuild to start.
2. `kill -9` the `datastore-service` process mid-rebuild (at a chosen on-disk
   doccount) and move its dbus activation aside so nothing auto-restarts it.
3. Hard-stop the VM (QEMU `system_powerdown` → shutdown hangs with the service dead
   → SIGTERM to qemu after the timeout: the guest's page cache and ext4 journal
   state are lost — the power-cut equivalent).
4. Boot again and inspect.

Results with shipped v0.122 code: the post-kill offline image dump carries dozens
of zero-length property files (our run: 79 empty `uid` + 78 empty `creation_time`
value files under `datastore/<shard>/<uuid>/metadata/`); the next start's rebuild
logs one `ValueError ... b''` per affected entry and rmtrees them — **122 of 2000
entries deleted** in our run. The corrupted count tracks the kill-time doccount
(kill at doccount 11 → ~11 affected; kill at 100 → 122 including the pending batch
and in-flight writes).

**Impact:** a child's Journal entry — the activity file plus its metadata — is gone
after a power cut, with no recovery path and no warning beyond a log line. The
deletion is silent to the user: the entry simply disappears from the Journal.

**Proposed fix (two parts; patch available on request):**

(a) **Make the metadata write durable before the rename lands.** In
`_set_property`: `flush()` + `os.fsync()` the temp file, then rename, then
`os.fsync()` the containing directory so the rename itself is durable. After this,
an unclean stop can at worst leave the OLD value or a `.key` leftover (which
`store()`'s listdir loop removes) — never an empty final file.

(b) **Quarantine instead of delete.** The corrupt-entry handler moves the entry
directory aside — `<store root>/quarantine/<uid>`; same filesystem, so the move is
a rename and cannot lose data mid-way — and logs each quarantine with a running
count. Nothing is ever deleted; quarantined entries stay out of the index (the
Journal lists the rest) until an operator or a recovery tool moves them back.

With the patch applied, the same harness at three different kill-time doccounts
[50 / 700 / 1500 of 2000]: all 2000 entry directories survive every kill; zero
zero-length property files in the post-kill dumps; the next start rebuilds the full
index (doccount 2000) and the Journal lists every entry; quarantine count 0 — the
fsync fix prevents the corruption, so the handler never has to fire. (A separate
injection test with deliberately zeroed `creation_time` files confirms the handler
quarantines and logs them instead of deleting.)

**Cost note:** (a) adds one file-fsync + one directory-fsync per changed property.
In the rebuild write-back that is ~3-5 properties × N entries; on slow storage this
measurably slows the rebuild. Our VM harness (2000-entry store): the fsync'd writes
cost a median **+4.8 s / +24 %** — 23.6–26.0 s with them vs 19.1–20.3 s without, no
overlap between arms — a trade-off the maintainers may want to optimize, e.g. by
batching directory fsyncs per store directory, or by writing back only the fields an
entry cannot recompute itself: a companion patch along those lines measures a median
12.3 s vs 24.9 s for the fsync'd series in the same harness (separate patch;
available on request).

**Related findings, same family (separate concerns, listed for the maintainers):**

- `migration.py` `_migrate_metadata` (~:79) writes properties directly to the final
  path with `open(final, 'w')` — truncate-then-write, the same disease without the
  rename. Reachable only during a 0.96 → modern layout migration, not on the
  rebuild path above.
- `filestore.py` `_AsyncCopy` (~:225-226) writes the entry's data file with no fsync
  either — a crash can leave a truncated activity file. Different blast radius (one
  activity's file vs. the entry's whole existence), same root cause.
- Reader-side tolerance: treating an empty `Int32` field as "missing" (re-fill from
  the file) instead of raising would make any pre-patch corruption self-healing
  rather than entry-fatal. An alternative or complement to (b).
- Separately (different bug, different patch): after a kill mid-rebuild the
  `index_updated` marker can remain set on a partial index, so the next start
  serves it as complete. We have an independent fix proposal for that (rebuild
  commit batching + flag deferral) and can file it separately if useful.

*Disclosure: the issue text and patch were drafted with AI assistance (the
XWEETX/BEETX project's build agent) and tested in a reproducible VM harness; the
submitter stands behind them.*

## Provenance

- Trace: `workshop/reports/d49-data-loss-trace-2026-12-18.md` (v0.122 sources, sha256
  `2c91b8ac…d9cf81` — the exact package pin — plus the D47 post-kill dump).
- Patch: `patches/ask/sugar3-datastore-0002-…` — `patch -p1` clean on the pristine
  v0.122 tarball and after the batching patch (series order documented in its
  header); `py_compile` OK on both changed files.
- VM evidence (smarty): unfixed baseline `~/d47-results/killrun-B-20261218T190818Z/`
  (79+78 empty files; 122 entries rmtree'd; `rdump-killed/`, `driver.log` showing
  the hard stop). Fixed runs `~/d49-results/kill-K1-20261218T215655Z/`,
  `kill-K2-20261218T220209Z/`, `kill-K3-*` (post-kill rdumps via e2fsck journal-
  replayed copies — the frozen originals are kept; e2fsck logs show "recovering
  journal" + free-count fixes only, i.e. genuine post-crash state, no data repair).
- Harness: `tools/d49-killrun.sh` (repo) — kill mechanics are the D47 killrun v2/v3
  pattern (kill + dbus-activation-aside in one remote command; absolute probe paths;
  activation restored + boot log moved aside before the reboot leg).

## Notes for the owner (before sending)

- **Identity:** replace placeholder identities per the standing rule (README D15/
  A-83); no Signed-off-by in the draft — the DCO is yours to certify.
- **Patch status:** the fix patch is under `patches/ask` pending the architect's
  shipping ruling (A-117 ②) and the K18 card A/B. Filing the issue is compatible
  with either outcome, but expect maintainer questions about the patch; the
  paste-ready text above describes it well enough to stand alone if you prefer not
  to attach it.
- **K3 numbers:** the body's kill-proof sentence quotes doccounts 50/700/1500 —
  confirm against `~/d49/summary.tsv` after the third run lands before sending.
- **Scope choice:** the draft keeps the staleness-flag bug out (one sentence pointing
  at it). If you'd rather file it as its own issue, say so and I'll split it.
- **Upstream contact:** sugar-datastore is lightly maintained (last releases sparse);
  a bug of this severity may also warrant the OLPC mailing list — your call.