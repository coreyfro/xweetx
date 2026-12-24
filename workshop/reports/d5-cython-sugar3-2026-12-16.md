# D5 — P3 Pi step: Cython on sugar3's pure-Python modules (A-49 P3)

**Date:** 2026-12-16 · **Run:** cron-0330 (desk lane) · **Instruction:** 44 / D5 (A-49 P3, per A-82 "Until O12: DESK D1, then D5") · **Budget:** 3 h
**Source:** `sugar-toolkit-gtk3 v0.122` tarball from smarty's buildroot dl cache
(`toolkit-v0.122.tar.gz`, sha256 `a41cf5f7129de7e0…`; identical source the image builds from —
patches 0001–0008 are NOT in this tarball; they apply at image build time and touch only
`network.py`/`misc.py`/Terminal, none of which change compilability — see §6 note).
**Environment:** Pi 5 (aarch64), Python 3.13.5, gcc 14.2.0, PyGObject 3.50.0 + GTK 3.24.49
(system typelibs present → GType registration IS tested on the Pi's own GTK, per A-49),
Cython **3.3.2** in a uv venv (`--system-site-packages`).
**Working dir:** `~/Build/Personal/d5-cython/` (92 MB: source copy, venv, 58 `.so`, 65 `.c`, results, scripts).
**Artifacts archived:** `workshop/reports/d5-cython-evidence-2026-12-16/` (3 JSON result sets, 2 logs, the 3 harness scripts).

## Result — summary

| Step | Result |
|---|---|
| Cython transpile (all non-test `.py`, as-is, no source modifications) | **65/65 clean** (58 leaf + 7 `__init__`) |
| C compile (`gcc -shared -fPIC -O2`, Python 3.13 headers) | **58/58 leaf `.so` built** (the 7 `__init__` skipped by design, §3) |
| Import via compiled `.so` (shadowing `.py` in place, A-49's layout) | **38/58 OK**, every one confirmed loaded `via SO` |
| Same imports on the pristine `.py` tree (control) | **identical status on all 58 — zero divergences** |
| GType registration through compiled code | **36 GObject subclasses registered** across 18 modules (§4) |
| The 20 failed imports | **all fail identically in the control** → environmental (missing typelibs/deps), none Cython-caused (§5) |

**Headline: sugar3 0.122 is fully cythonizable as-is — zero transpile failures, zero C-compile
failures, zero import regressions vs pure Python.** A-49's anticipated failure categories
(`__gsignals__`, `GObject.Property`, `inspect`, `__file__`) produced no compile errors in this tree.

## 1. Method

1. Copied `src/sugar3/` (69 `.py`; `test/` excluded → 65) from the v0.122 tarball into
   `work1/sugar3/`. No file modified ("as plain Python", A-49).
2. `scripts/d5_compile.py`: per-module `cythonize <relpath>` from the package root (module-name
   inference verified: generated `PyInit_<shortname>` is correct for submodule imports), then
   `gcc -shared -fPIC -O2 -DNDEBUG $(python3-config --includes)` per module. 8-way parallel.
   Results: `results/compile-results.json` (rc + stderr tail per module per phase).
3. `scripts/d5_probe.py` + `scripts/probe_import.py`: fresh subprocess per module per tree,
   `PYTHONPATH` = compiled tree / pristine tree; probe reports `IMPORT_OK via SO|PY` (from
   `__file__`) + a GType census (GObject.Object subclasses in the module namespace) or the error.
   Results: `results/import-results.json`. `PYTHONDONTWRITEBYTECODE=1`, no DISPLAY.
4. `scripts/d5_timing.py`: indicative timing — sum of `sugar3.*` **self**-time under
   `-X importtime` (GI/stdlib noise excluded by the name filter), median of 3 runs, compiled vs
   control. Results: `results/timing-results.json` + the generated static-import runners
   (`_t_*.py`, kept as evidence).

## 2. Compile census (the "which compile" answer)

All 65 modules transpiled and all 58 buildable leaves compiled; **no failures to enumerate**.
Per-module rc/stderr archive: `compile-results.json`. Cython 3.3.2 defaults were used (no
directives passed — closest to "as plain Python"; note for N6: buildroot's
`BR2_PACKAGE_HOST_PYTHON_CYTHON` version may differ — re-run the transpile census there before
the flavour build).

## 3. The `__init__` exclusion (documented for N6)

The 7 package `__init__.py` files were transpiled (census) but deliberately NOT built into `.so`:
a package directory always wins over the extension loader, and a package's `__init__` always runs
from source — an `__init__.so` inside a package dir can never be imported. A-49's build-phase rule
"Leave the `.py` files in place: extension modules win the import" therefore applies to the 58
leaf modules only; `__init__` stays source in `v02cy` too. (Verified behaviour, not assumption:
the leaf `.so` shadowing was confirmed per-module by the `via SO` check.)

## 4. GType registration (the "registers their GTypes" answer)

36 GObject subclasses registered across 18 modules whose compiled `.so` imported cleanly —
including the D1 REG-heavy ones that the Pi could load: `graphics.icon` (CanvasIcon,
CellRendererIcon, EventIcon, Icon), `graphics.alert` (8), `graphics.window` (3),
`graphics.palettemenu` (4), `graphics.menuitem` (2), `graphics.toolbox`, `graphics.combobox`,
`graphics.toolcombobox` (2), `graphics.panel`, `graphics.notebook`, `graphics.iconentry`,
`graphics.progressicon`, `graphics.animator`, `graphics.scrollingdetector`,
`graphics.palettegroup`, `datastore.datastore` (DSMetadata), `speech` (2),
`activity.activityfactory` (ActivityCreationHandler). Census = namespace count (includes
re-exports like `Icon`); the point is the class-definition/registration code executed without
error from compiled code. Class bodies defining `__gsignals__`/`GObject.Property` registered
through the PyGObject metaclass exactly as from `.py` — expected, since Cython keeps non-`cdef`
classes at Python level; **this also means registration cost itself does not change under
Cython** (see §7).

## 5. The 20 environmental failures (identical in control — not Cython)

| Cause | Count | Modules |
|---|---|---|
| `SugarGestures` typelib not on the Pi | 10 | `graphics.{palettewindow,toolbarbox,toolbutton,toggletoolbutton,palette,radiopalette,radiotoolbutton,colorbutton,tray}`, `activity.widgets` — all trace to the unguarded `gi.require_version('SugarGestures','1.0')` at `palettewindow.py:30`. The card image HAS it (D1's on-card captures show these exact modules importing with costs) |
| `TelepathyGLib` typelib not on the Pi | 7 | `presence.{activity,buddy,presenceservice,sugartubeconn,connectionmanager}`, `activity.activity`, `graphics.objectchooser` — `activity.py:175–182` requires+imports it unguarded |
| `WebKit2` typelib not on the Pi | 1 | `activity.webactivity` |
| build-time-generated `config` module absent from the tarball | 1 | `activity.activityinstance` (`cannot import name config`; same class of thing as D1's `jarabe.config` note) |
| py2-era import bug in 0.122 itself | 1 | `network.py:30` `from http.server import SimpleHTTPServer` — broken on ANY Python 3 (`SimpleHTTPServer` is py2; py3 renamed it). **Already fixed in OUR tree**: package patch `0006-network-import-SimpleHTTPRequestHandler-from-http-server.patch` (A-37, 2026-12-13) — the desk test used the bare tarball, so it surfaced here; with 0006 applied the image build is unaffected. Upstream-worthy; noted for the record |
| pip dep missing on the Pi | 1 | `logger` needed `decorator`; installed into the venv → **re-probed OK via SO** (counted in the 38) |

So the honest import-verified set is **38/58**; the other 20 are blocked by Pi-side namespaces
the card image provides. Their `.so` built fine and nothing suggests breakage; full verification
rides the `v02cy` build + card smoke (N6), where those namespaces exist.

## 6. Patch-note

The image applies sugar3 patches 0001–0008 (+ Terminal 0002) at build time; this desk test used
the bare v0.122 tarball. The patches touch `network.py` (0006 region), `journal/misc.py` (0008),
`model/network.py` (0007 timer) and Terminal's activity — none changes module structure, imports
or class shapes in a way that affects compilability (0007 adds a GLib timeout callback; 0008 a
None-guard; both plain Python). N6 should still re-run the transpile census on the patched tree
as its first step (cheap: the harness is reusable).

## 7. Indicative timing (PI-ONLY — not the decision number)

Sum of `sugar3.*` self-time per target import, median of 3, ±1 ms resolution
(`timing-results.json`; raw runner scripts in `results/`):

| Target | control (pure .py) | compiled (.so) | delta |
|---|---|---|---|
| `graphics.icon` | 13.0 ms | 12.0 ms | −7.7% |
| `graphics.window` | 20.0 ms | 14.0 ms | −30.0% |
| `graphics.alert` | 19.0 ms | 16.0 ms | −15.8% |
| `graphics.toolbox` | 7.0 ms | 3.0 ms | −57.1% |
| `graphics.menuitem` | 15.0 ms | 14.0 ms | −6.7% |
| `dispatch.dispatcher` | 6.0 ms | 4.0 ms | −33.3% |

Reading, against D1: Cython shaves the **bytecode-execution** share of the sugar3 tree
(consistent with BODY = 5.6%/8.3% of card import time) but **GType registration runs through
PyGObject's metaclass either way**, so the REG share (26–37%, the make-or-break unknown) does not
shrink by construction. Whether REG modules carry a bytecode component worth compiling is exactly
D1's pending cProfile check (blocked on card access; folds into the first card session).
Implication for the P3 gate (A-49: keep only if launch improves ≥10%): compile feasibility is now
proven, but the gate outcome hinges on the REG split — if cProfile shows REG is registration-bound,
`v02cy` cannot reach 10% from sugar3 alone regardless of how clean the compile is. Numbers here
are Pi/aarch64/3.13 indications only; the A/B belongs to N6 + the card.

**Methodology find (worth keeping):** this Pi's 3.13.5 build does NOT log an
`importlib.import_module()` target under `-X importtime` (children are logged, the target is
not); a static `import` statement logs parent + module + children. The timing harness therefore
generates one static-import runner per module (`results/_t_*.py`). Anyone reusing importtime here
should know.

## 8. What was NOT checked (per A-49's "state what was and wasn't checked")

- The 20 typelib-blocked modules' runtime behaviour (import-level only, and only for the 38).
- Runtime beyond import: CSS/resource loading via `__file__` (e.g. `graphics.style`), actual
  widget rendering, gesture long-press — the nine-activity smoke on `v02cy` covers these.
- i586/3.14 behaviour (the card's platform) — N6's build + the card A/B.
- Cython versions other than 3.3.2.

## 9. Next

- **N6 (P3 BUILD, `v02cy` flavour) is now unblocked** (its only dependency was D5). First steps
  there: re-run the transpile census on the patched tree; check buildroot's host-cython version;
  `__init__` stays source (§3); the build itself needs NO typelibs (transpile+compile are
  typelib-free — only import tests needed them).
- D1's cProfile half + the K14/K15-Read/K16 session ride the first card access after O12.