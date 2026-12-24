# K2 — lazy-`_colorize` traceback patch: card measurement (A-60 drop rule)

**Date:** 2026-12-15 · **Run:** cron-0530 · **Instruction:** 44 K2 (decision rule per A-59/A-60: under 0.5 s saved per process = drop the patch) · **Budget:** 1 h (used ~35 min)
**Card:** .152, bootid `4e6f3cfb-592c-4b22-b06e-91c47f400e9a` — recorded at lock take and re-read after the captures: **identical, results stand**. Lock held by `systems: cron 0530 K2 importtime` (taken ~05:34, released ~05:42, verified free). Card state during runs: release 618, Xorg+Sugar up (background load noted, identical for both arms). Python 3.14.5 (verified on card). Measurement only — nothing on the card changed.

## Result: DROP the patch (A-60 rule)

| Target | Runs | Import total `with` (µs, top-level cum) | mean | `without` | mean | **Delta (without − with)** | Verdict |
|---|---|---|---|---|---|---|---|
| Calculate (`import calculate`) | 3 + 3 | 7,309,293 / 6,728,858 / 6,788,739 | 6.942 s | 7,036,235 / 7,156,887 / 7,046,603 | 7.080 s | **+0.138 s** | < 0.5 s → drop |
| `jarabe.main` (headless harness) | 3 + 3 | 10,527,006 / 10,542,940 / 10,321,291 | 10.464 s | 10,423,850 / 10,428,906 / 10,514,742 | 10.456 s | **−0.008 s** | < 0.5 s → drop |

Most generous reading for Calculate: the `with` arm's run 1 (+0.55 s over its runs 2–3, first matrix run after the warm-up gap) is an outlier; excluding it, the delta is **+0.32 s** — still under the 0.5 s threshold. Self-sum cross-check agrees (calc +0.137 s; jarabe −0.227 s, i.e. the `with` arm's total is *higher* because the lazy `_colorize` firing at crash-print costs more self-time than the early import did).

**The patch is removed from the build path**: `patches/global/python3/0014-traceback-import-_colorize-lazily.patch` → `patches/upstream-drafts/rejected/` (reason in REJECTED.md). It was output-identical (A-59 T3) and is neutral-to-slightly-positive here; it simply never reaches the 0.5 s bar on hardware.

## Why the saving is ~0.3 s, not the ~1.26 s C4 predicted

C4 (Dec 13) cited "traceback 1.60 s cumulative of which `_colorize` 1.26 s per process". That counted the `_colorize` **subtree** as the saving. The run-2 pair diff (`diff_k2.py`, archived) shows most of that subtree is **not unique to the traceback path**:

- Calculate, `without` arm: positions 69–71 import `inspect` (self 291 ms), `dataclasses` (347 ms cum), `_colorize` (636 ms cum) under `traceback`.
- Calculate, `with` arm: `inspect` is imported **later anyway** by the app's own tree (the ast/annotationlib → dis → inspect → decorator window, visible in the jarabe pair at positions 68–77). Only `_colorize` (self ~285–289 ms) and `dataclasses` (self ~25 ms) are unique to the stock path → **unique structural saving ≈ 0.31 s**.
- jarabe: module sets are **identical** in both arms (426 lines each; the `with` arm's extra line is the post-top lazy firing). The ~0.31 s structural difference is below this card's import-order noise: per-module self-times jitter ±0.2–0.6 s between arms purely from traversal order (run-2 examples, with−without: `swig_runtime_data4` −58 ms, `sugar3.activity.activityfactory` −22 ms, `xapian` +59 ms, `gi.repository.SugarExt` +33 ms).

The lazy mechanism itself works exactly as drafted on hardware: in the `with` arm `_colorize` appears **after** the top-level line (position 431/440, ~0.52–0.54 s cum) — it fires only when the headless harness's crash traceback prints, never during the eager tree. In a healthy process (no crash) it would never be imported at all; the measured deltas above already include the crash-print firing for `jarabe`, so they are the conservative number.

## Method (and the warm-up trap it caught)

- Patched `traceback.py` (sha256 `e896b65c…`, 70,205 B, from smarty `~/scratch/py314-traceback/patched/`, verified on card) shadowed from `/tmp/p` (tmpfs) on `PYTHONPATH` — the image ships sourceless `traceback.pyc`, so a `.py` on an earlier path shadows it (A-59's mechanism, re-verified: sanity run A shows zero `_colorize` lines).
- **Trap caught by the sanity battery:** the *first* shadowed run interprets the 70 KB source (cum 1.25 s vs stock precompiled 1.07 s — slower, masking the patch). The instruction's warm-up requirement is load-bearing: `/tmp/p/__pycache__/traceback.cpython-314.pyc` existed before any counted run. All 12 counted runs used cached pycs.
- Harness: C4's `/tmp/c4j.py` did not survive the card reboots; reconstructed as `/tmp/k2j.py` (stub `sugar3.logger.start`, then `import jarabe.main`, headless). Signature matches C4: full tree then the known `AttributeError` in `_start_window_manager` (rc=1, both arms, all runs). One warm-up run per target before the matrix (also validates structure).
- Matrix: interleaved per rep (calc-with, calc-without, jarabe-with, jarabe-without × 3) to cancel drift; load average 0.07 → 0.94 during the run (the runs themselves), Sugar idle in background.
- Absolute totals today (~7.1 s calc / ~10.5 s jarabe) are ~2× faster than C4's Dec-13 captures (~14.9 s / ~19.7 s est; module counts also 5–6 lower: 255/426 vs 261/432). Cause not chased (page-cache warmth after the K5 session's repeated runs and/or card state since); **both arms see identical conditions, so the deltas stand** — but do not compare today's absolutes to C4's tables.
- Raw captures + parsers archived in-repo: `workshop/reports/k2-importtime-captures-2026-12-15/` (card /tmp is tmpfs; Pi scratch pruned after 24 h — same precedent as C4).

## N8 and 0014 (superseded: attempt 2 builds without it)

`0014` was committed 2026-12-14 13:14 (144a370) as **in-tree wiring** under `patches/global/python3/` — BR2_GLOBAL_PATCH_DIR applies it to python3 in *any* subsequent build from a tree carrying it. A-59's "nothing added to any build" meant no build was launched with it then, but the N8 attempt-1 build (launched 05:05 from the synced mirror, which carries 144a370) **did include it**. Per the drop rule it is now removed from the tree. **N8 attempt 2 was relaunched anyway (06:10 PST, cron-0530) — not because of this patch**: attempt 1's kernel was found to be missing the hgpk fix entirely (694ddf1 wired `patches/linux-xo1-6` into board/xo1/board.fragment, but `configs/*_defconfig` are generated by scripts/mkdefconfig.sh and had never been regenerated; full story in workshop/reports/HERMES-STATUS.md + the TASKS.md N8 row). The relaunched candidate builds from the tree WITHOUT 0014, so it ships without it; the patch is output-identical and harmless (A-59 T3), and the owner write line stays `43701aae` until an O5 smoke test regardless.

## Card final state

Lock released (verified `lock: free`), bootid unchanged `4e6f3cfb`, Xorg+Sugar up as found. tmpfs leftovers (rm blocked under cron policy; vanish on reboot, ~300 KB): `/tmp/p/` (patched traceback + pycache), `/tmp/k2j.py`, `/tmp/k2matrix.sh`, `/tmp/k2-*.txt` (14 captures incl. warm-ups).

## For the architect

Nothing requiring a decision — Instruction 44 K2 pre-committed the rule and it was applied as written. Two FYI items: (1) the N8/0014 note above (attempt 2 builds without it); (2) C4's 1.26 s `_colorize` figure overstates any future traceback-path work because `inspect`/`dataclasses` are shared with the app tree — worth remembering before any P2-class import work proposes bigger traceback wins.

## For the owner

Nothing actionable. (The standing lines stand: N2 candidate `7b31ad27…` optional O5 smoke-test write; `43701aae` + `06491f01` write lines; N3 candidate `fe19ad9d…` CANDIDATE-only.)