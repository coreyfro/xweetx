# C4 — Launch cost broken down (v0.1 card): importtime for Calculate + the shell

**Date:** 2026-12-13 · **Run:** cron-1200 (analysis) of captures taken by cron-1030 · **Instruction:** 43 C4 · **Budget:** 1 h
**Card:** .152, bootid `d4950eea-605d-4a6e-b551-49d288c41f5b` — recorded in the xo-lock info at
capture time and re-read after (`xo-lock show`): **identical, so the results stand** per the xo-lock rule.
Capture window: Dec 13 19:17–19:22 UTC (11:17–11:22 PST). Measurement only — nothing on the card changed.

## Result

| Target | Runs | Modules | Import total (run 1 / run 2) | Spread |
|---|---|---|---|---|
| Calculate activity (`import calculate`) | 2 valid | 261 (identical set) | **14.88 s / 13.84 s** | 7.0% |
| Shell (`import jarabe.main`) | 2 valid (+1 discarded) | 432 (identical set) | **20.18 s / 21.05 s** | 4.2% |

Shell import ≈ 1.4× the Calculate activity import. Both totals are pure Python/GI
import time on the Geode LX; they exclude Sugar's own process launch, X connection and window mapping
(C3 measured ~14–15 s wall to mapped window for TB/Maze — consistent with these numbers).

## Method + validity

- Harness (shell): `/tmp/c4j.py` on the card (found, 3 lines): stubs `sugar3.logger.start`, then
  `import jarabe.main` under `python3 -X importtime`. Run **headless** (no DISPLAY): the full import
  tree completes (432 modules, the top-level `jarabe.main` line present in both runs), then
  module-level `main()` crashes in `_start_window_manager()` (`Wnck.Screen.get_default()` → None →
  AttributeError; libwnck/metacity warnings in the captures). **Consequence:** imports `main()` would
  do only *after* the window-manager step are not in the capture — verified against
  `jarabe/main.py` 0.122 (smarty pristine tree): after `_start_window_manager()` come
  `setup_timezone/fonts/theme/proxy`, `from jarabe.model import keyboard` (Xkl), brightness, and the
  intro/desktop branches. `jarabe.model.keyboard` is indeed absent from the captures. So the shell
  numbers are a **lower bound** on total launch-time imports; the eager tree (what dominates) is whole.
- Harness (Calculate): inline invocation by cron-1030; no script survived on the card. The captures
  verify complete by structure: 261 lines each, clean top-level terminal line (`calculate`, indent 0),
  no stderr noise, **identical module sets across both runs** (246 distinct packages + repeats).
- Discarded: `c4-jarabe.txt` (84 lines, ends mid-tree at `sugar3.logger` — failed first attempt) and
  `c4-jarabe-out.txt` (0 bytes). `c4-calc2`/`c4-jarabe3` are genuine second runs (same line counts,
  different hashes, timings differ run-to-run as expected).
- Raw captures: archived in-repo at `workshop/reports/c4-importtime-captures-2026-12-13/` (card /tmp may
  not survive a reboot; Pi scratch copies pruned after 24 h). Parsers `analyze.py` / `tables.py` /
  `tree.py` archived alongside — tables and the nesting claims reproducible with stdlib python3.

## Calculate — top 20 by cumulative

Run 1 (14.88 s total) · Run 2 (13.84 s total)

| # | package | cumulative (s) | self (s) |
|---|---|---|---|
| 1 | `calculate` | 14.884 | 0.067 |
| 2 | `gi.repository.Gtk` | 5.110 | 4.644 |
| 3 | `layout` | 2.988 | 0.041 |
| 4 | `shareable_activity` | 2.920 | 0.038 |
| 5 | `sugar3.activity.activity` | 2.609 | 0.225 |
| 6 | `logging` | 2.348 | 0.182 |
| 7 | `toolbars` | 1.898 | 0.189 |
| 8 | `traceback` | 1.603 | 0.063 |
| 9 | `_colorize` | 1.261 | 0.574 |
| 10 | `sugar3.graphics.window` | 0.905 | 0.172 |
| 11 | `sugar3.profile` | 0.763 | 0.054 |
| 12 | `sugar3.graphics.icon` | 0.719 | 0.706 |
| 13 | `dataclasses` | 0.687 | 0.054 |
| 14 | `sugar3.graphics.palette` | 0.608 | 0.189 |
| 15 | `inspect` | 0.574 | 0.193 |
| 16 | `sugar3.bundle.activitybundle` | 0.574 | 0.018 |
| 17 | `sugar3.bundle.bundle` | 0.523 | 0.024 |
| 18 | `sugar3.activity.widgets` | 0.518 | 0.116 |
| 19 | `re` | 0.467 | 0.051 |
| 20 | `sugar3.util` | 0.401 | 0.033 |

Run 2:

| # | package | cumulative (s) | self (s) |
|---|---|---|---|
| 1 | `calculate` | 13.841 | 0.067 |
| 2 | `gi.repository.Gtk` | 4.977 | 4.517 |
| 3 | `shareable_activity` | 2.913 | 0.041 |
| 4 | `sugar3.activity.activity` | 2.620 | 0.211 |
| 5 | `logging` | 2.300 | 0.166 |
| 6 | `layout` | 2.194 | 0.021 |
| 7 | `traceback` | 1.580 | 0.063 |
| 8 | `toolbars` | 1.388 | 0.120 |
| 9 | `_colorize` | 1.242 | 0.576 |
| 10 | `sugar3.graphics.window` | 0.956 | 0.235 |
| 11 | `sugar3.profile` | 0.740 | 0.024 |
| 12 | `sugar3.graphics.icon` | 0.706 | 0.693 |
| 13 | `dataclasses` | 0.666 | 0.039 |
| 14 | `sugar3.graphics.palette` | 0.606 | 0.194 |
| 15 | `sugar3.bundle.activitybundle` | 0.571 | 0.018 |
| 16 | `inspect` | 0.569 | 0.199 |
| 17 | `sugar3.bundle.bundle` | 0.512 | 0.016 |
| 18 | `re` | 0.451 | 0.051 |
| 19 | `sugar3.util` | 0.397 | 0.019 |
| 20 | `sugar3.activity.widgets` | 0.397 | 0.102 |

### Calculate — top 15 by self (run 1)

| # | package | self (s) | cumulative (s) |
|---|---|---|---|
| 1 | `gi.repository.Gtk` | 4.644 | 5.110 |
| 2 | `sugar3.graphics.icon` | 0.706 | 0.719 |
| 3 | `_colorize` | 0.574 | 1.261 |
| 4 | `sugar3.graphics.toolbarbox` | 0.387 | 0.387 |
| 5 | `sugar3.graphics.toggletoolbutton` | 0.361 | 0.361 |
| 6 | `sugar3.graphics.palettewindow` | 0.358 | 0.374 |
| 7 | `sugar3.graphics.toolbutton` | 0.353 | 0.353 |
| 8 | `sugar3.graphics.menuitem` | 0.266 | 0.266 |
| 9 | `sugar3.graphics.radiotoolbutton` | 0.249 | 0.249 |
| 10 | `configparser` | 0.244 | 0.244 |
| 11 | `sugar3.graphics.alert` | 0.236 | 0.236 |
| 12 | `sugar3.activity.activity` | 0.225 | 2.609 |
| 13 | `inspect` | 0.193 | 0.574 |
| 14 | `toolbars` | 0.189 | 1.898 |
| 15 | `sugar3.graphics.palette` | 0.189 | 0.608 |

## Shell (jarabe) — top 20 by cumulative

Run 1 (20.18 s total) · Run 2 (21.05 s total) — headless lower bounds, see Method

| # | package | cumulative (s) | self (s) |
|---|---|---|---|
| 1 | `jarabe.main` | 20.178 | 0.309 |
| 2 | `jarabe.view.keyhandler` | 8.400 | 0.102 |
| 3 | `jarabe.journal.journalactivity` | 7.763 | 0.071 |
| 4 | `jarabe.journal.journaltoolbox` | 3.071 | 0.239 |
| 5 | `gi.repository.Gtk` | 2.894 | 2.864 |
| 6 | `sugar3.logger` | 2.438 | 0.009 |
| 7 | `logging` | 2.213 | 0.166 |
| 8 | `jarabe.desktop.homewindow` | 2.132 | 0.027 |
| 9 | `gi.repository.Gio` | 2.039 | 1.759 |
| 10 | `jarabe.journal.volumestoolbar` | 1.777 | 0.060 |
| 11 | `traceback` | 1.588 | 0.051 |
| 12 | `jarabe.model.session` | 1.389 | 0.025 |
| 13 | `jarabe.model.shell` | 1.321 | 0.069 |
| 14 | `_colorize` | 1.243 | 0.570 |
| 15 | `jarabe.frame` | 1.143 | 0.011 |
| 16 | `jarabe.frame.frame` | 1.131 | 0.034 |
| 17 | `jarabe.journal.projectview` | 1.050 | 0.026 |
| 18 | `jarabe.desktop.meshbox` | 1.043 | 0.055 |
| 19 | `sugar3.graphics.alert` | 0.979 | 0.240 |
| 20 | `jarabe.desktop.homebox` | 0.970 | 0.024 |

Run 2:

| # | package | cumulative (s) | self (s) |
|---|---|---|---|
| 1 | `jarabe.main` | 21.053 | 0.313 |
| 2 | `jarabe.view.keyhandler` | 8.772 | 0.104 |
| 3 | `jarabe.journal.journalactivity` | 8.124 | 0.073 |
| 4 | `jarabe.journal.journaltoolbox` | 3.225 | 0.254 |
| 5 | `gi.repository.Gtk` | 2.980 | 2.943 |
| 6 | `sugar3.logger` | 2.545 | 0.016 |
| 7 | `logging` | 2.306 | 0.178 |
| 8 | `jarabe.desktop.homewindow` | 2.239 | 0.028 |
| 9 | `gi.repository.Gio` | 2.152 | 1.850 |
| 10 | `jarabe.journal.volumestoolbar` | 1.821 | 0.069 |
| 11 | `traceback` | 1.651 | 0.059 |
| 12 | `jarabe.model.session` | 1.433 | 0.025 |
| 13 | `jarabe.model.shell` | 1.364 | 0.070 |
| 14 | `_colorize` | 1.284 | 0.584 |
| 15 | `jarabe.frame` | 1.216 | 0.011 |
| 16 | `jarabe.frame.frame` | 1.204 | 0.035 |
| 17 | `jarabe.desktop.meshbox` | 1.110 | 0.056 |
| 18 | `jarabe.journal.projectview` | 1.102 | 0.019 |
| 19 | `sugar3.graphics.alert` | 1.035 | 0.240 |
| 20 | `jarabe.desktop.homebox` | 1.000 | 0.017 |

### Shell — top 15 by self (run 1)

| # | package | self (s) | cumulative (s) |
|---|---|---|---|
| 1 | `gi.repository.Gtk` | 2.864 | 2.894 |
| 2 | `gi.repository.Gio` | 1.759 | 2.039 |
| 3 | `sugar3.graphics.icon` | 0.665 | 0.678 |
| 4 | `_colorize` | 0.570 | 1.243 |
| 5 | `sugar3.graphics.tray` | 0.455 | 0.455 |
| 6 | `jarabe.journal.listmodel` | 0.366 | 0.366 |
| 7 | `jarabe.desktop.snowflakelayout` | 0.363 | 0.363 |
| 8 | `xapian._xapian` | 0.336 | 0.464 |
| 9 | `sugar3.graphics.palettewindow` | 0.325 | 0.354 |
| 10 | `jarabe.main` | 0.309 | 20.178 |
| 11 | `xapian` | 0.295 | 0.759 |
| 12 | `jarabe.journal.iconmodel` | 0.291 | 0.291 |
| 13 | `sugar3.graphics.alert` | 0.240 | 0.979 |
| 14 | `jarabe.journal.journaltoolbox` | 0.239 | 3.071 |
| 15 | `sugar3.graphics.toolbarbox` | 0.239 | 0.440 |

## What the numbers say (measurement, not prescription — WP-19 fuel)

- **GTK is the single biggest line item in both targets**: self 4.64 s of
  Calculate's 14.9 s (~31%), 2.86 s of the shell's
  20.2 s. Everything else is sugar3/jarabe Python on top of it.
- **The shell eagerly imports the whole Journal stack** before the home view exists:
  `journalactivity` cumulative 7.76/8.12 s = **38–39% of the shell's total import time**, with
  `journaltoolbox` (3.1/3.2 s), `volumestoolbar` (~1.8 s), `projectview` (~1.1 s), the list/icon
  views+models and the xapian bindings nested under it. Tree reconstruction (postorder; `tree.py`
  in the captures archive) proves all 20 `jarabe.journal.*` modules nest under
  `jarabe.view.keyhandler` — their tightest common container at cumulative 8.40/8.77 s = 42% of
  the total — while keyhandler's own self time is just 0.10 s: the cost is the stack it pulls in.
- **The logging stack costs the shell ~2.4 s** (`sugar3.logger` cumulative, almost all `logging` +
  `traceback` + `_colorize` self time) — 12% of launch for log plumbing.
- **Calculate's own modules swing with run-to-run noise**: `layout` 2.99→2.19 s, `toolbars` 1.90→1.39 s
  between the two runs (the 7% total spread is mostly those); the
  sugar3.graphics widget self-times (icon 0.71/0.67, toolbarbox, toolbutton…) are stable-ish.
- Gio self 1.76 s in the shell capture; Calculate's tree
  does not even load `gi.repository.Gio` (only `GioUnix`, self 0.03 s) — a GI load-path difference
  worth a look in WP-19.

## Status lines

- C4: **DONE** (measurement; 2 valid runs per target, bootid-verified, top-20 tables above).
  **A-36 scope note:** these are the **v0.1 card baseline** numbers (measured before the owner's
  mid-day swap of .152 to the v0.2 fold card). Per A-36, C4 re-runs on v0.2 after C7 — the
  v0.1→v0.2 delta comes free from comparing the two reports.
- Card left as found: Sugar session was already down at analysis time (chroot not mounted, 0
  processes); the analysis lock was released cleanly at 12:21 PST, before the owner's swap.
