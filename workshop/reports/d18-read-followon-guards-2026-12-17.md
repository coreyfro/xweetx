# D18 (A-85): Read load-error-path follow-on guards — patch 0002 + extended unit test, under `ask`

**Status: proposed under `ask` 2026-12-17 (this run). Not into any image before v0.1.**
Stacks on D16's patch 0001; the pair (0001 + 0002) is option (a) of the D16 report
(`workshop/reports/d16-read-update-toc-guard-2026-12-16.md`, "The scope finding").

## What was delivered

1. **`patches/ask/sugar-activity-read-0002-followon-load-error-guards.patch`** — the
   same one-line `hasattr(self, '_model')` guard as 0001, at the three follow-on
   crash sites of the failed-load flow (git-format patch vs the v124 tree carrying
   0001; pre-image blob `34f168e` = 0001's post-image, so the stack is wired).
   Placeholder identity (`XWEETX project <xweetx@local>`); no Signed-off-by.

   | # | method (evinceadapter.py) | guard | reached from `_load_document` at |
   |---|---|---|---|
   | 1 | `update_toc` :274 | (patch 0001 — returns False + logs) | readactivity.py:1045 |
   | 2 | `connect_page_changed_handler` :271 | return before `_model.connect` | readactivity.py:1046 |
   | 3 | `load_metadata` :142 | metadata set, then return before `_document`/`_model` | readactivity.py:1047 |
   | 4 | `get_current_page` :109 / `set_current_page` :112 | return 0 / return before `_document`+`_model` | readactivity.py:1053 |

   Note on the board row's wording ("readactivity.py's three follow-on crash
   sites (272, 147/154, 112-117)"): the line numbers are **evinceadapter.py**
   methods; they are *called from* readactivity.py's `_load_document`. Nothing in
   readactivity.py changes — option (a) keeps the blast radius evinceadapter-only,
   no API/contract change (option (b), the `_load_document` bail-out, remains the
   architect's if preferred; bigger contract impact across the four adapters).

2. **`tools/test-update-toc-guard.py` extended to 10 cases** covering all four
   sites: per site, the no-`_model` case must return its safe default without
   raising (site 1 `False`; site 2/3/4 `None`/`0`), plus happy-path cases proving
   the guards change nothing when a model exists (update_toc False/True + job
   scheduling, page-changed connect, sizing-mode apply, page get/set/clamp).

## Verification (both directions, 2026-12-17)

* **Fresh v124 clone** (local clone of the D16 pristine tree, tag `v124`):
  `git apply --check` 0001 OK → `git am` 0001 OK → `git am` 0002 OK (stacks
  clean) → `py_compile` OK → patched file carries exactly **5** guards
  (1×0001 + 4×0002) → extended test **10/10 PASS, rc=0**.
* **Negative evidence — the test bites:**
  * pristine v124: **5 FAIL** (site 1 K15 case + all four follow-on no-model
    cases), rc=1;
  * 0001-only tree: **exactly the 4 follow-on cases FAIL**, rc=1 — this is D16's
    scope finding demonstrated: 0001 alone moves the AttributeError one-to-three
    lines later, outcome unchanged.
* Harness note: the site-3 happy-path fixture sets `_view`/`_scrolled` (MagicMock)
  because `EvinceViewer.__new__` skips `__init__`; the real object always has
  both before any load (they are constructor-set), and `hasattr(self._view, …)`
  inside `load_metadata` evaluates `self._view` itself, so an unset `_view` would
  raise in the harness but never in production. First draft of the case hit
  exactly that and was fixed before any evidence was recorded.

## Out of scope (carried from the D16 report, unchanged)

* The bookmark loop (readactivity.py:1030-1043) calls `_get_screenshot()` —
  reachable only when bookmarks already exist for the failed document.
* `get_pagecount`/nav-button `get_n_pages` paths — unverified reachability.
* `update_metadata` (:172+) also touches `_model`, but it is not on the
  failed-load path (note only).

## Path into an image (if approved)

Same as D16: the patches go into `package/sugar-activity-read/` with `.mk` patch
lines (the other activities' shape) and ride the next v0.2-line rebuild — after
the architect rules on the pair and, per the current queue, after the O12/K14/K15
card cycle. `patches/ask/` is read by no build tooling.

## Provenance

- Source: sugarlabs/read-activity tag v124 (`.mk` pin; D16's fresh GitHub clone,
  reused this run — tree verified clean at `v124`).
- Evidence: `workshop/reports/k15-read-pdf-validation-2026-12-16.md` (the crash);
  `workshop/reports/d16-read-update-toc-guard-2026-12-16.md` (the scope finding).
- Task: A-85 queued D18 ("D16 extended per its report: the same one-line guard at
  the three follow-on crash sites; the headless test covers all four; stays in
  `patches/ask/`").