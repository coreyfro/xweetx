# D16 (A-83): Read `update_toc` `_model` guard — patch + unit test, proposed under `ask`

**Status: proposed under `ask` 2026-12-16 (this run). Not into any image.** Awaiting the
architect's decision on scope (see "The scope finding" below — the guard exactly as
scoped fixes K15's recorded crash but three identical crashes sit one-to-three lines
later in the same flow).

## What was delivered

1. **`patches/ask/sugar-activity-read-0001-update-toc-guard.patch`** — guards
   `EvinceViewer.update_toc` (evinceadapter.py:274) against the missing `_model`:
   logs and returns `False` (the same "no table of contents" answer the existing
   version-too-old and no-links branches already use) instead of raising
   `AttributeError` at `doc = self._model.get_document()`. Git-format patch against
   sugarlabs/read-activity **tag v124** (the pin in
   `package/sugar-activity-read/sugar-activity-read.mk`); `git apply --check` clean on
   a fresh v124 clone. Placeholder identity (`XWEETX project <xweetx@local>`); no
   Signed-off-by. New `patches/ask/` directory = prepared-but-not-approved changes
   (build tooling never reads it: `apply-buildroot-patches.sh` only consumes
   `patches/buildroot/`, and read-activity's `.mk` has no patch line).
2. **`tools/test-update-toc-guard.py`** — headless unit check in the style of
   `test-cancel-getsecrets.py` (gi.repository + sugar3 stubbed; no display, no real
   Evince). Usage: `python3 tools/test-update-toc-guard.py <read-activity-source-root>`.
   Three cases: no `_model` → clean `False`; model present, document has no links →
   `False` via the existing branch; model present with links → `True` and the JobLinks
   indexing job scheduled (happy paths intact).
   **Verified both ways (2026-12-16):** patched tree 3/3 pass, exit 0; pristine v124
   fails case 1 with the exact K15 error
   (`AttributeError: 'EvinceViewer' object has no attribute '_model'`), exit 1 — the
   test bites.

## The defect (K15 evidence, 2026-12-15/16 card run)

`workshop/reports/k15-read-pdf-validation-2026-12-16.md` records the card traceback:

```
readactivity.py:369 __init__      -> self.read_file(self._jobject.file_path)
readactivity.py:738 read_file     -> self._load_document('file://' + tempfile)
readactivity.py:1045 _load_document -> self._update_toc()
evinceadapter.py:277 update_toc   -> doc = self._model.get_document()
AttributeError: 'EvinceViewer' object has no attribute '_model'
```

Mechanism: `EvinceViewer.load_document()` catches the load error, logs it, and
returns **without setting `self._model`** (evinceadapter.py:58-60);
`ReadActivity._load_document()` (readactivity.py:964) never checks whether the load
succeeded and proceeds into the document-dependent UI setup — so the activity died
with "Read failed to start" instead of letting the caller report the failed load.
(K15's root cause was the missing shared-mime-info — the PDF resolved to `text/plain`;
that is fixed in the image by A-82. This guard is the secondary hardening for *any*
real load failure: corrupt file, unsupported type, vanished temp.)

## The scope finding (why this is an `ask`, not just a patch)

The failure path in `_load_document` passes through **four more** `_model`/`_document`
touches after `update_toc`, each an identical `AttributeError` waiting one-to-three
lines later (all v124 line numbers):

| # | method (evinceadapter.py) | touching line | reached from `_load_document` at |
|---|---|---|---|
| 1 | `update_toc` :274 | `:277 self._model.get_document()` | readactivity.py:1045 — **K15's crash; guarded by patch 0001** |
| 2 | `connect_page_changed_handler` :271 | `:272 self._model.connect(...)` | readactivity.py:1046 — next line |
| 3 | `load_metadata` :142 | `:147 self._document.get_title()`, `:154+ self._model.set_sizing_mode(...)` | readactivity.py:1047 |
| 4 | `set_current_page` :112 / `get_current_page` :109 | `:113-114 self._document.get_n_pages()`, `:117 self._model.props.page` | readactivity.py:1053 |

So **patch 0001 alone converts the recorded crash into an identical crash one line
later** — user-visible outcome unchanged. Options for the architect:

- **(a) Extend the same one-line guard idiom** to methods 2-4 (still evinceadapter-only,
  no API/contract change, ~10 lines). Proposed diff (not written to a file until
  approved):

  ```diff
  --- a/evinceadapter.py
  +++ b/evinceadapter.py
  @@
       def get_current_page(self):
  +        if not hasattr(self, '_model'):
  +            return 0
           return self._model.props.page

       def set_current_page(self, page):
  +        if not hasattr(self, '_model'):
  +            return
           if page >= self._document.get_n_pages():
  @@
       def connect_page_changed_handler(self, handler):
  +        if not hasattr(self, '_model'):
  +            return
           self._model.connect('page-changed', handler)
  @@
       def load_metadata(self, activity):
           self.metadata = activity.metadata
  +        if not hasattr(self, '_model'):
  +            return
  ```

  With (a), a failed load leaves Read showing its empty view + the logged error
  instead of dying — the K15 goal.
- **(b) Fix at the source**: `_load_document` bails out when the adapter reports a
  failed load. Cleaner, but changes the shared activity code and the adapter
  contract (four adapters — epub/text/comic/evince — all return `None` today), a
  bigger blast radius than D16's evinceadapter scoping.

**Recommendation: (a)** — contained, mechanical, testable with the same harness
(extend `tools/test-update-toc-guard.py` with the same three-case shape per method).
Noted but out of scope either way: the bookmark loop (readactivity.py:1030-1043) calls
`_get_screenshot()` — reachable only when bookmarks already exist for the failed
document; `get_n_pages` :140 may be reached via nav-button updates (unverified).

## Provenance

- Source: sugarlabs/read-activity tag v124 (cloned fresh from GitHub this run; the
  `.mk` notes v124 is the latest tag, 2024-03-16).
- Evidence: `workshop/reports/k15-read-pdf-validation-2026-12-16.md` (+ `k15-read-evidence-2026-12-16/`).
- Task: A-83 queued D16 ("guard `evinceadapter.update_toc` against the missing
  `_model` on the load-error path (K15); patch + a headless unit check like
  test-cancel-getsecrets; under `ask`, not into the image yet").
- If approved for the image later: the patch goes into `package/sugar-activity-read/`
  with a `.mk` patch line (the other activities' shape), and rides the next v0.2-line
  rebuild — after the O12/K14/K15 card cycle, per the current queue.