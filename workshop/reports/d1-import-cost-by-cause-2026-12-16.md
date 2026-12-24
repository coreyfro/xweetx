# D1 — Import cost by cause (A-49 P1): the C4 captures, bucketed

**Date:** 2026-12-16 · **Run:** cron-0230 (desk lane) · **Instruction:** 44 / D1 (A-49 P1) · **Budget:** 1 h
**Data:** `workshop/reports/c4-importtime-captures-2026-12-13/` (card .152, bootid `d4950eea`, Dec 13 19:17–19:22 UTC;
the `adeb4552`-era card). Desk-only analysis — no card, no smarty, nothing touched.
**Parser:** `workshop/reports/d1-bucket-analysis-2026-12-16/buckets.py` (+ raw output `d1-output.txt` there).

## Result — where the import seconds go

Per-run averages of the two valid captures each. Denominator = Σ self over the WHOLE process import
activity (see Method for why this differs from the C4 report's totals).

| Bucket | Calculate (s, %) | Shell (s, %) | What it is | Levers that can touch it |
|---|---|---|---|---|
| **GI** (typelib/overrides) | **5.04 (34.0%)** | **5.42 (23.0%)** | `gi.*`: PyGObject core + typelib parsing + overrides; `gi.repository.Gtk` alone = 4.64 s (calc) / 2.86 s (shell); Gio 1.76 s, Atspi 0.17 s (shell) | none of P2/P3 (native); only P4 (preload/fork) |
| **REG** (GType registration) | **3.91 (26.4%)** | **8.61 (36.6%)** | 21 (calc) / 81 (shell) source-verified modules that DEFINE/REGISTER GObject classes or properties; top: `sugar3.graphics.icon` 0.71/0.66, `toolbarbox`, `toggletoolbutton`, `palettewindow`, `toolbutton`, `menuitem` (calc); shell adds `jarabe.journal.listmodel/iconmodel/journaltoolbox/listview`, `jarabe.desktop.snowflakelayout/favoritesview/viewcontainer`, `keepicon`. **Upper bound** — the registration-vs-bytecode split is the pending cProfile check | P3 partially (only the bytecode share); P4 wholesale |
| **STDLIB** | **4.70 (31.7%)** | **5.99 (25.4%)** | `_colorize` 0.575 (both targets), `configparser` 0.23–0.24, `inspect` 0.19, `logging` 0.17, `socket` 0.15, `_ast` 0.13 …; near-identical across targets = shared core; shell's extra ≈ the `sugar3.logger` pre-tree (~2.2 s of it stdlib) | P2 (measured tiny — see chains); P4 |
| **BODY** (Sugar Python bodies) | **0.82 (5.6%)** | **1.95 (8.3%)** | calc: `calculate` 0.07, `astparser` 0.06, `style`, `profile`, `radiopalette` …; shell: `jarabe.main` 0.31, `model.sound` 0.14, `view.keyhandler` 0.10 … | **P3 primarily** (Cython), P4 |
| **OTHER** (residue) | **0.35 (2.3%)** | **1.58 (6.7%)** | calc: dbus wrappers, cairo, a thin `matplotlib` import, `sitecustomize`/`usercustomize`; shell: **xapian 0.64 s** (Journal-search native bindings), `dateutil` ~0.3 s (pure-python 3rd-party), `six`, dbus, cairo, `_dbus_glib_bindings` | none (native) — `dateutil`/`six` are pure Python but 3rd-party (outside P3's sugar3 scope; noted as an option) |
| total | 14.82 s | 23.55 s | | |

Per-run spread matches C4 (calc 14.88→13.84 s roots, 7%; shell 20.18→21.05 s, 4.3%); bucket
percentages are stable within ~1.5 pp between the two runs of each target.

## Method

- **Classification** is name-based + source-grounded: `gi.*` → GI; stdlib set (Pi 3.13
  `sys.stdlib_module_names` ∪ frozen bits ∪ **3.14 additions seen in the captures** —
  `annotationlib`, `compression*`, `_zstd`; the card runs 3.14) → STDLIB; sugar3/jarabe/Calculate
  modules whose source defines a GObject subclass/property/signal (grep over the v0.122 trees pulled
  from smarty's dl cache: `sugar-toolkit-gtk3`, `sugar` (jarabe), `sugar-activity-calculate-v47`) →
  REG, else BODY; everything else → OTHER (membership printed, reviewed above).
- **REG is an upper bound, not a measurement.** importtime cannot separate C-level GType registration
  from Python bytecode inside a module's self-time. A-49's hypothesis ("most of that is likely GObject
  type registration, not Python bytecode") is what the pending cProfile check confirms or refutes —
  see *Pending card half*.
- **Denominator identity verified:** Σ(self, all lines) = Σ(cum, indent-0 root events) **exactly**
  (+0.000 s both captures) — the captures are internally consistent and every import event is
  attributed once.
- **Capture-structure finding (new vs the C4 report):** the C4 "shell total" (20.18/21.05 s) is the
  `jarabe.main` tree ONLY. The harness `/tmp/c4j.py` imports `sugar3.logger` first (to stub `start`),
  and that single import drags a **separate 2.44/2.54 s tree** (58 modules, mostly stdlib:
  `_colorize` 0.57, `inspect` 0.19, `logging` 0.17, `_ast` 0.13, `enum`, `textwrap`, `dis`,
  `tokenize` …) recorded as its own root, plus ~0.47 s interpreter startup. Whole-process shell import
  cost = **23.06/24.05 s**. A real shell launch pays the same total (sugar-session imports
  `sugar3.logger` too); C4's "lower bound" caveat now has two causes: the headless crash truncation
  (C4 §Method) and this harness tree-split.
- `jarabe.config` (generated at build time, not in any tarball) → unclassifiable, 0.003 s, negligible.
- Image lineage: captures predate N14/N15, but 0002/0007/0008 add no module-level imports
  (Terminal `read_file` swap; a timer in `network.pyc`; a None-window guard in `misc.py`) — the buckets
  remain representative for the `6241db12` card.

## Cause chains vs the A-49 estimates

| Chain | A-49 estimate | Measured self (avg) | Verdict |
|---|---|---|---|
| `logging → traceback → _colorize` | 1.3–1.6 s | **0.80 s** (0.17 + 0.06 + 0.57) | The 1.3–1.6 s figure counted shared subtrees. K2's on-card lazy patch (0014) saved only **0.14 s** on Calculate → dropped per A-60. D1 confirms the reachable slice is small; **no revival without new evidence.** |
| `inspect` / `dataclasses` | "if something imports them only for one helper" | 0.19 + 0.05 s | Shared with the app tree (K2 finding); same story as 0014. |
| Widget-module self-time | "0.25–0.4 s each, likely registration not bytecode" | confirmed as a SET: the named widgets are all in REG (icon 0.71, toolbarbox 0.39, toggletoolbutton 0.36, palettewindow 0.36, toolbutton 0.35 …) | The registration-vs-bytecode split is THE open question — cProfile check below. |

## Lever mapping (A-49 P1–P5)

- **P2 (lazy `_colorize` etc.)**: STDLIB slice ~0.80 s; measured reachable ~0.14 s. Already tested and
  dropped (K2/0014, A-60). Closed.
- **P3 (compiled Sugar)**: reachable = BODY + the *bytecode* share of REG. BODY alone: calc 0.82 s /
  shell 1.95 s. REG is the make-or-break unknown: calc 3.91 s / shell 8.61 s (26–37% of import time).
  If cProfile shows registration dominance (A-49's hypothesis), compiled Sugar's import win caps near
  BODY + a sliver — roughly 1–4 s of 15–23 s — and the dream needs P4 to matter. If bytecode dominates,
  P3's ceiling is the full REG+BODY (≈4.7 s / 10.6 s). **The cProfile check is now the gating
  measurement for sizing P3.**
- **P4 (zygote)**: the only lever that touches GI (34/23%) and STDLIB (32/25%) wholesale; sets the
  ceiling P2/P3 are judged against. X-socket hazard as documented in A-49 (fork before `Gtk.init_check()`
  or preload up to it).
- **P5**: write-up once P2–P4 have numbers (P2 already has one: dropped).

## Pending card half — RESOLVED: measured in the A-92 card session (see next section)

A-49's confirm/refute step ran on card c1ddc867 (2026-12-16, headless, root,
tmpfs-only). Verdict: **A-49's "registration, not bytecode" is CONFIRMED.**
Numbers and read-out below; raw evidence committed at
`workshop/reports/o12-evidence-20261216-1355/`.

### Card measurements (`import sugar3.graphics.toolbutton`, 3× cProfile + 1× -X importtime)

**Reproducibility:** wall 7.012 / 7.077 / 7.180 s (mean 7.09, spread 0.168 s);
all three runs profiled exactly 130,082 function calls (126,712 primitive).

**REG split** (-X importtime self-time, 150 module rows; sum 8.07 s with
profiler overhead vs 7.09 s wall):

| bucket | self time | share | notes |
|---|---|---|---|
| GI (registration machinery) | 4.08 s | **51%** | `gi.repository.Gtk` alone: 3.74 s self / 4.19 s cum |
| STDLIB + other | 2.76 s | 34% | re, enum, logging, importlib, … |
| BODY (sugar3.\* own code) | 1.23 s | 15% | icon 0.54 s, palette/palettewindow/util/logging-path rest |

Cross-check from the cProfile top-25 self-time rows: gi/\* frames +
class-registration machinery 2.41 s (34% of wall); **pure bytecode loading
(`marshal.loads` + `_imp.exec_dynamic`/`create_dynamic`) just 0.44 s (6%)**;
other stdlib 0.97 s (14%); 3.19 s unattributed sits below the top-25 cut —
it is the C-level typelib parse/wrapper generation inside the Gtk import,
which cProfile only sees where it calls back into Python.

**Read-out (the gating question for P3):** registration dominates bytecode
≈ 8.5× on a self-time basis, and Sugar's own BODY is only ~15% of the import.
So compiled Sugar (P3) cannot touch the big buckets — its ceiling is the BODY
share (~1.2 s of ~7.1 s here), matching the "if registration dominates"
branch of the lever mapping above: P3's win is a sliver, and **P4 (zygote /
pre-registration) is the only lever that reaches the 51% GI bucket wholesale.**
The top consumers are PyGObject's Python-side introspection doing the
registration work (`gi/docstring.py::_generate_callable_info_doc` 0.37 s,
`gi/types.py::_setup_methods` 0.26 s self / 0.98 s cum, `mro`, vfunc-conflict
scan, `gi/module.py::__getattr__` 2.46 s cum) — i.e. per-import wrapper
generation, which .pyc compilation does not remove.

**Method note:** the step's automatic split-hint reported "registration-ish
rows=0 of 19 timed rows" because it grepped for `*register*` function names;
the registration cost actually surfaces under gi introspection frame names.
The human read of the profiles above is the verdict, per the step's own
contract ("the verdict is the agent's analysis of the evidence").

## Reproducibility

`workshop/reports/d1-bucket-analysis-2026-12-16/buckets.py` (stdlib python3; point `CAPDIR` at the C4 capture
dir; needs the three v0.122 source trees for REG detection — paths in the script header) +
`d1-output.txt` (full raw output). Identity check and root-tree listing are in the script.
