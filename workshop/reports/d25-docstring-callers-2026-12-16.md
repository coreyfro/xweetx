# D25 — Who forces PyGObject's docstrings at import time? (2026-12-16/17)

Task: A-94 / workshop/TASKS.md D25 — "D1's card profile shows
`gi/docstring.py::_generate_callable_info_doc` at 0.37 s inside a 7 s import,
though PyGObject builds them lazily (on `__doc__` access). Find the caller …
propose the smallest fix under `patches/ask/` with the saving it measures there."

**Answer up front:** the caller is **CPython 3.14's `classmethod()`/`staticmethod()`
constructors**, which read the wrapped object's `__doc__` eagerly. For a GI info
object that attribute read hits `_base_info_getattro()` in `pygi-info.c`, which
synchronously calls `gi.docstring.generate_doc_string()` →
`_generate_callable_info_doc()` — the full signature string, uncached.
`gi/types.py` wraps *every* method in one of those descriptors at class-creation
time, so every class created during `from gi.repository import …` pays its whole
method-docstring bill at import. It is not sugar3 code, not a decorator copying
`__doc__`, not `inspect`. A-94's "PyGObject builds them lazily" premise holds for
*direct* reads only — class setup forces them eagerly.

Fix proposed under `patches/ask/` (awaiting approval): suppress generation while
the three descriptor factories run. Measured on the desk target tree:
**411 → 109 import-time generations (−73%), 1.367 s → 1.311 s (−4.1%)**, with
docstrings byte-identical when read (deferred to first access, never lost).

## 1. Evidence ladder (desk, xo1-v02chat target tree, qemu-i386)

Probes: `~/Build/Apps/scratch/d25-docstrings/{src,run}/d25-probe{2,4,5,6}.py`,
`d25-correct.py`, `d25-verify.sh` (kept for re-verification).

1. **Isolation** (probe2): on a live `GLib.MainLoop` method info `mi`:
   `classmethod(mi)` → exactly 1 generation, and it is `mi`'s own doc;
   `staticmethod(mi)` → 1; plain Python function wrapped → 0; creating a GObject
   subclass (`class Sub(Gtk.Button)`) → 0. So the trigger is the descriptor
   *constructor*, not class creation, not subclassing.
2. **Host cross-check**: smarty host (CPython 3.14.7 + PyGObject 3.58.0, both
   newer than the target's 3.14/3.54.5) shows the identical behavior → this is
   CPython-3.14-era behavior, still live upstream, not target-specific.
3. **Snapshot behavior**: the descriptor keeps what the constructor read; a later
   `bound.__doc__` returns the same string without regenerating (host probe).
   Where the snapshot is empty/absent, reads regenerate identically (§3).
4. **Phase breakdown** (probe5, one import of GLib+Gtk+sugar3.activity+
   sugar3.graphics.toolbarbox, unpatched tree): GLib **51**, Gtk **344**,
   sugar3.activity **13**, sugar3.graphics.toolbarbox **3** = **411 generations**.
5. **sugar3 is innocent**: its 16 hits are first-access base-class wrapper
   creations (same `_setup_methods` path); sugar3's own code never touches
   `__doc__` (no hits attributable to sugar3 statements in the stack trace).

Call sites in `gi/types.py` (3.54.5):

| site | line | what it builds |
|---|---|---|
| `MetaClassHelper._setup_methods` | 52 / 54 | `classmethod(info)` constructors, `staticmethod(info)` non-methods |
| `MetaClassHelper._setup_class_methods` | 66 | `classmethod(info)` per class-struct method |
| `StructMeta.__init__` | 346 | `cls.__new__ = staticmethod(info)` for boxed `new` |

## 2. The fix

`patches/ask/python-gobject-0002-suppress-docstring-generation-during-class-setup.patch`

Adds a `_quiet_docstrings` context manager to `gi/types.py` (swaps
`docstring._generate_doc_string_func` for `lambda info: ""` inside the block,
restores after) and wraps the three descriptor factories above. Python-only, no
C change, no API change.

Verification (all on smarty):

- Applies clean on pristine pygobject-3.54.5 (`patch -p1` dry-run + real apply);
  compiles under the target's own Python 3.14 via qemu (`py_compile`, doraise).
- Functional test: hardlink copy of the xo1-v02chat target rootfs with the
  patched `types.pyc` swapped in (`modtarget/`); the full workload imports clean
  (GLib, Gtk, sugar3.activity.activity, sugar3.graphics.toolbarbox).

## 3. Measured savings (desk = qemu-i386 emulation of the i586 target tree)

| | gens during import | wall time, 5 runs |
|---|---|---|
| unpatched | 411 | 1.345 / 1.359 / 1.361 / 1.366 / 1.406 s (mean 1.367) |
| patched | **109 (−73%)** | 1.284 / 1.299 / 1.313 / 1.325 / 1.336 s (mean 1.311, −4.1%) |

The distributions do not overlap (unpatched min > patched max) → the delta is
real, not qemu noise. The delta isolates docstring work: both runs carry the
identical counting hook.

**Correctness (the part that matters):** sampled method `__doc__` strings are
byte-identical between patched and unpatched trees — 8 methods across GLib/Gtk
(`MainLoop.run`, `Button.new`, `Label.set_text`, `Entry.get_selection_bounds`,
`Adjustment.set_value`, `Widget.show`, `Box.pack_start`; `MainLoop.run` is
`None` in both — correct, it has no generated doc in either tree). The quiet
window only empties the constructor-time snapshot; real `__doc__` reads
regenerate the full signature on demand (verified: a direct info read after
import still generates 1 and returns the same string as unpatched). So docstrings
are **deferred to first access, not lost**. `help()`/pydoc on GTK methods pays
generation at first read instead of at import.

**Card mapping (projection, not measured — card lane frozen per A-96):** D1's
card profile put the whole docstring slice at 0.37 s of a ~7 s import; removing
73% of the work ≈ **up to ~0.27 s (~4%) on card**. Consistent with the desk
ratio (desk docstring delta 0.056 s × the ~5× desk→card slowdown of this
workload ≈ 0.28 s).

## 4. Residuals — follow-up candidates (not covered by the minimal fix)

The patched tree still generates 109 during import (probe6):

- **80 = `get_axis` / `get_coords` / `get_root_coords` / `get_state` × 20 each**
  (GdkDevice-family methods) — a separate eager path with a clean ×20 pattern;
  worth its own hunt if the architect wants import-time docstring work at zero.
- ~29 one-offs/two-offs: `signal_handler_disconnect` ×2, `get_selection_bounds`
  ×2, `get_visible_range` ×2, plus singles (`color_parse`,
  `translate_coordinates`, `iter_*`, `get_surrounding`, …) — likely overrides /
  vfunc / property paths.

All 109 are `FunctionInfo`; none come from the three patched sites.

## 5. Zygote overlap (A-98 context)

With D26/N25's zygote, this whole import becomes a once-per-session cost (the
zygote parent pays it, every activity fork inherits it). The patch still helps:
the shell's own import, the zygote's startup, and any non-zygote launch path.
Complementary, not redundant.

## 6. Measurement pitfalls found this run (cost two wrong numbers — recorded)

1. **sys.path[0] shadowing**: running a probe script from inside
   `~/Build/Apps/scratch/d25-docstrings/src/` puts that dir first on sys.path;
   the extracted `src/gi/` source tree then shadows site-packages `gi`, and the
   probe silently measures the wrong code (produced a false "patched = 411").
   Run probes from a neutral directory (`run/`).
2. **Counter blinding**: an instrumentation wrapper that restores the *raw*
   generator in `finally` instead of the hook it replaced removes the counter
   mid-run and yields a false "generations = 0". Save/restore the exact object
   you replaced (the `_quiet_docstrings` manager in the patch does this
   correctly — it saves whatever is current, including another tracer).

## 7. Decision asked of the architect

- Approve the patch? If yes → move to `patches/global/python-gobject/`
  (buildroot's `BR2_GLOBAL_PATCH_DIR` picks it up automatically on the next
  build; verified xo4-v02 config carries the variable).
- Want the residual 109 chased (the ×20 GdkDevice pattern first)?
- Note the trade-off is softer than it looks: nothing observable changes —
  docs regenerate identically on read; only *when* they're generated moves.