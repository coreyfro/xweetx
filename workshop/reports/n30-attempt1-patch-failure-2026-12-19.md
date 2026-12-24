# N30 attempt 1 post-mortem — datastore patch failure under buildroot's `-F0` (2026-12-19)

Run: cron-0201. Build: `xo1-v02chat` (v0.1 respin) on smarty, tmux `n30`, launched cron-0101
09:07:09 UTC, died 01:46:17 PST (~39 min in) at `sugar3-datastore 0.122 Patching`.
Fix commit: `563ecef`. Attempt 2: tmux `n30b`, log `~/Build/Apps/build-logs/n30-attempt2-2026-12-19.log`.

## 1. What failed

```
>>> sugar3-datastore 0.122 Patching
Applying 0002-atomic-metadata-writes-and-quarantine-corrupt-entries.patch using patch:
patching file src/carquinyol/metadatastore.py
patching file src/carquinyol/datastore.py
Hunk #2 FAILED at 241.
Hunk #3 succeeded at 266 (offset 5 lines).
1 out of 3 hunks FAILED -- saving rejects to file src/carquinyol/datastore.py.rej
make[1]: *** [.../.stamp_patched] Error 1
build.sh exit 2
```

Evidence preserved: `~/Build/Apps/build-logs/evidence-n30-attempt1/` (the `.rej` + log excerpt);
attempt-1 log `~/Build/Apps/build-logs/n30-v02chat-2026-12-19.log` (failure at lines ~235675-235689).

## 2. Root cause — the verification gap

Buildroot applies package patches with **zero fuzz**:
`patch -F0 -g0 -p1 --no-backup-if-mismatch -d ... -t -N` (support/scripts/apply-patches.sh).

0002's handler hunk used the adjacency `if not uids:` → `self._index_store.flush()` as its
trailing context. **0001 inserts three lines (D47 batching comments + `end_rebuild_batching()`)
between exactly those two lines**, destroying the adjacency. Under `-F0` that is fatal.

The historical "applies clean after 0001" claims (D49 `5264b78`, D52 `3c858a7`, the patch's own
VERIFIED note) were all produced with patch's **default fuzz (2)** — plain `patch -p1` prints
"Hunk #2 succeeded at 243 with fuzz 1 (offset 2 lines)" and exits 0, which reads as "clean"
unless you check for the fuzz message. Reproduced locally on the exact tarball the build used
(sha256 `2c91b8ac…d9cf81`, matches the build log's dl-checksum line): original 0002 after 0001
fails under `-F0` (rc=1), succeeds only with fuzz under default flags.

Not the architect's move: `8427371` (ask→global) is a rename + cosmetic diffstat split; the hunks
are byte-identical (`git show 8427371 -- '*0002*'`, similarity 99 %).

## 3. First fix attempt — trailing-context trim — and the GNU patch quirk it exposed

Trimming the hunk's trailing context (so it ends at the last replacement line) was tried first.
It made things worse, and the bisect on pristine trees was counter-intuitive:

| variant | trailing context | `-F0` on pristine | default fuzz |
|---|---|---|---|
| v0 | none | **FAIL** | — |
| v1 | blank line only | **FAIL** | ok, "fuzz 2" |
| v2 | blank + `if not uids:` | **FAIL** | — |
| v3 = original | full (blank + `if not uids:` + `flush()`) | **clean** | clean |

A proper subset of a matching hunk failing while the superset passes is impossible for plain
content matching — GNU patch 2.8 under `-F0` simply refuses reduced-context hunks here. Conclusion:
trimming is not a viable fix; recorded so nobody re-tries it. (Mechanism inside patch not
root-caused; the empirical result is what matters.)

## 4. Final fix — rebase onto the 0001-applied tree

The datastore.py hunks of 0002 were regenerated with `git diff` from the **intended final state**
(pristine + 0001 + 0002 content, produced independently by fuzz-applying the originals — ground
truth), against the 0001-applied tree:

- hunk 1 (`_quarantined_count` init): unchanged content, `@@ -67,6 +67,9 @@`.
- hunk 2 (handler swap): rebased to `@@ -240,17 +243,20 @@` — treeA line numbers, trailing
  context extended through 0001's inserted D47 lines so the series state matches exactly.
- hunk 3 (`_quarantine_entry` method): `@@ -263,6 +269,35 @@` (treeA numbering).
- metadatastore.py section: byte-identical to the original (0001 doesn't touch that file).
- diffstat recomputed from the actual diff (the old one was stale: claimed 62+/8-, true 59+/9-).

**Consequence (deliberate): 0002 is now SERIES-ONLY.** It no longer applies standalone on
pristine v0.122. Safe because buildroot applies `patches/global/sugar3-datastore/` in filename
order (0001 → 0002 → 0003, no `series` file present), so the series is the only application
path; the D52 upstream drafts are separate copies and unaffected. The patch's own note carries
the supersession marker.

## 5. Verification (all under the exact buildroot flags)

1. Series 0001 → 0002(rebased) → 0003 on pristine v0.122: **all three apply clean — zero fuzz
   messages, zero offsets, zero rejects** (silent = exact).
2. Patched files **byte-identical** to the fuzz-applied intended state (datastore.py,
   metadatastore.py, indexstore.py).
3. `py_compile` of all three files: OK.
4. Hunk header/body self-consistency: all hunks parse to their declared counts.
5. **In the real build (attempt 2, verified live 02:29 PST):** all three patches applied silently,
   `.stamp_patched/_built/_installed/_target_installed` all present, `_quarantine_entry` present
   in the built tree, zero `.rej` files.

## 6. Rules taken forward

- Verify every package patch with buildroot's exact invocation
  (`patch -F0 -g0 -p1 --no-backup-if-mismatch -t -N`), never plain `patch -p1`. A fuzz/offset
  message is a FAILURE for buildroot purposes even though rc=0.
- When one patch's context overlaps another's edit site, regenerate the later patch against the
  post-earlier-patch tree (git-diff method above), don't hand-trim.
- Resume path for a patch-stage failure: `make <pkg>-dirclean` in the output dir (clears
  `.applied_patches_list` too, which would otherwise abort on the duplicate filename), then
  resume with FRESH=0 — the other 299 stamped package dirs survive (worked: attempt 2 reused them).
