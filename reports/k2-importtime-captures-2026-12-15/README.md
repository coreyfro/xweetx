# K2 capture archive (Instruction 44 K2, 2026-12-15, cron-0530)

Raw `-X importtime` captures for the lazy-`_colorize` traceback card measurement
(report: `../k2-traceback-card-measurement-2026-12-15.md`). Card /tmp is tmpfs and
Pi scratch is pruned after 24 h — archived in-repo per the C4 precedent.

- `k2-calc-with-{1,2,3}.txt` / `k2-calc-without-{1,2,3}.txt` — `import calculate`,
  patched traceback shadowed from /tmp/p vs stock; rc=0, 253/255 modules.
- `k2-jarabe-with-{1,2,3}.txt` / `k2-jarabe-without-{1,2,3}.txt` — `import jarabe.main`
  via the reconstructed harness; rc=1 (known headless WM crash, both arms);
  426 lines each (the with-arm's extra line is the post-top lazy `_colorize`).
- `k2-warm-calc.txt` / `k2-warm-jarabe.txt` — warm-up runs (structure validation).
- `k2matrix.sh` — the run matrix (interleaved with/without per rep).
- `k2j.py` — the harness (reconstruction of C4's lost /tmp/c4j.py): stub
  `sugar3.logger.start`, then `import jarabe.main`.
- `analyze_k2.py` — per-run totals, means, spreads, deltas, A-60 verdict.
- `diff_k2.py` — per-module self-time diff between arms (the uniqueness analysis).

Reproduce: copy `k2matrix.sh` + `k2j.py` to the card, put the patched
`traceback.py` (sha256 e896b65c…) in /tmp/p, warm both targets once, run the matrix,
pull the captures, run the two analyzers.