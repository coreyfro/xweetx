# Sugar issue draft — XO-1 brightness keys (DRAFT for the owner to review and send — never the agent)

Recipient: GitHub **sugarlabs/sugar** (the Sugar monorepo; our `sugar3` buildroot package
builds from its `v0.122` tag) — the patch touches `extensions/globalkey/brightness.py` only.
Added 2026-12-17 per **D31 / A-106 §5** ("upstream drafts for 0009 and 0010 … the owner
sends"). Patch: `sugar-0009-xo1-brightness-keys-F9-F10.patch` (byte copy of the live build
patch `patches/global/sugar3/0009-...`).

## The issue text (paste-ready)

**Title:** XO-1 brightness keys (F9/F10) do nothing in the brightness extension

**Body:**

On the OLPC XO-1 the sun keys on the keyboard send plain **F9** (darker) and **F10**
(brighter) — the same way its volume keys send F11/F12, which the shell already binds.
The brightness extension (`extensions/globalkey/brightness.py`) binds only
`XF86MonBrightnessUp` / `XF86MonBrightnessDown`.

OLPC OS made the XO-1's sun keys work by mapping F9/F10 to the XF86MonBrightness keys
with a hwdb entry matched on **DMI** — but the XO-1's firmware provides no DMI, so that
mapping never applies there, and on a stock Sugar 0.122 install the brightness keys do
nothing.

**Steps to reproduce:** run Sugar 0.122 on an XO-1 (or any machine whose keyboard sends
F9/F10 for brightness without a DMI-matched hwdb entry); press the brightness keys.
Expected: the backlight steps up/down. Actual: nothing happens.

**Proposed fix:** bind F9/F10 alongside the XF86MonBrightness keys in the extension
(patch attached). The XF86 keys keep working unchanged; on machines where a working hwdb
mapping already translates the keys, the events arrive as XF86 keysyms and never match
the F9/F10 bindings, so there is no double-handling.

**Tested:** real XO-1 hardware running Sugar 0.122 with this patch: F9 walks the
backlight from maximum to zero, F10 brings it back, and the XF86MonBrightness keys are
unaffected.

*Disclosure: the issue text and patch were drafted with AI assistance (the XWEETX/BEETX
project's build agent) and tested on real hardware; the submitter stands behind them.*

## Provenance

Byte copy of `patches/global/sugar3/0009-Bind-the-XO-1-brightness-keys-F9-and-F10.patch`
(architect-authored per A-105/D29; sha256 `af37623f…65398`, identical both ends). The
patch's own commit message carries no internal references — it is sendable as-is once the
`From:` identity is replaced. Hardware evidence: K17 on the bench XO-1 (16 F9 presses
walk the backlight 15→0, one F10 restores; `workshop/reports/k17-brightness-card-2026-12-17.md`).

## Notes for the owner (before sending)

- **Identity:** the patch header carries `From: XWEETX project` — replace with your real
  name/address (standing rule, README D15/A-83).
- **No Signed-off-by** in the draft; the DCO is yours to certify.
- **hwdb alternative:** a maintainer may suggest a hwdb entry matched on something other
  than DMI. Our basis for going straight to the extension binding: the XO-1's firmware
  exposes no DMI at all (verified on hardware), so the DMI-matched route is dead there.
- The disclosure line above follows the norm we use for the kernel submission
  (`upstream/README.md`); trim or keep as you judge.