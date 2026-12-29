# Sugar issue draft — bundlelauncher NameError (DRAFT for the owner to review and send — never the agent)

Recipient: GitHub **sugarlabs/sugar** (the Sugar monorepo; our `sugar3` buildroot package
builds from its `v0.122` tag) — the patch touches `src/jarabe/journal/bundlelauncher.py`
only. Added 2026-12-17 per **D31 / A-106 §5**. Patch:
`sugar-0010-bundlelauncher-log-bundle-id-not-mime_type.patch` (byte copy of the live
build patch `patches/global/sugar3/0010-...`, accepted for our builds by A-106 §2).

## The issue text (paste-ready)

**Title:** `bundlelauncher.get_bundle()` raises NameError on an unknown bundle_id (unbound `mime_type`)

**Body:**

In `src/jarabe/journal/bundlelauncher.py`, `get_bundle(bundle_id=...)` logs a warning
when the registry does not know the bundle — but it references `mime_type`, a local that
is only assigned on the `object_id` branch. On the `bundle_id` path that local is
unbound, so the error path raises NameError (UnboundLocalError) instead of logging and
returning `None` — and even the intended message would have shown the wrong value (the
text says "bundle_id %s"):

```python
    bundle = bundleregistry.get_registry().get_bundle(bundle_id)
    if bundle is None:
        logging.warning('Activity with the bundle_id %s was not found',
                        mime_type)   # <-- unbound local on this path
        return None
```

Reachable whenever something asks to launch a bundle id the registry does not carry —
e.g. a Journal object whose activity bundle has been removed.

**Fix (attached):** pass `bundle_id`, which is the value the message names and is bound
on this path. One line, no API change, no behaviour change on the happy paths.

Side note from a deployment that transpiles jarabe with Cython (3.3.2): the
possibly-unbound local is also a hard transpile error there ("local variable 'mime_type'
referenced before assignment"), so the module fails to compile without the fix; with it
the module transpiles and compiles clean.

*Disclosure: the issue text and patch were drafted with AI assistance (the XWEETX/BEETX
project's build agent); the NameError path was reproduced in a full-tree census. The
submitter stands behind them.*

## Provenance

Byte copy of `patches/global/sugar3/0010-Log-the-bundle-id-not-an-unbound-mime_type.patch`
(sha256 `a3bcd5b0…9ff9`, identical both ends). Evidence: D19 census
(`workshop/reports/d19-cython-jarabe-2026-12-17.md`) — this module is the only jarabe leaf that
fails Cython transpile on the unbound local; with the fix, 122/122 modules transpile and
110/110 leaf builds succeed, verified end-to-end on a scratch patched tree.

## Notes for the owner (before sending)

- **Internal header notes:** the patch file's commit message carries internal acceptance
  notes (A-106 ruling, D19 report refs). Harmless if you attach the patch as-is; strip
  them if you send the commit message verbatim — the issue text above is the external
  version of the same explanation.
- **Identity:** the patch header carries `From: XWEETX project <hermes@agent.local>` —
  replace with your real name/address (standing rule, README D15/A-83).
- **No Signed-off-by** in the draft; the DCO is yours to certify.
- The Cython paragraph is deployment context, not an upstream claim — drop it if you
  prefer to keep the issue strictly about the NameError.