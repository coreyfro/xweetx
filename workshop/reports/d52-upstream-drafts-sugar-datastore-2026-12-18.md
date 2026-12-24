# D52 — Upstream drafts for the sugar-datastore patches (0001 batching + 0002 atomic writes/quarantine)

**Row:** TASKS.md D52 (P3, DESK, dep D50 ✓, 1 h) — A-118 ⑤. **Run:** cron-1800,
2026-12-18. **Verdict: DONE** — two drafts in `patches/upstream-drafts/`, rebased on
sugar-datastore master; the survey answer is that master has not moved since our
v0.122 pin. Nothing sent; the owner reviews and sends (README rule).

## §1 Master survey — what changed upstream since 0.122: nothing

Fresh clone of sugarlabs/sugar-datastore (2026-12-18 ~18:05 PST, on the Pi):

- master HEAD = `7bcc65e` "Release 0.122" (2026-10-22) — **the `v0.122` tag itself**
  (`git tag --points-at HEAD` → v0.122; `git log v0.122..master` → empty). Our build
  pin (`package/sugar3-datastore.mk`, v0.122 tarball sha256 `2c91b8ac…d9cf81`) and
  upstream master are the same commit, so the rebase is content-neutral: both
  patches apply to master with zero semantic drift.
- Last substantive commit before the release: `7aa97e7` "Use Xapian commit method
  instead of flush" (2026-06-24) — already inside our baseline. Relevant context:
  our D47 batching sits directly on that flush→commit transition.
- Non-master branches: `journal-reflection-index` (tip `6671bd2`, 2026-08-17),
  `ship-2` (`6290d9b`, 2007). Lightly maintained — consistent with the issue
  note's expectation.

## §2 The drafts

Installed under `patches/upstream-drafts/` (house format: null From hash, plain
`[PATCH]` subject, placeholder identity `XWEETX project <xweetx@local>` for the
owner to replace, no Signed-off-by, `Upstream-Status: Pending` trailer):

1. `sugar-datastore-0001-batch-the-index-rebuild-commits-every-50-entries.patch`
2. `sugar-datastore-0002-atomic-metadata-writes-and-quarantine-corrupt-entries.patch`

Series order: 0001 first, then 0002 (the handler hunk shares the "if not uids:"
context). 0002 also applies clean standalone on pristine v0.122/master — re-verified
this run (§3).

Rewrites (D34 precedent — keep the live diff, reword the message, generalise
comments):

- **Messages** reworded upstream-style: internal refs (WP-19, D43/D47/D49,
  A-115/A-117, patches/ask, workshop/reports/*, xo1-v02chat, R1) removed; technical
  rationale, measurements and verification facts kept. Forbidden-token scan on the
  final series diff (`D4x | A-1xx | WP-x | patches/ask | workshop/reports/ | xo1-v02 |
  tmp@local`): clean.
- **Inline comments**: 8 rewrites in 0001 + 7 in 0002 (codename prefixes dropped,
  e.g. `# D47 trial (patches/ask): …` → `# …`, `(D47 kill test: …)` → `(kill
  test: …)`). Each rewrite asserted to match exactly once; the drift audit (diff
  between the raw live-patch apply and the rewritten tree) shows comment lines
  only (20 + 18 +/- lines, all comments/docstrings).
- Code content byte-identical to the live ask patches' apply result (tree-
  equivalence check against the first-pass verified tree: only difference =
  removal of a stray `datastore.py.orig` the fuzz apply had left — §5.3).

## §3 Verification (all this run)

| Check | Result |
|---|---|
| 0001 on master (`patch -p1`) | clean, rc=0 |
| 0002 after 0001 (`patch -p1`) | clean — hunk 2 at fuzz 1 (offset 2), hunk 3 offset 5 (shared context, as the live patch's own header documents); the draft regenerates exact hunks from the tree, so `git am` users get no fuzz |
| 0002 standalone on pristine master | clean + py_compile OK |
| 0003 (D50, appendix test) on the 0001+0002 series | dry-run + real apply clean, py_compile OK (not committed — §4) |
| py_compile | indexstore.py, datastore.py, metadatastore.py: OK (python3 on the Pi) |
| `git am` round-trip of the INSTALLED copies (detached worktree on master) | both apply; resulting tree byte-identical to the build tree; authors/dates preserved |
| Author/date hygiene | XWEETX project <xweetx@local>; author dates = the live patches' (2026-12-18 10:20 / 13:30 -0800) |

## §4 The 0003 question (flagged, not decided — architect's call)

D50 report §5 flagged whether D50's patch 0003 (write back only non-recomputable
gaps) joins these drafts as a third one or folds into the D49 issue text. Not
decided here; the board scopes D52 as "the two datastore patches". Readiness: 0003
applies clean on top of the rebased series (dry-run + real + py_compile, §3), so if
the architect adopts it, the third draft is one step away (message rewrite on the
same pattern). It touches the same `datastore.py` fill/write-back region 0002
touches — the fold-into-the-issue-text variant is the one where upstream sees a
single write-path argument.

## §5 Findings for the owner (before sending anything)

1. **Issue-note cost figure needs correcting.** The paste-ready D49 issue text
   (`sugar-datastore-issue-note-unclean-stop-entry-loss.md`) quotes "the fsync'd
   rebuild took ~47 s vs ~20 s without it for 2000 entries". That figure is not
   grounded in any report (searched D47/D49/D50 — no match). The measured numbers:
   the fsync'd writes cost a median **+4.8 s (+24 %)** — 19.1–20.3 s batch-only vs
   23.6–26.0 s series (D49 A/B, n=3+3) — and with D50's 0003 in the picture the
   natural rebuild is 12.3 s median vs 24.9 s for the series (D50 A/B). Suggest
   correcting the sentence before sending (or dropping it — the issue stands
   without a cost claim).
2. **Live ask patch 0001 has a cosmetic formatting defect** (drafts unaffected):
   its diffstat is glued to the first diff header with no newline between
   (`…3 deletions(-)--- a/src/carquinyol/indexstore.py`, line 67). `patch -p1`
   tolerates it (verified rc=0 this run); `git am` would not. The drafts were
   regenerated from the applied tree via `git format-patch`, so they are clean; the
   live ask patch is left as-is (build artifact; D47's verification used `patch
   -p1`, which works). Noted for whoever next touches the ask set.
3. **Process note (self-audit caught it):** the first build pass committed with a
   temporary author (amend kept it) and carried a stray `datastore.py.orig` created
   by patch's fuzz apply (`git add -A`); the git-am round-trip worktree also had
   `master` checked out and advanced it. All three caught by the pass's own audits
   and fixed by a clean rebuild (explicit staging, explicit author, detached
   worktrees only); the rebuilt tree is byte-identical to the first-pass verified
   tree apart from the `.orig` removal, and master was reset to the v0.122 anchor.

## §6 Evidence map

- Drafts: `patches/upstream-drafts/sugar-datastore-000{1,2}-….patch` (this commit);
  README entry: `patches/upstream-drafts/README.md` § "Upstream drafts for
  sugar-datastore 0001+0002".
- Clone + build: `~/.hermes/cache/scratch/d52/sugar-datastore`, branch `d52-series`
  (commits `5c57ed1` 0001, `9b145c9` 0002, on master `7bcc65e` = v0.122); scripts
  `build-d52.sh`, `fix-d52.sh`, `rewrite_comments.py`, `install-drafts.py`; drift
  audits `drift-0001.txt`, `drift-0002.txt`; round-trip worktrees verified TREES
  IDENTICAL then removed. Scratch prunable after review.
- Live sources: `patches/ask/sugar3-datastore-000{1,2,3}-….patch`; reports D47
  (`workshop/reports/d47-rebuild-batching-ab-vm-2026-12-18.md`), D49
  (`workshop/reports/d49-data-loss-fix-vm-2026-12-18.md`), D50
  (`workshop/reports/d50-writeback-nonrecomputable-gaps-vm-2026-12-18.md` §5).