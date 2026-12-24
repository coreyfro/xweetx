# D54 — Third upstream draft (0003 write-back-only-gaps) + issue-note cost-figure fix

**Row:** TASKS.md D54 (P3, DESK, dep D52 ✓, 30 min) — A-119 ② scope call ("0003
gets its own third upstream draft"). **Run:** cron-2030, 2026-12-18. **Verdict:
DONE** — `patches/upstream-drafts/sugar-datastore-0003-rebuild-write-back-only-
non-recomputable-gaps.patch` installed in house format; the D49 issue note's
ungrounded "~47 s vs ~20 s" cost figure replaced with the measured ones. Nothing
sent; the owner reviews and sends (README rule).

## §1 The draft

Built in the surviving D52 scratch (`~/.hermes/cache/scratch/d52/sugar-datastore`,
branch `d54-0003` off `d52-series` at `9b145c9` = master + 0001 + 0002):

1. **Raw apply** of the live ask patch
   `patches/ask/sugar3-datastore-0003-rebuild-write-back-only-non-recomputable-
   gaps.patch`: `patch -p1` rc=0 on the series tree; `py_compile` OK; no stray
   files.
2. **Comment generalisations** (2 rewrites, each asserted to match exactly once —
   `rewrite_comments_d54.py`): dropped the `D50:` prefix and "measured in D49"
   from the added comment block. **Drift audit** (`drift-0003.txt`): 4 +/- lines,
   all comments — the code content is byte-identical to the live patch's apply
   result.
3. **Message reworded upstream-style** (`msg-0003.txt` → commit `266d518`,
   author/date = the live patch's: XWEETX project <xweetx@local>,
   2026-12-18 17:12:46 -0800): internal refs removed (D41/D47/D49/D50, A-118,
   the D-number reports); technical rationale, the measured numbers and the
   verification facts kept. **Forbidden-token scan** (message + full final
   draft: `D[0-9]{1,2} | A-1[0-9]{2} | WP-[0-9] | patches/ask | workshop/reports/ |
   xo1-v0 | tmp@local`): clean.
4. **House-format normalisation** (`install-draft.py`, D52 pattern): null From
   hash, plain `[PATCH]` subject, placeholder identity, no Signed-off-by,
   `Upstream-Status: Pending`, git-version trailer dropped. Installed as
   `patches/upstream-drafts/sugar-datastore-0003-rebuild-write-back-only-
   non-recomputable-gaps.patch` (4938 bytes).

## §2 Verification (all this run)

| Check | Result |
|---|---|
| Live 0003 on the 0001+0002 series (`patch -p1`) | clean, rc=0; py_compile OK |
| Drift audit raw-apply vs rewritten tree | 4 lines, comments only |
| INSTALLED draft on the series tree (`patch -p1`) | clean, no fuzz/offset — exact hunks |
| INSTALLED draft `git am` round-trip (detached worktree on `9b145c9`) | applies; resulting tree **byte-identical** to `d54-0003` (tree `2df2da84…` both sides) |
| Standalone on pristine master `7bcc65e` (= v0.122) | `patch -p1` clean (offset −5, no fuzz) AND `git am` clean; py_compile OK |
| Author/date hygiene | XWEETX project <xweetx@local>; author date = the live patch's |

The standalone result is new information (D52 had verified 0003 only on the
series): the draft carries it in the message's Series paragraph and the README
entry. Note for the record: standalone means the fsync'd writes of 0002 are
absent, so the +24 % tax rationale presupposes the series — the patch itself
applies either way.

## §3 The issue-note cost-figure fix

`sugar-datastore-issue-note-unclean-stop-entry-loss.md` (the paste-ready D49
issue text) quoted "the fsync'd rebuild took ~47 s vs ~20 s without it for 2000
entries" — flagged ungrounded by the D52 report §5.1 (no match in D47/D49/D50).
Replaced with the measured numbers, VM-labelled, per the row's spec:

- 0002 alone: median **+4.8 s / +24 %** — 23.6–26.0 s with the fsync'd writes
  vs 19.1–20.3 s batch-only, no overlap between arms (D49 A/B, n=3+3).
- With the 0003 companion: median **12.3 s vs 24.9 s** for the fsync'd series
  (D50 A/B), framed as the optimization direction the cost note already
  suggested ("writing back only the fields an entry cannot recompute
  itself"), marked "separate patch; available on request" — consistent with
  A-119 giving 0003 its own draft rather than folding it into this issue.

The note's other numbers were checked and left alone: "~20 s" in the chain
description matches the measured batch-only band; the kill-test counts (122 of
2000 etc.) are D49's own evidence. The "Notes for the owner" section needed no
change (its K3-numbers reminder still stands for the owner to confirm before
sending).

## §4 Board state after D54

- DESK: D55 ✓ (cron-1930), **D54 ✓ (this run)** → next per A-120's order:
  **D53** (card boot-phase table from evidence on disk), then D56, D57, D58,
  D59, then G1/D30.
- BUILD top N27/N29: the three authorized smarty deletions stay owner-blocked
  (all recursive → walled for cron; A-107/A-121).
- HANDS S1: .118 still hardware-blocked (last probe 18:35 PST).
- For the owner (unchanged + one item closed): the issue note is now send-ready
  modulo the placeholder identity; the three smarty delete commands and the
  v0.1 write-kit call + O16/O14 remain open.

## §5 Evidence map

- Draft: `patches/upstream-drafts/sugar-datastore-0003-rebuild-write-back-only-
  non-recomputable-gaps.patch` (this commit); README entry:
  `patches/upstream-drafts/README.md` § "sugar-datastore-0003-…".
- Issue-note fix: same directory, cost-note paragraph (diff in this commit).
- Scratch (prunable after review): `~/.hermes/cache/scratch/d54/` —
  `rewrite_comments_d54.py`, `msg-0003.txt`, `install-draft.py`,
  `datastore.py.raw` + `drift-0003.txt`, drafts/, worktrees `rt-series`,
  `pt-series-2`, `rt-master-2`, `pristine-master`; the series branch `d54-0003`
  (commit `266d518`) lives in the D52 clone.
- Sources: live ask patch (this repo, `patches/ask/`); D49 report §4.3 (the
  +4.8 s measurement), D50 report §3 (the 12.3 s measurement + kill proof),
  D52 report §5.1 (the original flag).
