# Import cost — where PyGObject pulls in asyncio + lazy-import patch draft

Date: 2026-12-08. Lane: apps (Hermes, single agent). Owner: Corey McGuire.
Hardware: OLPC XO-1 (AMD Geode LX, i586, no SSE), host 192.168.3.152.
Desk work done while modern attempt 12 builds (DEDICATED=1). Nothing on the XO touched.

## TL;DR
- `gi._gi`'s C-module init **eagerly imports asyncio**: `gimodule.c:2438` calls
  `pygi_async_register_types()` (`gi/pygi-async.c:573`), which runs
  `PyImport_ImportModule("asyncio")` at **pygi-async.c:605** just to cache two attributes.
  That drags in asyncio → base_events → concurrent.futures → logging → traceback →
  _colorize ≈ **1.77 s cumulative** on the Geode (~36% of the import phase).
- The cached attributes are consumed in only three places — `async_result`,
  `async_exception`, and the `gi.Async` constructor — i.e. **only when an app actually
  creates/awaits an async-GIO task**. A plain window never does, so for hello-window and
  most Sugar activities the import is pure waste.
- **Lazy-import patch drafted below (NOT applied).** Defers the whole asyncio subtree to
  first `gi.Async` use. Expected win: up to ~1.5–1.8 s off modern import time.
- Ranked next five startup costs: table in §3. `LD_DEBUG=statistics` (to name the import
  tail) is deferred to item 3 per the owner's note.

## 1. Where PyGObject imports asyncio (root cause)

Call chain (python-gobject 3.54.5, modern tree build dir on smarty):

```
import gi._gi
  └─ PyInit__gi                        gi/gimodule.c
       └─ pygi_async_register_types()  gi/gimodule.c:2438
            └─ PyImport_ImportModule("asyncio")        gi/pygi-async.c:605
                 caches  asyncio.InvalidStateError     gi/pygi-async.c:610
                         asyncio._get_running_loop     gi/pygi-async.c:614
                         contextvars (PyPy only)       gi/pygi-async.c:618
```

`pygi_async_register_types()` runs once at `_gi` module init and imports asyncio only to
cache two attributes. Those attributes are read in exactly three functions:

| use site        | function           | attribute                   |
|-----------------|--------------------|-----------------------------|
| pygi-async.c:87 | `async_result`     | `asyncio_InvalidStateError` |
| pygi-async.c:110| `async_exception`  | `asyncio_InvalidStateError` |
| pygi-async.c:266| `gi.Async` ctor    | `asyncio_get_running_loop`  |

All three only execute when an app builds/awaits a `gi.Async` task (async GIO). The
hello-window measurement never does — so the ~1.77 s asyncio subtree is 100% avoidable
for it. This matches the breakdown's importtime
(`workshop/reports/apps-startup-breakdown-2026-12-07.md`):

```
import time:   2234540 |    2314590 | gi.repository.Gtk   <- typelib load, 2.23s self
import time:     14900 |    2064722 | gi
import time:     32579 |    1826274 |   gi._gi
import time:     10217 |    1774162 |     asyncio              <- eager import fires here
import time:     36809 |    1564462 |       asyncio.base_events
import time:      6243 |    1052274 |         concurrent.futures
import time:     20770 |    1037333 |           concurrent.futures._base
import time:     89601 |    1016564 |             logging
import time:     26332 |     750818 |               traceback
import time:    284159 |     577683 |                 _colorize (3.14 colored-traceback C module)
```

Reading: the Gtk-3.0 typelib load + libgtk mapping is ~2.23 s self; the asyncio subtree
under `gi._gi` is ~1.77 s cumulative. These are sequential (gi/_gi imported first, then
the Gtk typelib), so together ≈ 4.0 s of the ~4.4 s import phase.

## 2. Lazy-import patch draft (NOT applied)

Idea: drop the eager import; import asyncio on first `gi.Async` use and cache the two
attributes then. Upstream-able as "don't import asyncio until the Async type is used."

```diff
--- a/gi/pygi-async.c
+++ b/gi/pygi-async.c
@@ static PyObject *asyncio_InvalidStateError = NULL;
@@ static PyObject *asyncio_get_running_loop = NULL;
+
+/* Lazily import asyncio and cache InvalidStateError / _get_running_loop.
+ * Defers the ~1.7 s asyncio stdlib subtree until the gi.Async type is
+ * actually used; a plain GTK window never triggers it. */
+static int
+_pygi_ensure_asyncio (void)
+{
+    if (asyncio_get_running_loop != NULL)
+        return 0;                     /* already cached */
+    PyObject *asyncio = PyImport_ImportModule ("asyncio");
+    if (asyncio == NULL)
+        return -1;
+    asyncio_InvalidStateError =
+        PyObject_GetAttrString (asyncio, "InvalidStateError");
+    asyncio_get_running_loop =
+        PyObject_GetAttrString (asyncio, "_get_running_loop");
+    Py_DECREF (asyncio);
+    if (asyncio_InvalidStateError == NULL ||
+        asyncio_get_running_loop == NULL)
+        return -1;
+    return 0;
+}

 int
 pygi_async_register_types (PyObject *module)
 {
     ...
-    /* DELETE the eager import block, pygi-async.c:605-616:
-    asyncio = PyImport_ImportModule ("asyncio");
-    if (asyncio == NULL) { return -1; }
-    asyncio_InvalidStateError =
-        PyObject_GetAttrString (asyncio, "InvalidStateError");
-    ...
-    asyncio_get_running_loop =
-        PyObject_GetAttrString (asyncio, "_get_running_loop");
-    Py_DECREF (asyncio);
-    */
     ... keep PyModule_AddObjectRef (module, "Async", &PyGIAsync_Type) ...
     ... move the PyPy contextvars block (:618) behind _pygi_ensure_asyncio() too ...
     return 0;
 }
```

Then add a one-line guard at the top of each of the three consumers, e.g.:

```c
 static PyObject *
 async_result (PyGIAsync *self)
 {
+    if (_pygi_ensure_asyncio () < 0)
+        return NULL;
     if (!self->result && !self->exception) {
         PyErr_SetString (asyncio_InvalidStateError,
                          "Async task is still running!");
```

(same guard in `async_exception`, and in the `gi.Async` constructor immediately before the
`asyncio_get_running_loop` call at pygi-async.c:266.)

Notes / risks for the architect:
- **Thread-safety:** the guard is a plain NULL check; two concurrent first-uses could
  double-import. CPython's import lock makes that benign, but a once-flag would harden it.
- **PyPy:** the `contextvars` import (:618) can move behind the same helper.
- **Not applied here.** It's a C patch to a buildroot package; land it only as a buildroot
  patch (e.g. `python-gobject/000X-lazy-asyncio.patch`) after owner approval + re-measure.
- **Verification after landing:** `python3 -X importtime /tmp/hello-window-breakdown.py`
  should show asyncio gone from the `gi._gi` subtree; expect import phase to drop ~1.5–1.8 s.

## 3. Ranked list — next five startup costs (modern, from the breakdown)

| # | Cost | Time | Share of 5990 ms draw | Kind |
|---|------|------|-----------------------|------|
| 1 | `gi.repository.Gtk` — Gtk-3.0 typelib load + libgtk-3/libgobject-2.0 mapping | 2.23 s self / 2.31 s cum | ~37% | import — hard floor; only deferred/lazy Gtk import or GTK4 helps |
| 2 | asyncio stdlib subtree (eager import by `gi._gi`) | 1.77 s cum | ~30% | import — **lazy-import patch drafted (§2)** |
| 3 | `Gtk.Window()` construction (window stage) | +970 ms | 16% | stage — next-biggest non-import cost |
| 4 | Entry / runtime init | +470 ms | 8% | stage — Python interp + script start |
| 5 | Import-phase tail (below importtime top-10) | ~0.4–0.9 s | ~7–15% | import — needs `LD_DEBUG=statistics` (item 3) to name modules |

`show_all` (+70 ms) and `draw` (+40 ms) are negligible. Items 1, 2, 5 are the import phase
(~4.0 s of hot blocks + tail); items 3, 4 are the window/entry stages. Classic is 4.6×
faster to first draw (1290 vs 5990 ms) — expected for GTK2/Py2.7 vs GTK3/Py3.14 typelibs.

After the §2 patch lands, the ranked order becomes: Gtk typelib (2.2 s, hard floor) →
import tail (needs LD_DEBUG) → window stage (0.97 s) → entry (0.47 s).

## Provenance
- Source read-only on smarty: `~/Build/Apps/buildroot/output/xo1-modern/build/python-gobject-3.54.5/gi/`
  (`gimodule.c`, `pygi-async.c`). Nothing modified, no build touched.
- Cost numbers: `workshop/reports/apps-startup-breakdown-2026-12-07.md` (Instruction 9, Part 1).
- `LD_DEBUG=statistics` on the XO deferred to item 3 per the owner's note.