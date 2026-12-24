# D50 — Rebuild write-back only for non-recomputable gaps (patch 0003): VM A/B + kill proof

**Row (A-118 ⑤):** D49 follow-up — the fsync tax (+4.8 s, +24 % on a 2000-entry
rebuild) lands on the rebuild's metadata write-back, which rewrites every entry.
Check whether the write-back is needed when the fill changed nothing; if not,
write back only changed entries. A/B on the D49 harness, 3 each, and rerun one
D49 kill proof on the result. Fewer writes also means less SD wear. **VM numbers.**

**Result: DONE — patch 0003 wins the tax back AND beats the no-fsync reference.**
Natural-rebuild spans (same workspace, seed, method as D49; interleaved S' B
S' B S' B): **S' (0001+0002+0003) 11.5–13.4 s (median 12.3)** vs **B (batch-only)
19.6–25.0 s (median 20.1)** vs D49's S arm (0001+0002, previous day, same
workspace) **23.6–26.0 s (median 24.9)**. The +24 % tax is fully recovered — and
then some: S' lands ~39 % BELOW batch-only, because eliminating the write phase
outright beats merely making the writes cheaper (B still pays 2000 non-atomic
metadata writes; S' pays zero). Kill proof on the 0003 stack: **PASS**, equal to
D49's K3 (killed at doccount 1550 → boot 2 sees the index stale → full rebuild →
2000/2000 entries, 0 empty metadata files in the post-kill forensic dump, 0
quarantined). All 6 natspan boots: doccount 2000, flags yes/yes, 0 quarantine
lines. Nothing here touches a built image; card lane untouched (A-96).

## §1 Mechanism — why the write-back fired for every seeded entry (source trace)

The rebuild fill (`carquinyol/datastore.py`, `__update_index_cb`, v0.122 —
untouched by 0001/0002) checks three fields per entry and sets
`update_metadata = True` when any is missing, then stores the enriched props
back through `metadata_store.store()`:

| field | source of the value | recomputable? |
|---|---|---|
| `filesize` | `os.stat` of the entry's data file | YES — identical on every rebuild; `get_properties` already recomputes it at read time via `_fill_internal_props` |
| `timestamp` | `str(int(time.time()))` — now() | NO — a new value each rebuild; must be persisted once or it drifts |
| `creation_time` | parsed `ctime`, else a copy of `timestamp` | YES — derived from immutable inputs; identical on every rebuild |

The D41 seeder (`workshop/reports/d41-evidence/harness/d41-seed.py` lines 108–116)
writes title/timestamp/activity/activity_id/keep/icon-color/title_set_by_user/
mime_type — **not filesize, not creation_time**. So on the 2000-entry seed the
fill fires for ALL 2000 entries, and under 0002 each firing is an fsync'd
atomic write: 2000 × (temp write + fsync + rename) per rebuild = the measured
+4.8 s (+24 %) over the batch-only arm (D49 §A/B). D49's own trace header said
as much — "the rebuild is not read-only … at boot, exactly when an XO loses
power" — the write path was simultaneously the tax AND the data-loss exposure.

## §2 The patch — `patches/ask/sugar3-datastore-0003-rebuild-write-back-only-non-recomputable-gaps.patch`

Stack position: 0001 (batching) → 0002 (atomic writes + quarantine) → **0003**
(this). One logical change in `__update_index_cb`:

- drop `update_metadata = True` from the **filesize** branch (recomputable);
- drop `update_metadata = True` from the **creation_time** branch (recomputable);
- KEEP it for the **missing-timestamp** branch — the one field an entry can
  never reproduce; persisted exactly as before, so it stays stable across
  rebuilds;
- the index still receives the full enriched props (`index_store.store(uid,
  props)` untouched) — queries see filesize/creation_time as always;
- an entry already carrying all three fields was never written back (unchanged);
  a corrupt entry still goes to 0002's quarantine handler (untouched).

**UI-safety trace (why skipping the write-back changes no observable state):**

- Journal list/sort read `creation_time` + `filesize` from the **INDEX**
  (`jarabe/journal/model.py` PROPERTIES list carries both; `journaltoolbox.py`
  sort options query them) — the index is unchanged.
- `datastore.get_properties` reads the metadata file but fills `filesize` at
  read time itself (`_fill_internal_props`, os.stat); it never returned
  `creation_time` unless the file carried it — and on the seed it never did
  (the old code only added it *after* a rebuild's write-back).
- `expandedentry.py` / `model.py` guard `filesize` with stat fallbacks.
- Direct metadata-file readers (forensics, restore tooling) see the same files
  the entry was seeded with; both skipped fields remain derivable from them.

**Patch verification (smarty, 2026-12-19):** pristine `sugar-datastore-0.122`
sdist (`~/d47/src/`) + repo 0001 + repo 0002 apply clean and come out
byte-identical to the series tree `~/d49/series-src` (provenance check,
`diff -r` clean modulo a stray `.orig` backup and `__pycache__`); 0003 then
dry-runs and applies rc=0 on that series tree; `py_compile` OK under
python3.14 (guest-matched; the same interpreter that built D49's inject pycs).
`update_metadata = True` survives exactly once — the timestamp branch (line
238 of the patched file).

## §3 A/B — natural-rebuild span, D49 natspan method

Method verbatim from `d49-natspan.sh` (adapted as `~/d50-natspan.sh`: arm S'
sources `~/d50/inject-0003/*.pyc` — datastore compiled from series+0003 with
python3.14, indexstore/metadatastore = the D49 series pycs, unchanged by 0003;
arm B unchanged: 0001 pycs + the SHIPPED metadatastore): fresh `-snapshot`
boot of the kept-aside 2000-seed, guest-side span poller (spol.py: xapian
doccount every 2 s), trigger epoch from the guest log, span = HIT − trigger
(both guest clock), arms interleaved in ONE workspace so host drift hits both.
The natural span is the deliverable metric (d49-natspan.sh header): the driver
route measures a warm-up rebuild that finds every prop present and never pays
the write-back.

| run | arm | stack | span (s) | doccount | flags | quarantine lines |
|---|---|---|---|---|---|---|
| S1 | S' | 0001+0002+0003 | **13.4** | 2000 | yes/yes | 0 |
| B1 | B | 0001 + shipped metadatastore | 25.0 | 2000 | yes/yes | 0 |
| S2 | S' | 0001+0002+0003 | **11.5** | 2000 | yes/yes | 0 |
| B2 | B | 0001 + shipped metadatastore | 20.1 | 2000 | yes/yes | 0 |
| S3 | S' | 0001+0002+0003 | **12.3** | 2000 | yes/yes | 0 |
| B3 | B | 0001 + shipped metadatastore | 19.6 | 2000 | yes/yes | 0 |

Reference bands (D49, same workspace, 2026-12-18, `~/d49/summary-natspan.tsv`):
S (0001+0002) 26.0 / 24.9 / 23.6 (median 24.9); B 20.1 / 20.3 / 19.1 (median
20.1).

**Reading:**

- **Drift anchor holds**: tonight's B median (20.1) equals D49's B median
  (20.1); B2/B3 (20.1/19.6) sit inside D49's band. B1 (25.0) is a first-run
  high — the first boot after ~24 h idle on the reused workspace; the two
  later B runs bracket the old band, so host conditions are comparable and the
  cross-day S comparison is valid.
- **Tax won back and passed**: S' median 12.3 vs B median 20.1 = **−7.8 s
  (−39 %)**; vs D49's S median 24.9 = **−12.6 s (−51 %)**. The +4.8 s (+24 %)
  fsync tax D49 measured is not merely recovered — removing the write phase
  entirely beats 0002's cheaper-but-still-present writes (B pays 2000
  temp-write + rename cycles with no fsync; S' pays none).
- **Correctness intact on both arms**: every boot doccount 2000, index_updated
  + ds_clean flags set, zero quarantine lines.

## §4 Kill proof on the 0003 stack — `kill K1`, PASS (equals D49's K3)

`~/d50-killrun.sh kill K1 1500` (D49 killrun mechanics verbatim: kill -9
datastore-service + dbus activation aside in one command; QMP powerdown → 20 s
→ TERM = hard stop = power-cut equivalent; fresh sparse copy of the frozen
seed per run; the seed original untouched):

- fresh copy + 0003 stack injected, sha-verified (mode 0664);
- boot 1: rebuild triggered (guest epoch 1797643831.14);
- **MID-REBUILD KILL at doccount=1550** (poll #22, target 1500 — deeper than
  D49's K1/K2, equal to K3's 1500);
- hard stop confirmed (power-down timeout → TERM); e2fsck on the work copy
  rc=1 (repaired-copy only; frozen original untouched);
- boot 2: **index seen STALE → full rebuild triggered** (0001's flag deferral
  working — a killed rebuild is never served as complete);
- boot 2 final: **doccount 2000**, FLAG-UPDATED-PRESENT;
- **forensic dump of the killed copy**: `uuid-entry-dirs=2000` (shard-scoped;
  the 2001 raw-depth2 is the known K1 diagnostic), **empty-metadata-files=0,
  empty-uid-files=0, empty-creation_time-files=0, dot-key-leftovers=0,
  quarantine-dir-present=0** — compare the UNFIXED baseline D49 measured on
  the same test: 79 + 78 empty files and 122 entries rmtree'd;
- quarantine count 0 — expected: with 0003 the rebuild performs no metadata
  writes, so the kill has nothing to corrupt on that path (the exposure D49
  fixed is structurally gone, not merely made safe). The quarantine HANDLER
  itself is untouched by 0003 and was proven separately by D49's C1
  corrupt-injection test (3/3 quarantined, 1997 listed).

Summary line (`~/d50/summary-kill.tsv`):
`kill K1 1550 REBUILD-TRIGGERED 2000 2000 0 PASS`.

Note: the killrun's opening banner still reads "series 0001+0002" — inherited
text from the D49 script; the injected set is verified 0003 (inject_series
sources `~/d50/inject-0003/`, sha-checked into the image, SYNTAX + grep
verified at adaptation time).

## §5 What this means for shipping (architect's call)

- **K18 test flavour**: A-118 ① put 0001+0002 together in K18's flavour. If
  the architect agrees, 0003 joins them — it removes ~2000 file creations +
  renames (and their fsyncs) from every unclean-shutdown boot's rebuild, on
  real storage that gap should be LARGER than the VM shows (D49's standing
  caveat: VM storage is a lower bound). Less SD/eMMC wear was the row's second
  motive; this delivers it.
- **v0.1 write-kit decision (owner)**: unchanged by this run — 0001/0002/0003
  are all VM-proven ask-stack candidates; the owner's call (ship `edcc9629` or
  wait) stands, now with a faster, equally-proven stack available.
- **D52 scope**: the upstream drafts were specified for "the two datastore
  patches" (D47 batching, D49 atomic writes + quarantine). If 0003 ships, a
  third draft (or a fold into the D49 issue text — upstream would see the same
  write-path argument) belongs beside them; flagged, not decided here.
- **Known behaviour difference, deliberate**: after a rebuild, metadata files
  of entries that lack filesize/creation_time stay that way (the index carries
  the enriched values). Any future tooling that reads those fields straight
  from the metadata file must derive them (os.stat / timestamp) exactly as
  `_fill_internal_props` and the fill itself do.

## §6 Evidence map

- Repo: `patches/ask/sugar3-datastore-0003-rebuild-write-back-only-non-recomputable-gaps.patch`
  (commit `3982793`); TASKS.md D50 row; this report.
- smarty A/B: `~/d50-natspan.sh`, `~/d50/inject-0003/*.pyc` (datastore sha256
  `1828e0b9…`, magic-matched to the D49 series pycs), evidence
  `~/d50-results/ns-{S,B}{1,2,3}-20261219T011959Z/`, table
  `~/d50/summary-natspan.tsv`, launch log `~/d50/natspan-launch.log`.
- smarty kill proof: `~/d50-killrun.sh`, evidence
  `~/d50-results/kill-K1-20261219T013010Z/` (driver.log, killed-at-doccount,
  boot2-final-doccount, forensics-rdump-killed.txt, rdump-killed/, …), summary
  `~/d50/summary-kill.tsv`, launch log `~/d50/killrun-launch.log`.
- Verify trees: `~/d50/verify-v1/{pristine,series-copy,v2,v3}` (provenance +
  apply checks); scratch on the Pi: `~/.hermes/cache/scratch/d50/` (patch
  repo + header/source copies).
- References: D49 report `workshop/reports/d49-data-loss-fix-vm-2026-12-18.md` (+ its
  `~/d49-results/ns-*` bands), D47 report §3–§4, `workshop/reports/d41-evidence/harness/d41-seed.py`.
- Frozen seed `~/vxo-d40/rootfs.img.2000seed-1797610206` untouched (provenance
  anchor re-verified at killrun start); workspaces `~/vxo-d49ab`, `~/vxo-d49`
  hold run state (owner cleanup list unchanged).

## §7 Caveats

- All numbers VM (qemu on smarty, virtio disk); real-card numbers come from K18.
- B1's 25.0 s is a first-run outlier on the reused workspace; medians and the
  two in-band B runs carry the comparison.
- The S' vs D49-S comparison is cross-day; the identical B medians bound the
  drift (≤0.0 s on medians, band ±0.7 s).
- `python3 -m py_compile` under host 3.14 produces guest-loadable sourceless
  pycs (magic-verified); the guest image ships .pyc only, so no .py/.pyc
  mismatch can occur there.
## Addendum — A-119 (2026-12-19): the real-world tax was smaller than +24 %

Stated plainly per the architect's note A-119 ①: the write-back fired for
ALL 2000 entries in this A/B because the D41 seeder left out
filesize/creation_time, and real entries mostly carry those fields. So the
real-world cost of 0002's fsync'd write-back is smaller than the +24 %
measured here, and 0003's win over it will be correspondingly smaller too
(the mechanism still holds: with the fields present, the fill changes
nothing and 0003 skips the write phase entirely). The VM numbers above are
the harness's numbers, not a claim about production storage. 0003 joins
0001+0002 in K18's flavour (A-119 ①), and gets its own third upstream draft
(A-119 ② scope call → row D54).
