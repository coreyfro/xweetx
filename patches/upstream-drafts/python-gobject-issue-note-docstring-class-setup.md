# PyGObject issue draft (DRAFT for the owner to review and send — never the agent)

Recipient: GNOME GitLab **pygobject** (https://gitlab.gnome.org/GNOME/pygobject) —
the patch touches `gi/types.py` only. Added 2026-12-16 per **A-99** ("an upstream
draft is cheap and correct": add the draft, owner sends, no Signed-off-by).

## The issue text (paste-ready)

**Title:** Suppress docstring generation during class setup (`gi/types.py`)

**Body:**

Since CPython 3.10, the `classmethod()`/`staticmethod()` constructors read and
snapshot the wrapped object's `__doc__` into the descriptor (measured here on
3.14; a 3.14.7 host cross-check shows identical behaviour, so this is
CPython-era behaviour, not target-specific). For GI info objects that attribute
read goes through `_base_info_getattro()` (pygi-info.c), which synchronously
calls `gi.docstring.generate_doc_string()` → `_generate_callable_info_doc()`:
the full signature string, built once per method and never cached.
`gi/types.py` wraps every method in one of those descriptors at class-creation
time (`_setup_methods`, `_setup_class_methods`, and `StructMeta.__init__` for
boxed `new`), so a plain `from gi.repository import GLib, Gtk` plus an
application generates hundreds of docstrings nobody asked for — 411 generations
on our XO-1 target tree (Python 3.14, PyGObject 3.54.5, desk trace under
qemu-i386), and on the card this is the single largest slice of a ~7 s cold
import: 0.37 s inside `_generate_callable_info_doc`. None of it is needed until
something actually reads a method's `__doc__`.

The attached patch suppresses generation while the three descriptor factories
run: the snapshots taken there come out empty and the import pays nothing.
Direct `info.__doc__` and class `__doc__` reads still generate on demand after
import. Desk-measured (target tree under qemu-i386, non-overlapping runs):
411 → 109 import-time generations (−73%), 1.367 s → 1.311 s (−4.1%); card
projection up to ~0.27 s off the 0.37 s slice (~4% of the import). The
residual 109 are `FunctionInfo` docstrings that do not come from the three
patched sites (a separate repeated-GdkDevice pattern, not addressed here).

## Provenance

Byte copy of `patches/ask/python-gobject-0002-suppress-docstring-generation-
during-class-setup.patch` (the live build patch; D25). Clean apply on pristine
PyGObject 3.54.5; correctness verified in D25 — docstrings byte-identical on
read after the patch (report: `workshop/reports/d25-docstring-callers-2026-12-16.md`,
A-94/A-99). Rides N25 (v02zy flavor), NOT v0.1, per A-99.

## Notes for the owner (before sending)

- **Numbers:** the body above quotes the final D25-report measurements
  (411→109, −4.1%). The patch header's own blurb quotes an earlier, more
  optimistic set (411→0, ~6.5%) — reconcile or trim the blurb if you resend
  the patch with your own cover letter.
- **CPython citation:** A-99 phrases the cause as "CPython 3.10+"; our desk
  and host traces are both on 3.14 (3.14.7). If you want a specific CPython
  issue/PR cited in the report, verify which change made the constructors
  snapshot `__doc__` first — the 3.10 `__wrapped__` addition and the 3.13
  removal of chained classmethod descriptors (gh-89519) are related
  descriptor changes, but neither is confirmed here as *the* change.
- **Identity:** the patch header already carries `XWEETX project
  <1592183+coreyfro@users.noreply.github.com>` — adjust the sender if you prefer.
- **No Signed-off-by** in the draft; the DCO is yours to certify (standing
  rule: agents never send anything upstream, README D15/A-83).