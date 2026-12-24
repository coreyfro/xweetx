# Sugar issue draft — brightness without polkit/pkexec (DRAFT for the owner to review and send — never the agent)

Recipient: GitHub **sugarlabs/sugar** (the Sugar monorepo; our `sugar3` buildroot package
builds from its `v0.122` tag) — the patch touches `src/jarabe/model/brightness.py` only.
Added 2026-12-17 per **D34 / A-109**. Patch:
`sugar-0002-set-the-brightness-without-pkexec-when-the-user-may.patch`.

## The issue text (paste-ready)

**Title:** Brightness model hard-requires polkit/pkexec; the shell fails to start without it

**Body:**

`jarabe/model/brightness.py` ran `pkexec sugar-backlight-setup` when the shell started and
`pkexec sugar-backlight-helper` for every brightness change. On a system without polkit
the first spawn raises `GLib.Error` and stops the shell before the home view — the whole
desktop depends on polkit being installed just to write one sysfs file.

polkit is a daemon on the system bus; a small machine (the 256 MB OLPC XO-1, for one)
should not need it for a single `/sys/class/backlight` file that the system may already
make writable for the session user's group.

**Steps to reproduce:** run Sugar 0.122 on a system without polkit (no `pkexec`); start
`sugar`. Expected: the shell starts; brightness degrades gracefully (read-only or
off). Actual: `GLib.Error` from the missing `pkexec` spawn; the shell stops before the
home view.

**Proposed fix (patch attached):**

- find the backlight under `/sys/class/backlight` when the `/var/run/sugar-backlight`
  link is absent, and skip the setup helper when `pkexec` is not installed;
- read `brightness` / `max_brightness` directly (no helper process per read);
- write directly when the session user may (systems that make the node group-writable),
  fall back to `pkexec` when it exists, else log a warning instead of raising.

Systems with polkit and the setup link behave exactly as before.

**Tested:** real XO-1 hardware running our Sugar 0.122 image (no polkit in the image):
the F9/F10 brightness keys walk the backlight from maximum to zero (clamped) and one F10
restores it, through this direct sysfs path — `workshop/reports/k17-brightness-card-2026-12-17.md`
in our project archive.

*Disclosure: the issue text and patch were drafted with AI assistance (the XWEETX/BEETX
project's build agent) and tested on real hardware; the submitter stands behind them.*

## Provenance

Derived from the live build patch
`patches/global/sugar3/0002-Set-the-brightness-without-pkexec-when-the-user-may.patch`
(commit `XWEETX project`, 2026-12-09). The draft's diff is byte-identical to the live
patch except one inline comment reworded to drop the image-specific wording (verified: 2
changed lines, both the comment); the commit-message body keeps its structure with the
polkit paragraph generalised. Apply-tested with `patch -p1` against a pristine `v0.122`
tarball (sha256 `f3128a5b…e0fc24`) — clean, markers present. Hardware evidence: K17 on
the bench XO-1.

## Notes for the owner (before sending)

- **Identity:** the patch header carries `From: XWEETX project` — replace with your real
  name/address (standing rule, README D15/A-83).
- **No Signed-off-by** in the draft; the DCO is yours to certify.
- **Companion patch:** `sugar-0009-xo1-brightness-keys-F9-F10.patch` (the D31 set) binds
  the XO-1's F9/F10 keys to this same model. Independent of each other; either can be
  sent first. If a maintainer asks how the keys were tested, K17's numbers are the answer.
- **Possible maintainer angle:** they may prefer a polkit policy file over direct writes.
  Our counter, if asked: the direct path keeps working images working (the group-writable
  sysfs convention predates us on OLPC-style systems) and the patch does not remove the
  polkit route — it only stops requiring it.