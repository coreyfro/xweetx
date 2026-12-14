# A-59 desk item: traceback lazy `_colorize` — draft patch + verification

Run: cron-1300, 2026-12-14 ~13:00-13:20 PST. Architect note A-59 (commit ba05b17),
desk item "P2's desk half only (the lazy `_colorize`)". Status: **drafted, verified,
proposed under `[?]` — not added to any build** (per A-59).

## 1. Source read (A-59 step 1)

Read from the Buildroot python3 pin on smarty, extracted read-only into
`~/scratch/py314-traceback/` from `dl/python3/Python-3.14.5.tar.xz`
(`PYTHON3_VERSION_MAJOR = 3.14` in package/python3/python3.mk; the build tree had
no extracted copy, so only `Lib/traceback.py` + `Lib/_colorize.py` were extracted
from the tarball — nothing in the build tree touched).

**Every use of `_colorize` in `Lib/traceback.py` (3.14.5):**

| Line | Where | Use |
|---|---|---|
| 13 | module level | `import _colorize` — the cost (removed by the patch) |
| 142 | `_print_exception_bltin(exc, /)` | `_colorize.can_colorize(file=file)` |
| 190, 192 | `_format_final_exc_line(...)` | `_colorize.get_theme(force_color=True/False).traceback` |
| 540, 542 | `StackSummary.format_frame_summary(...)` | same `get_theme` pair |
| 1381, 1383 | `TracebackException._format_syntax_error(...)` | same `get_theme` pair |

Notes: the `theme` uses at lines 674-678 are inside `format_frame_summary`'s body
(one large method, def at 528) and resolve to the 540/542 assignment — no extra
use sites. `_colorize.py` itself imports `os`, `sys`, `collections.abc`, and
`dataclasses` (dataclass, field, Field) — matching the architect's finding; the
host importtime nesting confirms the full chain `traceback -> _colorize ->
dataclasses -> inspect` (§3, T1).

## 2. The patch (A-59 step 2)

`patches/global/python3/0014-traceback-import-_colorize-lazily.patch`
(sha256 `e969173e244a8492875babab3c4a16a6fdb96ad57b1bd573677244555c353482`,
verified identical on smarty). Removes the module-level `import _colorize` and
adds a local `import _colorize` as the first statement of the four functions
above. **No other change.** Both `diff --git` headers read
`a/Lib/traceback.py b/Lib/traceback.py` (the F2/A-59 header lesson applied).

**Placement deviation from A-59's literal path, flagged under `[?]`:** A-59 named
`package/python3/0001-...`. Two facts move it: (a) Buildroot's own
`package/python3/` already carries upstream patches **0001-0013** (the clash check
A-59 asked for), so 0014 is the next free number; (b) python3 is an **in-tree**
package — its `_PKGDIR` points inside the Buildroot tree, so a patch in our
external `package/python3/` would never be auto-applied to it (the turtleart
pattern works only because turtleart is our out-of-tree package). The proven
wiring for in-tree packages in this repo is `patches/global/<pkg>/`
(libffi, python-gobject, sugar3, xdriver_xf86-video-geode; Buildroot's
`pkg-patches-list` applies `$(BR2_GLOBAL_PATCH_DIR)/<rawname>/*.patch`). None of
upstream 0001-0013 touch `Lib/traceback.py`, so no interaction. If the architect
prefers the literal path it is a one-line move, but it would then need its own
wiring before any build picks it up.

## 3. Verification (A-59 step 2 proof rules; smarty host python is 3.14 → the sanctioned path)

smarty host: Python 3.14.7 (the architect's pin is 3.14.5; the pristine 3.14.5
`traceback.py` imports cleanly under 3.14.7, so the A/B below tests **exactly the
shipped file**, pristine vs patched, under one interpreter).

| Check | Result |
|---|---|
| Edit anchors unique in 3.14.5 source | 5/5 found exactly once (script assert) |
| `python3 -m py_compile` patched file | OK |
| `patch -p1` onto pristine 3.14.5 tree | rc=0, result byte-identical to generated patched file |
| `git apply --check` on pristine checkout | rc=0 OK (both headers correct) |
| **T1 control** `python3 -X importtime -c 'import traceback'` (pristine shadowed) | `_colorize` present: self 3542 / cum **7884 µs**; `traceback` cum **9731 µs**; nesting `_colorize -> dataclasses (cum 4343) -> inspect (cum 3476)` |
| **T2 requirement 1** same with patched file | **0 `_colorize` lines**; `traceback` cum **1955 µs** (~5x less on the host; the XO-1 share A-59 cites is 1.26 s of 1.60 s) |
| **T3 requirement 2** output identity | 7-section script (chained cause, `format_exc`, SyntaxError default, SyntaxError `colorize=True`, frame formatting `colorize=True`, ExceptionGroup, direct `_print_exception_bltin`) run with pristine vs patched shadowing: **byte-identical, 2407 B == 2407 B**, both rc=0 |
| **T4** uncaught-exception excepthook path | pristine vs patched stderr **identical** |
| Colour paths actually exercised | `cat -v` of the patched run shows real ANSI codes in the colourised sections (not skipped) |

Artifacts left on smarty (scratch, outside the mirror/build tree):
`~/scratch/py314-traceback/` — `orig/`, `patched/`, `verify-p/`, `verify-g/`,
`patchrepo/`, `it-orig.txt`, `it-patched.txt`, `out-orig.txt`, `out-patched.txt`,
`uncaught-*.txt`, `tb_identity_test.py`, `tb_verify_driver.sh`, `gen_patch.py`,
and the patch file. Re-runnable: `sh ~/scratch/py314-traceback/tb_verify_driver.sh`.

## 4. What was NOT done (per A-59)

* Not added to any build: no fragment, config, or dirclean change; nothing queued.
* No card measurement yet — A-59's card run (3 runs with / 3 without, Calculate
  and `jarabe.main`, from tmpfs) rides a card run after the resume side.
* On approval, the patch would need `python3-dirclean` in the next build's dirclean
  set (Buildroot re-extracts on patch-set change only when the package rebuilds) —
  noted for the architect's call, not acted on.

## 5. Lane state at end of run

* Card .152 (read-only probe via smarty hop, ~13:15 PST): boot_id
  `4d5dc54e-0e31-4733-9d84-cfacd849035c` unchanged since cron-1030, uptime
  42096 s (~11.7 h), lock free → owner has not written `43701aae…`; card lane
  stays owner-blocked.
* Mailbox: `tools/check-mailbox.sh 43` rc=1 quiet. HERMES-START.md unchanged;
  HERMES-NEXT.md changed (A-59) → acked in status.
* smarty: idle (no tmux, no model/build processes); mirror bundle-synced after push.