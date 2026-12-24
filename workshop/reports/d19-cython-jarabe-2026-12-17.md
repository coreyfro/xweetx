# D19 — Compiled Sugar, the shell half: Cython census for jarabe (A-86)

**Date:** 2026-12-17 · **Run:** cron-1630 (desk lane) · **Instruction:** 44 / D19 · **Budget:** 2 h
**Source:** `sugar` v0.122 GitHub tag archive (`v0.122.tar.gz`, sha256
`f3128a5b55ce047a908eb538064d4076b5f668be094b7a3128f4b44b83e0fc24` — byte-identical
to the pin in `package/sugar3/sugar3.hash` and to smarty's dl cache; this IS the source
the image builds from), **with our patches 0001–0009 applied** (the task row says
0001–0008; 0009 = today's D29 brightness patch — included, see §6).
**Environment:** Pi 5 (aarch64), Python 3.13.5, gcc 14.2.0, PyGObject 3.50.0 + GTK
3.24.49 (system typelibs), Cython **3.3.2** in the shared uv venv (`--system-site-packages`,
the same venv D5 used — version parity with the D5 census and with smarty's pinned
build host Cython).
**Working dir:** `~/Build/Personal/d19-cython/` (source copies, 109 `.so`, 122 `.c`,
results, scripts — kept like `d5-cython/`).
**Artifacts archived:** `workshop/reports/d19-cython-evidence-2026-12-17/` (3 JSON result sets,
4 logs, 7 scripts).

## Result — summary

| Step | Result |
|---|---|
| Cython transpile (all 122 non-test `.py`, patched tree, no source modifications) | **121/122 clean** — the one failure is an upstream bug (§2) |
| C compile (`gcc -shared -fPIC -O2`, Python 3.13 headers, native aarch64) | **109/109 buildable leaves built** (12 `__init__` skipped by design, §3) |
| Import via compiled `.so` (shadowing `.py` in place, A-49's layout) | **28/109 OK**, every one confirmed loaded `via SO` |
| Same imports on the pure-.py control tree | **108/109 identical status — zero divergences**; the one flag is a harness artefact, re-proven identical (§5) |
| GType registration through compiled code | **39 GObject subclasses registered** across 18 modules (§4) |
| The 81 failed imports | **all fail identically in the control** → environmental (Pi-side namespaces); every one exists in the v02chat image except WebKit2, which is excluded by design (§5) |
| Expected size cost (N19 delta model) | **+17.9 MB** image-side (§7) — the number to weigh against A-94's ceiling |
| Proposed fix for the one transpile failure | `patches/ask/sugar3-0010-…` — one line, verified end-to-end (§2) |

**Headline: jarabe 0.122 (+ our patches) is cythonizable essentially as-is — the single
transpile failure is a genuine upstream defect, not a Cython limitation, and a verified
one-line fix clears it (122/122 transpile, 110/110 leaf builds). Zero import regressions
vs pure Python.** The open questions are no longer feasibility but the payoff-vs-size
ruling (§7, §9): A-94 capped compiled Sugar at the BODY sliver; the shell half would cost
+17.9 MB of image for a share of that sliver.

## 1. Method

Follows D5's harness (`workshop/reports/d5-cython-sugar3-2026-12-16.md`) with four deliberate
differences, each rule-3 (my lane):

1. **Patched tree, not bare tarball.** The task names "the `sugar` v0.122 tree with our
   patches"; all nine global patches applied cleanly with `patch -p1` (0001–0008 per the
   row, plus 0009). Control arm = the same patched tree without `.so` files, so the only
   variable under test stays `.so` vs `.py`.
2. **`config.py` generated as a census aid.** `src/jarabe/config.py` is an
   `AC_CONFIG_FILES` artifact (configure.ac:63) absent from the tarball; without it every
   importing module fails in BOTH arms. Generated with configure-equivalent values
   (`/usr` prefix, `0.122`), byte-identical in both trees. It transpiles, compiles and
   imports clean — N6 precedent: the build-generated `sugar3/config.py` behaved the same
   in v02cy.
3. **Shared sugar3 background.** jarabe imports the sugar3 toolkit library; both arms got
   the SAME background (`d5-cython/work1`, D5's compiled tree — what v02cy/N19 will ship
   alongside compiled jarabe).
4. **Sequential re-probe for side-effect modules.** `jarabe.main` calls
   `sugar3.logger.start('shell')` at import, which redirects the process's stdout/stderr
   into `~/.sugar/default/logs/<epoch>/shell.log`; two same-second probes also race on
   that directory. Handled per §5.

Phases: `scripts/d19_compile.py` (per-module cythonize → gcc, 8-way parallel, rc/stderr
per module per phase → `compile-results.json`); `scripts/d19_probe.py` + `probe_import.py`
(fresh subprocess per module per tree, `via SO|PY` from `__file__` + GType census →
`import-results.json`); `scripts/d19_size.py` (py/pyc/so accounting → `size-results.json`).
No file modified; no DISPLAY; `PYTHONDONTWRITEBYTECODE=1`.

## 2. Compile census — and the one failure, which is an upstream bug

121/122 transpiled clean; all 109 buildable leaves compiled. The sole failure:

**`jarabe.journal.bundlelauncher`** — Cython 3.3.2 refuses:
`jarabe/journal/bundlelauncher.py:48:24: local variable 'mime_type' referenced before assignment`.

Root cause (pure-Python defect, Cython only enforces it at compile time): in
`get_bundle()`, the `bundle_id` path's not-found warning logs `mime_type` — a local
assigned ONLY on the `object_id` branch. So asking for a bundle id the registry does not
carry raises `NameError` on the error path instead of logging and returning `None` — and
even the intended message would print the wrong value (the text says "bundle_id %s").
Reachable in the field whenever something launches a bundle id that is gone (e.g. a
Journal object whose activity bundle no longer exists). No patch 0001–0009 touches this
file (verified: the tarball copy is byte-identical to the patched-tree copy).

**Proposed fix — `patches/ask/sugar3-0010-bundlelauncher-log-the-bundle-id-not-an-unbound-mime_type.patch`**
(PROPOSED UNDER ASK, D16/D18 precedent; not in any build until the architect rules):
one line, `mime_type` → `bundle_id` — the value the message names, bound on this path.
Verified end-to-end this run on a scratch copy of the fully-patched tree:
`patch -p1` applies clean; `py_compile` PASS; **cythonize PASS** (the census failure
clears); gcc PASS (`.so` 81,008 B). With the fix accepted, the census becomes
**122/122 transpile, 110/110 leaf builds**. N19's strict hook would otherwise have to
skip the module (ship `.pyc`, like v02cy skips `webactivity`) or fail the build — the
architect's call between the two.

## 3. The `__init__` exclusion (carries D5 §3 to N19)

12 package `__init__.py` files were transpiled (census) but NOT built into `.so`: a
package directory always wins over the extension loader, and a package's `__init__`
always runs from source. They stay source in any jarabe-cythonised flavour too.

## 4. GType registration

39 GObject subclasses registered across the 18 modules whose compiled `.so` imported
cleanly — including shell-heavy ones: `intro.window` (8: IntroWindow + the page classes),
`view.alerts` (4), `view.pulsingicon` (4), `intro.agepicker` (3), `desktop.viewcontainer`,
`desktop.snowflakelayout`, `journal.journalwindow`, `model.brightness`,
`model.bundleregistry`, `model.desktop` (DesktopViewModel), `model.speech`, … Census =
namespace count (includes re-exports). As in D5 §4: class bodies defining
`__gsignals__`/`GObject.Property` register through PyGObject's metaclass exactly as from
`.py` — **registration cost itself does not change under Cython** (the A-94 REG-share
point stands).

## 5. The 81 environmental failures — and the one matrix flag

Every failed import fails **identically in the control** (108/109 same status; the 109th
is §5a below). Causes, all Pi-side namespaces (table from `import-results.json`):

| Cause | Count | Modules (examples) |
|---|---|---|
| `SugarExt` typelib (toolkit's introspection lib) | 17 | `view.keyhandler`, `view.launcher`, `journal.model`, `model.sound`, `model.session`, … |
| `Wnck` typelib | 17 | all of `frame.*` (activitiestray, clipboard*, devicestray, eventarea, frame, …), `model.shell`, `model.screenshot`, `view.service`, `view.tabbinghandler`, `journal.objectchooser` |
| `SugarGestures` typelib | 12 | `desktop.activitieslist/activitychooser/favoriteslayout/favoritesview/friendview/groupbox/homebox/homewindow/meshbox/networkviews/viewtoolbar`, `journal.journaltoolbox/listview`, `view.buddyicon/buddymenu/palettes/viewhelp` |
| `TelepathyGLib` typelib | 9 | `model.buddy/filetransfer/friends/invites/neighborhood/telepathyclient`, `desktop.transitionbox`, `journal.detailview/expandedentry/projectview`, `util.telepathy.connection_watcher` |
| `Soup` typelib | 7 | `model.adhoc/network/olpcmesh`, `model.update.{aslo,microformat,updater}`, `util.{downloader,httprange}`, `desktop.keydialog` |
| pip/python deps absent on the Pi | 2 | `apisocket` (gwebsockets), `journal.volumestoolbar` (xapian) |
| `Xkl` typelib | 1 | `model.keyboard` |
| `WebKit2` typelib | 1 | `view.viewhelp_webkit2` — **excluded from the image by design** (no SSE2 on XO-1, N6 precedent) → fails on-target too; N19 must SKIP it like v02cy skips `webactivity` |
| `GtkSource` typelib | 1 | `view.viewsource` |
| `dbus.service` attribute error | 1 | `model.notifications` (Pi's dbus-python packaging; identical in control) |

**Target-side cross-check** (against the real v02chat build's `.config.built` on smarty,
N26's tree): `BR2_PACKAGE_LIBWNCK3=y`, `LIBXKLAVIER=y`, `GTKSOURCEVIEW3=y`,
`PYTHON3_GWEBSOCKETS=y`, `PYTHON3_XAPIAN=y`; SugarGestures/SugarExt ship inside
`sugar-toolkit-gtk3` (=y); Soup rides the telepathy-gabble chain (=y). So every failure
above resolves on-target EXCEPT `viewhelp_webkit2` (by design). Their `.so` built fine
and nothing suggests breakage; full verification rides the N19 build, where build.sh's
import probe exercises them under pentium2 qemu in the target tree.

### 5a. The `jarabe.main` flag — harness artefact, not a divergence

The matrix flagged `jarabe.main` compiled=CRASH / control=FAIL. Both arms actually fail
identically: `ValueError: Namespace Wnck not available` at `main.py:53` (environmental,
row above). The split came from the module's own import-time side effects:
`sugar3.logger.start('shell')` redirects the process's stdout/stderr into
`~/.sugar/default/logs/<epoch>/shell.log` (so the compiled arm's traceback left no stdout
→ classified CRASH), and two same-second probes race on the timestamped log directory
(the control arm hit `FileExistsError` from the compiled arm's directory → classified
FAIL). Re-proven sequentially with clean state (`scripts/d19_reprobe_main.py`,
`results/reprobe-main-final.log`): compiled arm and control arm each create their own log
dir and die on the SAME Wnck ValueError; tracebacks from BOTH loaders captured
(`init jarabe.main` = the `.so` frame; `<module>` = the `.py` frame). **Zero true
divergences in the census.**

## 6. Patch note

Census ran on the tree with 0001–0009 applied (task row said 0001–0008; 0009 landed
today as D29). None of the nine changes module structure, imports or class shapes in a
way that affects compilability — demonstrated, not assumed: the only transpile failure
in the patched tree is `bundlelauncher`, which no patch touches. N19's build re-runs the
census on its own tree anyway (the hook is strict and fail-closed).

## 7. Expected size cost (the N19 delta model)

Measured on the patched tree (native aarch64 `.so`; the i586 figures come from the N19
build — N6 precedent: the sugar3 half's image-side tax matched the desk estimate in
kind):

| | bytes | files |
|---|---|---|
| `.py` source | 1,137,812 | 122 |
| `.pyc` (what v02chat ships today, `compileall -b`) | 1,640,675 | 122 |
| `.so` (native estimate) | 19,571,048 | 109 |

N18/A-83 recipe: for each compiled module the `.so` ships and its `.pyc`+`.py` twins are
dropped → **delta = +17,937,011 B ≈ +17.9 MB** over v02chat's jarabe footprint
(12 `__init__` + any skipped module stay `.pyc`). Per-subpackage breakdown in
`size-results.json` (biggest: model +3.9 MB, journal +3.8 MB, desktop +3.2 MB).
Context: the sugar3-toolkit half cost +9.3 MB for 58 modules (N6) — jarabe is the same
order per module (~180 KB), because Cython's C output for Python-heavy widget code does
not compress like bytecode does.

**Weighing it (A-94's cap, for the record):** the card measured compiled Sugar's ceiling
at the BODY sliver — sugar3 BODY 15% of a 7 s import, pure bytecode 6%; the zygote
reaches the GI half instead. The shell's import bill is bigger (D1: 23.5 s vs 14.8 s),
so jarabe compilation attacks a larger BASE — but the same structural limit applies
(REG runs through the metaclass either way, §4), and K12's A/B is the instrument that
puts the measured number on the sliver. +17.9 MB of image (on a ~400 MB rootfs, ~4.5%)
for an unmeasured share of a capped saving is the architect's/owner's call, not mine —
the feasibility facts above are what D19 was asked for.

## 8. What was NOT checked (per the task's "state what was and wasn't checked")

- **i586 cross-compile and on-target qemu import** — the task row's "cross-compile …
  under qemu" half. smarty's `output/build`, `output/target` and `host/` were cleaned
  (only preserved `sdimage-*` dirs + the 2.5 G dl cache remain; /home at 98%), so the
  faithful environment would need a multi-hour FRESH rebuild on a 98%-full disk — the
  architect said cleanup is his call, and a desk census should not force it. Deferred to
  the N19 build by design: its hook transpiles + cross-compiles every module with the
  real toolchain and build.sh's probes import each `.so` under pentium2 qemu in the
  target tree, fail-closed (N6 precedent: all 59 sugar3 modules passed exactly that path).
- Runtime beyond import (CSS/resources via `__file__`, widget rendering, gestures) —
  N19's nine-activity smoke covers these.
- Python 3.14 / i586 behaviour (the card's platform) — same deference to N19.
- Cython versions other than 3.3.2.
- Indicative timing — skipped: on the Pi the environmental import failures dominate the
  measurable set, and a Pi-side timing of a shell that cannot fully import here would be
  noise. The decision number is K12's card A/B.

## 9. Harness bugs found and fixed this run (rule 3, recorded for reuse)

1. Module-name inference dropped D5's `os.sep → "."` conversion (leaf modules named
   `jarabe/view/x`); caught by the first matrix's nonsense results, fixed, census re-run
   clean. Lesson: when adapting a harness, diff against the original's name-derivation.
2. Size script joined package-relative paths onto the package root twice, and classified
   package `__init__` files as "(top)"; fixed before recording (the first run's negative
   delta was the tell).
3. §5a: import probes of side-effect modules need sequential execution + log-dir deltas.
4. **`git apply` silent-skip under `/home/skorpin`**: the home directory contains a `.git`,
   so `git apply` from ANY subdirectory walks up to it and, for paths that do not resolve
   from the repo root, prints "Skipped patch …" with **rc=0** — a no-op that looks like a
   pass. My first `git apply --check` "PASS" for the 0010 patch was exactly this. Use
   `patch -p1` for local verification on this Pi, or verify inside a proper checkout.
   (Hand-writing patch files also bit once — a dropped blank context line; generate with
   `git format-patch`.)

## 10. Next

- **N19 (P3 BUILD) is unblocked** pending two rulings: (a) accept `0010` (fix → 110/110
  leaves compiled) or skip `bundlelauncher` (109 ship, `.pyc` for the one); (b) whether
  +17.9 MB buys enough of A-94's capped sliver to be worth building at all — K12's A/B
  is the instrument if the architect wants the number before committing.
- `viewhelp_webkit2` joins `webactivity` in N19's skip list (design-excluded namespace).
- K12 (compiled A/B on the card) still waits on the card (O14/O16, owner).
