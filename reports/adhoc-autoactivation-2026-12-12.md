# Sugar ad-hoc auto-activation at session start — root cause + draft patch

**D2 deliverable, 2026-12-12 (desk lane).** Read-only source investigation on smarty
(sugar3-0.122 in `output/xo1-v02/build/`); no image changes; the patch is a DRAFT for
architect approval (Instruction 43: patch drafts allowed; do not apply without approval).

## The finding — why jarabe activates ad-hoc despite `autoconnect=false`

The `autoconnect=false` that bit us (A-21's cleanup, A-24's finding) is the **NM profile
flag**, and it is the wrong knob: jarabe creates the three profiles with that flag already
false (`model/adhoc.py`, `_add_connection`: `settings.connection.autoconnect = False`) —
yet activation is an **explicit D-Bus `ActivateConnection` call** (`connection.activate()`
→ `model/network.py:934`), which NetworkManager honors regardless of the autoconnect
setting. Setting the flag false cannot stop jarabe's own path.

The real gate is the gsetting **`org.sugarlabs.network adhoc-autoconnect`, default TRUE**
(`data/org.sugarlabs.gschema.xml:260-264`). Full chain, all verified in the 0.122 source:

1. Session start, wifi device appears → Neighborhood/meshbox calls
   `add_adhoc_networks(device)` (`desktop/meshbox.py:550-557`, gated by `if
   self._have_adhoc_networks` at :316, which reads the sibling key `adhoc`, also default
   true — that key only SHOWS the three networks).
2. → `AdHocManager.autoconnect()` (`model/adhoc.py:145`) arms a 60-second idle timer
   (`_AUTOCONNECT_TIMEOUT = 60`; the class docstring: *"If Sugar sees no 'known' network
   when it starts, it does autoconnect to an Ad-hoc network"*).
3. Timer fires → `__idle_check_cb`: if device state is DISCONNECTED (30) →
   `_autoconnect_adhoc()` (:163).
4. `_autoconnect_enabled` (the gsetting, read in `__init__` :78-79) is true →
   `activate_channel(self._last_channel or self._CHANNEL_1)` (:175) →
   **ActivateConnection on "Sugar Ad-hoc Network 1"** → radio held in IBSS ch 1.
5. Secondary path: even with the gsetting false, if `_last_channel` is set (user joined
   mesh earlier THIS session) it reconnects to that channel after idle — deliberate
   in-session behavior; `deactivate_active_channel` clears `_last_channel`.

Runtime value on .152 not re-queried this run; the schema default is true and no dconf
override has ever been written to the card, so effectively enabled. Card evidence is
consistent: the three `Sugar Ad-hoc Network N` profiles exist on it, and A-24's dangling
ActiveConnection matches a channel-1 activation. Our sugar3 patches 0001-0004 do NOT
touch `adhoc.py`/`meshbox.py` — v0.1 behavior = stock upstream 0.122.

## Why it matters for BEETX

~60 s after every boot without an AP in range, the radio is silently pinned to IBSS ch 1:
it fights the wired/robot-ap test workflows (this is the "IBSS-at-boot" half of A-21 that
profile cleanup could not fix) and it is invisible to the operator. And on an XO-1 there
is no real mesh hardware — the class docstring itself says this ad-hoc network *mimics*
mesh behavior "on devices where mesh hardware is not available".

## Options

**(A) Source patch — DRAFTED.** Flip `adhoc-autoconnect` default to false. One line.
Effect: no session-start activation; the three networks stay VISIBLE and manually joinable
from the Neighborhood (sibling `adhoc` key untouched); the in-session reconnect exception
is unchanged. Draft: `patches/upstream-drafts/0001-Network-Ad-hoc-autoconnect-default-false.patch`
(marked DRAFT — do not send; D8 collects upstream drafts once approved).

**(C) Image-only alternative — not drafted.** No source change: set the gsetting false in
the image (post-build dconf override, e.g. `/etc/dconf/db/local.d` entry or a session-start
`gsettings set` in our S90 script). Same runtime effect; invisible in the source tree;
nothing to send upstream.

Not drafted: flipping the `adhoc` (show) key — that hides the networks entirely and loses
manual join; too aggressive for the bench.

## Question for the architect (one line)

Which vehicle for v0.2: **(A)** the one-line source patch (then optionally the D8 upstream
draft), or **(C)** an image-level default? Recommendation: **(A)** — the delta stays
visible in the tree like every other fork change, reviewable, and it matches the
fork's patch-discipline; (C) keeps Sugar's source pristine but hides the decision.