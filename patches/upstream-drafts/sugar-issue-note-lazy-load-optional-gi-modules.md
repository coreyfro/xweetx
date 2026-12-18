# Sugar issue draft — lazy-load the optional GI modules (DRAFT for the owner to review and send — never the agent)

Recipient: GitHub **sugarlabs/sugar** (the Sugar monorepo; our `sugar3` buildroot package
builds from its `v0.122` tag) — the patch touches `src/jarabe/main.py`,
`src/jarabe/view/palettes.py` and `src/jarabe/view/viewhelp.py`. Added 2026-12-17 per
**D34 / A-109** ("upstream drafts for sugar 0001-0004 … the owner sends"). Patch:
`sugar-0001-load-view-source-view-help-and-keyboard-module-when-used.patch`.

## The issue text (paste-ready)

**Title:** Shell fails to start when any optional GI library (WebKit2 / GtkSource / Xkl) is missing

**Body:**

`src/jarabe` imports three optional GI libraries at start-up through unguarded
`gi.require_version` calls:

- **WebKit2 4.1** — `view/palettes.py` → `view/viewhelp.py` → `view/viewhelp_webkit2.py`.
  WebKitGTK needs SSE2, so some systems cannot carry it (the OLPC XO-1's Geode LX among
  them), and a minimal install may lack it anywhere.
- **GtkSource 3.0** — `view/palettes.py` → `view/viewsource.py`.
- **Xkl 1.0** — `main.py` → `model/keyboard.py`.

If any one of the three is absent, the shell dies at import time and Sugar never starts —
even though none of the three features is needed to reach the desktop.

**Steps to reproduce:** run Sugar 0.122 on a system without webkit2gtk (or without
gir1.2-gtksource-3.0, or without xkl); start `sugar`. Expected: the shell starts and only
the affected feature is unavailable. Actual: an ImportError/ValueError traceback at
start-up; no home view.

**Proposed fix (patch attached):**

- import the WebKit2 browser only when a help window opens, and do not offer View Help at
  all when WebKit2 4.1 is not installed (`should_show_view_help()` returns False);
- import the View Source module when View Source is chosen;
- import `model.keyboard` where the layouts are applied; log and carry on if Xkl is
  missing.

All three features still work as before where the libraries are installed, and the shell
imports less before its first frame.

**Tested:** carried in our XO-1 builds since 2026-12-08. Our image carries no WebKit2 (it
needs SSE2); with this patch the shell reaches the home view and View Help is correctly
not offered, while View Source and the keyboard-layout setup load on use.

*Disclosure: the issue text and patch were drafted with AI assistance (the XWEETX/BEETX
project's build agent) and tested on real hardware; the submitter stands behind them.*

## Provenance

Derived from the live build patch
`patches/global/sugar3/0001-Load-View-Source-View-Help-and-the-keyboard-module-when-used.patch`
(commit `XWEETX project`, 2026-12-08). The draft's diff is byte-identical to the live
patch except one inline comment reworded to drop the project marker (verified: 2 changed
lines, both the comment); the commit-message body is unchanged. Apply-tested with
`patch -p1` against a pristine `v0.122` tarball (sha256 `f3128a5b…e0fc24`, the repo's
`sugar3.hash` pin) — clean, markers present. Carried in every build since, including the
v0.1 candidate lineage (`Applying 0001-…` in the current smarty build logs).

## Notes for the owner (before sending)

- **Identity:** the patch header carries `From: XWEETX project` — replace with your real
  name/address (standing rule, README D15/A-83).
- **No Signed-off-by** in the draft; the DCO is yours to certify.
- **Likely maintainer question:** "why hide View Help instead of falling back to another
  renderer?" — the answer is in the patch: there is no non-WebKit2 renderer in 0.122, and
  a hard dependency on WebKitGTK makes the whole shell unstartable without it.
- The disclosure line follows the norm we use for the kernel submission
  (`upstream/README.md`); trim or keep as you judge.