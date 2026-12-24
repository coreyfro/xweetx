# D59 — cProfile jarabe: session exec → first window, function level (VM)

**Date:** 2026-12-21 (cron-2230 run) · **Lane:** DESK, report-only · **Row:** TASKS.md D59 (A-120)
**Method family:** D42 (A-113, importtime split) → D59 (this: function-level cProfile on the same D40-seeded VM boot).
**All numbers are VM numbers** (qemu TCG, 256 MB, test kernel 6.18.66-olpcmodern from `qemu-d35-src`, same harness family as D42–D46). Card numbers need a K row.

---

## 1. The question

D42 split the ~7.3 s from session-exec to first window into **imports 5.48 s (74 %)** + **1.93 s "jarabe body + C-level GTK init"**, but only at module granularity. This row asks what the *functions* are inside that window, on a D40-seeded VM boot, under the A-114 lesson: **name only costs a change could actually remove** — cumulative time alone overstates what deferring a root saves; the ceiling is the self time of the work that would disappear.

## 2. Method (harness)

Repo files (all sha-verified both ends before use):

- `tools/d59-pywrap` — PATH-shim python3 wrapper; wraps **only** `jarabe.main` invocations with the driver; every other python3 passes through unchanged (unlike D42's wrap-everything shim).
- `tools/d59-driver.py` — in-guest driver: enables cProfile **after** its own gi/Gtk bootstrap (so the profile contains jarabe's work, not the driver's); hooks the first `Gtk.Window` construction as the anchor and logs its class; disables cProfile at that instant; writes the dump ~1 s later via a GLib timeout; **the session keeps running** (D43 lesson: signal-based dumps produce nothing in this guest).
- `tools/d59-vxo-session` — session shim: D35 route-wait + `SESSION-EXEC` marker (anchor comparability), arms the wrapper (`/tmp/d59-bin`, mode 755 — guest umask is 077), `PYTHONUNBUFFERED=1`, then hands off to Sugar.
- `tools/d59-run.sh` — stage / inject / run phases. Stage builds the working copy `~/d59-vm` **from the proven D40-seeded reference** `~/vxo-d40/rootfs.img` via vxo.sh itself (one plain boot, `-snapshot` discards it; the source sha had drifted since the Dec-18 seed, so pointing `VXO_SRC` at the live `xo1-v02chat` image would have re-copied and lost the seed — decision recorded at the time). Inject writes the three harness files with mode + **byte round-trip** verification (N44 lesson: debugfs rc/stat can lie). Run waits for the dump file, settles 45 s on Home, screenshots, collects everything **before** stop.
- Analysis: `workshop/reports/d59-evidence/d59-parse.py` (top-N by cum/tottime + name-heuristic phase split), `d59-callers.py` (caller attribution), `d59-names.py` (targeted lookups).

**n = 2 boots, both clean** (runs `run-20261222T064912Z` and `run-20261222T065314Z` on smarty; evidence pulled to `workshop/reports/d59-evidence/` and `workshop/reports/d59-evidence/run2/`). Startup proved deterministic: **identical 2,224 unique entries, 220,750 primitive calls, and 314,696 B dump in both runs.** Zero tracebacks in either session log; both screenshots show the full Home view (frame bar + search entry + icon ring — vision-confirmed), no intro wizard (seed intact: `_check_profile` passes, 0.015 s), no dialog, no black screen.

### Wall-clock decomposition (run 1; guest uptime seconds)

```
SESSION-EXEC marker      7.36   (d35-mark; route-wait 1 s)
driver process start     7.56   (T0 = FIRSTWINDOW_uptime − FIRSTWINDOW_t)
PROFILE-START printed    8.95   → driver's own gi/Gtk bootstrap = 1.39 s, OUTSIDE the profile
FIRSTWINDOW (in-guest)  14.20   t=6.636  class=HomeWindow   ← anchor; cProfile disabled here
DUMPED                   15.56  t=7.996  314,696 B
WNEW burst (host-side D35 watcher) 14.74–14.76 (metacity + shell windows mapped)
```

Span SESSION-EXEC → FIRSTWINDOW = **6.84 s** (run 2: 6.74 s) — inside D42's unprofiled band (7.32/7.41 s), i.e. **cProfile's startup overhead here is negligible** (TCG + C-heavy startup dilutes per-call cost). The profile's Python time (tottime sum 5.252 / 5.148 s) equals PROFILE-START→FIRSTWINDOW exactly; the remaining ~1.6 s of the span is the sugar handover (0.20 s) + the driver's Gtk/Gio typelib bootstrap (1.39 s).

## 3. Results

### 3.1 Phase split — call-graph attribution (the honest split)

| phase | run 1 cum | run 2 cum | share |
|---|---|---|---|
| under `_find_and_load` (imports, incl. everything module bodies call) | **4.292 s** | **4.218 s** | 82 % |
| under `main()` (post-import runtime) | **0.958 s** | **0.929 s** | 18 % |

The parser's name-heuristic tottime split (import-class 0.64 s) *undercounts* imports: most import cost lives in C builtins called from module bodies (`__build_class__`, marshal, GI registration) whose names don't say "import". Both views are in the parse files; the call-graph split above is the one to use.

Reconciliation with D42: their 5.48 s imports ≈ our 4.29 s under `_find_and_load` **+ ~1.2–1.4 s of Gtk/Gio typelib loading**, which sits outside this profile (the driver loads it before enabling cProfile; D42 counted it inside imports). Same band, different bucketing — disclosed.

### 3.2 Top 15 functions after imports (main()'s subtree)

Run 1 numbers (run 2 within noise; deltas noted where useful). cum = cumulative, self = tottime.

| # | function | cum | self | nc | what it does at startup |
|---|--------|-----|------|----|--------------------------|
| 1 | `jarabe.main.main` (main.py:342) | 0.958 | 0.171 | 1 | the body below: Gst.init, temp cleanup, WM start, tz/fonts/theme/proxy setup, sound/keyboard/brightness, profile check, desktop startup |
| 2 | `setup_fonts` (main.py:258) | **0.442** | **0.433** | 1 | two GSettings reads + one `Gtk.Settings.set_property("gtk-font-name")` — the Python body is trivial; the 0.43 s is **C-level first-touch cost charged to this frame** (fontconfig scan + GSettings keyfile-backend init under TCG). Run 2: 0.433/0.424 — stable |
| 3 | `keyboard.setup` (keyboard.py:26) | 0.070 | 0.043 | 1 | Xkl layout/variant setup (wrapped in try/except in main) |
| 4 | `_begin_desktop_startup` | 0.064 | — | 1 | UIService (0.003) + `get_session_manager` (0.020) + `homewindow.get_instance().show()` (0.020; `HomeWindow.__init__` 0.000) — **opening the window is ~0.02–0.06 s** |
| 5 | `_start_window_manager` | 0.061 | 0.018 | 1 | spawns metacity, Wnck screen default, WM-ready wiring |
| 6 | `setup_theme` (main.py:305) | 0.061 | 0.001 | 1 | syncs theme properties onto Gtk.Settings |
| 7 | `sound.PlaybackSound.__init__` (sound.py:31) | 0.056 | — | 1 | player object construction (via `sound.restore`) |
| 8 | `sound.restore` (sound.py:68) | 0.035 | — | 1 | restores volume/playback state |
| 9 | `brightness.get_instance` (brightness.py:50) | 0.013 | — | 1 | + `_start_monitoring` 0.007 (uevent listener) |
| 10 | `_check_profile` (main.py:326) | 0.015 | — | 1 | → `intro.check_profile` 0.015; seeded profile passes → no IntroWindow |
| 11 | `setup_proxy` (main.py:267) | 0.005 | — | 1 | proxy settings sync |
| 12 | `cleanup_temporary_files` (main.py:239) | 0.002 | — | 1 | removes stale files in the tmp dir |
| 13 | `setup_timezone` (main.py:251) | 0.001 | — | 1 | timezone property sync |
| 14 | `GLib.idle_add` registrations (unfreeze-screen, cursor-tracker) | ~0.000 | — | 2 | registered pre-anchor; the callbacks fire in the main loop **after** the anchor — out of profile scope by construction |
| 15 | `sugar3.logger.start` (logger.py:61) | 0.006 | — | 1 | dup2 of shell.log fds (D42b's finding); cheap at call time — its *import* is §3.3 |

Everything after `setup_fonts` is ≤ 0.07 s. **The "shell's own" post-import time is about half one font-system initialization; the actual window-opening work is a rounding error.**

### 3.3 Import side — where the 4.29 s goes (function level, new vs D42)

D42's module-level ranking reproduces under cProfile (keyhandler 1.928 vs 1.975, journalactivity 1.719 vs 1.823, journaltoolbox 0.707 vs 0.715 — cum; run 1), and the function level adds *what happens inside* those module bodies:

**(a) PyGObject class-registration machinery — the dominant import cost.** Every GObject subclass defined at import time pays for GType registration:

- `gi/types.py TypeInfo.__init__` ×275 — cum 1.192
- `_setup_vfuncs` ×235 — cum 0.900 (self 0.139)
- `find_vfunc_conflict_in_bases` ×1127 — cum 0.358 (self 0.118)
- `gi.BaseInfo.get_name` **×35,748** — self 0.226; callers: find_vfunc_conflict_in_bases 21,765 + _setup_vfuncs 12,381 + find_vfunc_info_in_interface 1,214 + _setup_fields 163
- `__build_class__` **×895** — self 0.211, cum 1.771; callers span the whole stdlib import tree (xapian ×108, email/errors ×27, configparser ×25, ctypes ×23, http/client ×18, logging ×18, xmlrpc/client ×17, jarabe/model/network ×16, …)
- `get_vfuncs` ×1533 (0.149), `mro` ×275 (0.093), `type_register` ×234 (0.092), `hook_up_vfunc` ×79 (0.067)
- **regex churn:** `gi/types.py snake_case` → `re.sub` **×1,898** (cache-miss per call) → `re._compile` ×1950; the re stack (compile/parse/charset) ≈ 0.7–0.9 s cum nested

**(b) The .pyc load path — ~0.7 s.** `get_code` ×282 (cum 0.691) ← `_compile_bytecode` ← `marshal.loads` ×282 (self 0.233) + `BufferedReader.read` ×282 (0.290, all from `get_data`) + `open_code` ×282 (0.066); plus `posix.stat` ×1225 (0.126), of which 1,094 are importlib `_path_stat`/`find_spec` sys.path scans. C extensions: `_imp.create_dynamic` ×24 (0.124) + `exec_dynamic` (0.072).

**(c) The logging stack — 0.61 s.** `sugar3/logger.py <module>` cum 0.612 (includes `logging/__init__ <module>` 0.571 and the `traceback` chain 0.503 with its re dependencies). This is the shell.log setup D42b found; D1's card-side analogue put sugar3.logger's pre-tree cost at 2.44 s on the card.

**(d) Module bodies (cum, run 1):** keyhandler 1.928 · journalactivity 1.719 · journaltoolbox 0.707 · logger 0.612 · logging 0.571 · session 0.535 · shell 0.518 · homewindow 0.508 · traceback 0.503 · view 0.155.

## 4. A-114 removability assessment — what a change could *actually* remove

1. **Window opening: 0.064 s. Nothing to win.** Confirmed at function level: `homewindow.get_instance().show()` is 0.020 s; the cost of getting *to* the window is imports (§3.3), not the window.
2. **`setup_fonts` 0.44 s — movable, not removable (without a trade).** It is a one-time font-system initialization (fontconfig scan + GSettings backend init) that the first *painted* window needs anyway (frame labels, icon text). Deferring it past the first window moves the cost to the first widget/font touch unless the first paint accepts default fonts — which then means a relayout churn when the real font lands. Removable ceiling without that trade ≈ 0; with it, 0.44 s (VM) at flicker risk, and the card number differs (fontconfig under a 433 MHz Geode ≠ TCG). **Not proposed as-is**; named because it is the largest single runtime item and a K-row card measurement would decide whether the trade is worth testing.
3. **GI class registration (~2.5–3 s of the 4.29 s) — structural.** Paid per registered class across the entire import tree; there is no single root to defer. D45 already measured the honest ceiling of module deferral on this exact tree (journal subtree: 1.82 s cum → 0.23 s actual saving). Real reduction = fewer registered classes (a design change) or upstream PyGObject optimization — architect/upstream territory, not a desk change.
4. **The .pyc path (~0.7 s) — reducible only by the compiled-Sugar track.** Fewer modules loaded, or precompiled `.so` (the N6/v02cy direction; D5 measured −7…−57 % self time on the sugar3 tree). D59 adds the function-level evidence: the load path itself (marshal + read + open + stat churn) is ~0.7 s of the import bill before any module body runs.
5. **Logging stack 0.61 s — architect's call.** `sugar3.logger.start()` is needed early (shell.log dup2 before anything else logs); deferring the *import* risks losing early logs. Same family as Q-N44-1's FIRST_CLASS question (what must exist before the shell can log/signal).
6. **keyboard.setup 0.070 / setup_theme 0.061 / WM spawn 0.061 / brightness 0.020 / the rest ≤ 0.015** — too small to move individually; named for completeness (row requirement).

**Headline for the row ("the shell's own 1.9 s"):** of the ~6.8 s span, ~4.3 s sits under the import machinery, ~1.4 s is the Gtk/Gio typelib bootstrap (harness-equivalent of jarabe's own Gtk load; D42 counted it inside imports), and ~0.96 s is `main()` itself — of which **0.44 s is one font-system init** and everything else is ≤ 0.07 s pieces. The 1.9 s bucket is real but is not one thing: it is mostly font init plus scattered setup, none of it individually removable without a trade. The deferral work that *would* pay (D45's journal subtree, the compiled-Sugar track) is already queued or priced; D59 confirms there is no hidden function-level winner inside the window-opening path itself.

## 5. Disclosures

- **prgname artifact:** the driver process's argv[0] (`d59-driver.py`) leaks into WM_CLASS, so the D35 watcher labels the shell's windows `'d59-driver.py'` instead of the usual python3/jarabe class. Cosmetic only — the in-guest anchor hook logged `class=HomeWindow` (the intended target), the profile content is unaffected, and both screenshots show Home.
- **Entry-count probe pattern bug:** the in-guest context probe grepped for full 36-char uuid names, but the datastore uses a sharded layout (first-char shard dirs → uuid dirs). Offline debugfs verification: **138 shard dirs**, structure confirmed (`36/3686c958-e756-57a6-b548-7033d9f762e0/…`); 138 ≈ the expected ~139 distinct first chars for 200 random uuids, consistent with D44's verified 200-entry seed. Context-only; the profile window ends at the first window regardless.
- **Phase split method:** call-graph roots (`_find_and_load` vs `main`), not the name heuristic; the parser's name-based PHASE SPLIT section undercounts imports (0.64 s) and is kept for transparency only.
- **Driver bootstrap excluded by design** (profiler enabled after it): the ~1.39 s Gtk/Gio load is wall-clock-visible in the span but not in the profile; D42's bucketing differed the same way.
- **cProfile overhead:** negligible at the anchor (span 6.84/6.74 s vs D42's 7.32/7.41 s unprofiled band); totals are still profiled-run numbers.
- **Determinism:** both runs identical entry/call counts and dump size; no retries needed.
- **Stage WARN explained:** the fresh-dir vxo.sh injection writes its plain session shim over the D35 variant in the working copy, so the pre-D59 backup captured the plain shim; the D59 shim keeps the `d35-mark` anchors, and d35-watch/rcS were inherited from the reference copy.
- **Smarty artifacts left in place** (deletes walled in cron mode): `~/d59/`, `~/d59-vm/` (~1.6 GB), `~/d59-results/` (~50 MB). Both VMs stopped; display :17 / port 2222 released; the D74 tenant (port 2231) untouched; no model server touched.

## 6. Artifacts

- Harness (repo): `tools/d59-pywrap`, `tools/d59-driver.py`, `tools/d59-vxo-session`, `tools/d59-run.sh`
- Analysis + evidence: `workshop/reports/d59-evidence/` (run 1: `d59-profile.bin`, `d59-parse-run1.txt`, sanity/logs/screenshots; `run2/` same set; `d59-parse.py`, `d59-callers.py`, `d59-names.py`)
- Raw runs on smarty: `~/d59-results/run-20261222T064912Z/`, `~/d59-results/run-20261222T065314Z/`