# Sugar issue draft — resolver cache flush on musl (DRAFT for the owner to review and send — never the agent)

Recipient: GitHub **sugarlabs/sugar** (the Sugar monorepo; our `sugar3` buildroot package
builds from its `v0.122` tag) — the patch touches `src/jarabe/model/network.py`. Added
2026-12-17 per **D34 / A-109**. Patch:
`sugar-0004-call-res_init-instead-of-the-glibc-internal-__res_init.patch`.

## The issue text (paste-ready)

**Title:** Resolver-cache flush silently fails on musl: `__res_init` is a glibc-internal name

**Body:**

`set_connected()` in `jarabe/model/network.py` flushes the resolver cache after a network
change (the SL#1940 fix) through ctypes:

```python
libc = ctypes.CDLL('libc.so.6')
res_init = getattr(libc, '__res_init')
res_init(None)
```

`__res_init` is a glibc-internal symbol. musl exports `res_init` (and
`res_query`/`res_mkquery`/`res_search`) but not `__res_init`, so on a musl system the
`getattr` raises `AttributeError` — which the surrounding bare `except` swallows, logging
and moving on. Net effect: on musl-based systems **every join silently skips the cache
flush**, and activities keep resolving names through the stale `resolv.conf` until the
next reconnect happens to work.

**Verified on hardware:** an XO-1 card running musl — a binary scan of the C library plus
a live `CDLL` test. musl's loader resolves the `libc.so.6` soname to `/lib/libc.so`, so
the `CDLL` line is fine; only the symbol name is wrong. `res_init` resolves and is
callable there.

**Proposed fix (patch attached):** use the POSIX name `res_init`, which both libc
families export:

```python
res_init = getattr(libc, 'res_init')
```

**Steps to reproduce:** on a musl-based system, connect to a network whose DNS differs
from the previous one's; resolve a name from the old zone. Expected: the new resolver is
used. Actual: the stale answer persists (the flush never ran — the log carries
`Error calling libc.__res_init` on every connect, because the `AttributeError` from the
missing symbol is swallowed by the bare `except`).

*Disclosure: the issue text and patch were drafted with AI assistance (the XWEETX/BEETX
project's build agent) and tested on real hardware; the submitter stands behind them.*

## Provenance

Derived from the live build patch
`patches/global/sugar3/0004-Call-res_init-instead-of-the-glibc-internal-__res_init.patch`
(commit `XWEETX project`, 2026-12-13). The draft's diff is byte-identical to the live
patch except one inline comment reworded to drop the image-specific wording (verified: 2
changed lines, both the comment); the commit-message body drops the internal build-tree
reference and keeps the verification facts. Apply-tested with `patch -p1` against a
pristine `v0.122` tarball (sha256 `f3128a5b…e0fc24`) — clean, marker present.

## Notes for the owner (before sending)

- **Identity:** the patch header carries `From: XWEETX project` — replace with your real
  name/address (standing rule, README D15/A-83).
- **No Signed-off-by** in the draft; the DCO is yours to certify.
- **Possible maintainer angle:** "why not `ctypes.util.find_library('c')` instead of the
  `libc.so.6` soname?" — fair point; it would make the CDLL line portable too. We kept
  the patch minimal (one symbol name) because the soname line is pre-existing SL#1940
  code that demonstrably loads on both families here; happy to take the larger change if
  the maintainers prefer.
- **Same-file heads-up:** `sugar-0007-close-key-dialog-self-timeout.patch` (D31 set) also
  touches `network.py`, in a different region (the SecretAgent class vs `set_connected`).
  No textual overlap; ordering does not matter, but mention it if you file both at once.