# Reports

Dated evidence from the real XOs and from test runs: what was run, what it printed, what we concluded. Newest work
is from December 2026; the November reports are in [`../docs/history/`](../history/).

| Kind | Files |
|---|---|
| Agent status (the mailbox, rule 11) | `HERMES-STATUS.md`: what the build agent is doing now |
| Kernel A/B runs | `kernel-ab-xo1-<time>.md` (comparison table) + `kernel-ab-raw/<run>/` (per-kernel results, diagnostics, dmesg) |
| Benchmarks against the stock OS | `bench-xo1-2026-12-06.md`, `geode-and-home-view-2026-12-06.md` |
| Sugar on the XO-1 | `sugar-first-session-*.md`, `sugar-home-view-*.md`, screenshots `sugar-*.png` |
| Hardware incidents | `apple-adapter-hang-2026-12-06.md` (USB adapter hangs; cause: a loose battery) |
| Raw logs | `workshop/logs/` (serial and check-suite captures) |

Highlights:
- `kernel-ab-xo1-20261206T0112Z.md`: the fix for the Pegasus USB Ethernet regression, verified on three kernels.
- `bench-xo1-2026-12-06.md`: first numbers against the stock OLPC OS (Sugar idle ~58 MB vs ~123 MB).
