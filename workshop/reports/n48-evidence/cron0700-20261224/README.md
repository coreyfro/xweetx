# cron0700-20261224 — N48 invitation leg, the CLEAN test A-246 authorized

Run of 2026-12-24 ~07:00–08:00 PST (cron job c38d63fa6241). One try, per
A-246: *"Open Calculate from A's Home, never shared, and invite Bravo from the
buddy menu. On B look in the frame for the invitation, accept it, then members
on both. One try, 45 minutes, then N48 is done whichever way it goes."*
VM pair as usual: A=:2246 (salut JID `bf80553e@xo-2`), B=:2247 (`decca7bf`),
both alive 2 d+ on smarty; guest clocks are UTC (PST = UTC−8 below).

## Verdict (one paragraph)

The invitation **worked at the Telepathy layer for the first time** — B's
connection materialized the Calculate room channel with B itself pending, and
A's room shows B as remote-pending — confirming A-246's explanation (b) for the
old negative. But **B's Sugar shell never presented it** (corrected per
A-247 §2 + N59, 2026-12-24: the original claim "no dispatch operation ever
existed" is WITHDRAWN — the child-node listing proved nothing either way;
N59(a) found dispatch operation `do10` in the `DispatchOperations` property
with `PossibleHandlers=[org.freedesktop.Telepathy.Client.Sugar]`, and N59(b)
confirmed Sugar's approver filter matches the channel — see
`../../n59-evidence-20261224/`): no dialog/banner/accept node ever
appeared (AT-SPI tree byte-stable, screen **byte-identical to baseline**,
sha256 `26a2a29a…` both), no Calculate process on B, nothing in B's logs.
"B accepts in the frame" was therefore impossible — there was nothing to
accept. End-to-end join via invitation remains **unproven**, but the failure
point has moved from "nowhere" (cron-0500's total silence) to exactly one
layer: **receiving-side channel dispatch/presentation**. N48 is closed per
A-246 ("done whichever way it goes"); the presentation gap is recorded here as
a finding for the architect's call, not acted on (rule 12).

## What each leg showed

1. **Calculate from A's Home, never shared** — F3 → Home (List mode), Calculate
   row top; icon cell (57,61,54,54); `move 84 88` + `click` at 07:30:34 PST →
   launched via the normal path: pid 5059, aid
   `27fd05714b0c391c32506ffd10d643de2494f838`, frame "Calculate Activity"
   (`a-home.png`, `a-calc-clicked.png`; AT-SPI frames in `scripts/` dumps).
   Share control never touched. Side confirmation: an activity launched from
   Home view DOES register (the invite item appeared — COLLABORATION.md
   note 4's "should work, untested" is now tested at the menu level).
2. **Buddy menu label tracks the active activity** — F1 → Neighborhood
   (`a-nbhd.png`, `tree-nbhd.txt`); Bravo's cluster: person glyph (927,435,39,39)
   + edit badge (927,475,39,39) inside panel (888,436,118,118). First click
   (946,454) at ~07:32:5x opened nothing (`a-bravo-click1-nomenu.png`, kept as
   honest record); hover-settle retry at 07:34:14 PST opened the menu.
   AT-SPI (`tree-menu2.txt` lines 176/188/196): header **"Bravo"**
   (1009,477,164,21), **"Remove friend"** (994,532,96,17),
   **"Invite to Calculate Activity"** (994,563,173,17). The label followed the
   active activity (Calculate), not Chat — `buddymenu.py::_update_invite_menu`
   behaves as the source reads. No pixel shot of the open menu exists (the
   click-through to the invite item followed immediately); the menu's visual
   form is already on record from cron-0500 (`../cron0500-20261224/a-bclick2.png`,
   same menu, old label). A later re-click purely for a doc shot also failed to
   reopen it (`a-reclick-nomenu.png`, 07:51:55 PST) — two failures of that
   cosmetic action, stopped per rule 7; the AT-SPI text stands as the evidence.
3. **THE ONE TRY** — "Invite to Calculate Activity" clicked at (1069,571),
   07:34:39.794 PST (xtest epoch 1798126479.794). A aftermath: menu closed, no
   dialog/error anywhere (`tree-postinv.txt`, `a-postinv.png`; A's shell.log
   carries only metacity/ATK noise, `a-logs.txt`).
4. **B, T+24 s → T+11 min** (`b-watch-after-invite.txt`, `b-logs.txt`,
   `final-channels-members-B.txt`):
   - **NEW channel, absent from baseline** (`baseline-channels-B.txt`):
     `MucChannel/5 TargetID=27fd0571…` (Calculate's aid), `Requested=0`
     (pushed, not requested), `InitiatorID=bf80553e@xo-2`, `InitiatorHandle=2`
     (`b-channel5-interfaces.txt`), `GetMembers=[]`,
     **`GetLocalPendingMembers=['1']` = B's own handle, pending**,
     `GetSelfHandle=1`. State stable across probes at 07:35, 07:40, 07:45.
   - **No presentation**: zero dialog/alert/invite/accept AT-SPI nodes; screen
     byte-identical to baseline (`base-b.png` ≡ `b-postinv.png`, sha256
     `26a2a29a15b52286…` both — disclosed per A-244's duplicate-frame lesson:
     this identity IS the evidence here); no Calculate process; no tube channel
     of any kind for the aid on B; shell.log/journal quiet (the Gtk
     'buddy'-property warning in `b-logs.txt` timestamps 13:18 UTC = pre-test,
     unrelated). (The "ChannelDispatcher nodes [] at every probe" observation
     from this run stands as recorded but proves nothing either way —
     corrected per A-247 §2; dispatch operation `do10` was there all along,
     see the verdict paragraph and `../../n59-evidence-20261224/`.)
5. **Members on both sides** (`final-channels-members-A.txt`): A's
   `MucChannel/5`: `GetMembers=['1']` (A only), `GetLocalPendingMembers=[]`,
   **`GetRemotePendingMembers=['2']` = B pending**, `Requested=1`,
   `InitiatorID=bf80553e@xo-2`; plus `DBusTubeChannel_5_102183555`
   (`Requested=1`) — CHANNELS-FOUND=3 for the aid on A. B joined nothing:
   from A's view B is pending-only; from B's view it holds the room channel
   with its own handle pending. Both sides agree.

## Finding for the architect (source-level candidates, NOT verified — no build run, no internals poked beyond read-only bus probes)

`jarabe/model/invites.py`'s `BaseInvite` waits for a
`CHANNEL_DISPATCH_OPERATION`; none was ever created on B. Candidates:
(a) telepathy-salut handles MUC invitations internally and never routes the
channel through the dispatcher; (b) MissionControl5 policy swallowed or
auto-handled it — my MC5 property probe was inconclusive (wrong interface
signature; recorded honestly in `b-mc-out.txt`→`b-channel5-interfaces.txt`);
(c) sugar3's `Client.Sugar` on B isn't registered to handle Text channels for
an activity that isn't running, so the channel has no approver and sits.
The sending half (`InviteContact` → `AddMembers`) is now demonstrated working
when there is somebody to add. What is missing is purely the receiving half's
last mile: pending channel → dispatch operation → visible invitation.
Whether that becomes a v0.2 task, a sugar3/jarabe investigation, or an accepted
limitation is the architect's call.

**UPDATE (N59(a)+(b), cron-0900, read-only, same live pair — see
`../../n59-evidence-20261224/`):** candidate (a) is OUT — MC did route the
channel: `DispatchOperations` (read from the OperationList interface, not child
nodes — A-247 §2) holds `do10` for exactly this MucChannel/5, with
`PossibleHandlers=[org.freedesktop.Telepathy.Client.Sugar]`. Candidate (c) is
OUT — Sugar's client object (`/org/freedesktop/Telepathy/Client/Sugar`, owned
by jarabe pid 231) exports `Client.Approver.AddDispatchOperation`, and its
`ApproverChannelFilter` first entry (Text + TargetHandleType=2/ROOM) matches
the pending channel exactly. Candidate (b) narrows to the handoff: do10 sat
open ~95 min with no AddDispatchOperation effect, no UI, no log line — either
MC never called the approver or jarabe's handler failed silently (its
`AddDispatchOperation` acks success before emitting the signal and only
`logging.exception`s a failure). N59(c) (MC_DEBUG=all restart + one fresh
invite) is the distinguishing test, queued per A-247's order after W2(b)/N58.

## A-246 §2 reclassification (applied to the parent README this run)

cron-0500's invitation negative is **INCONCLUSIVE, not a finding**: its target
was Chat, Bravo was already a member, so `AddMembers` had nobody to add and the
transport correctly did nothing. This run is the contrast that proves the
reading: a fresh, never-joined target produced a real transport-level effect.

## VM state left behind (for the next run / the architect)

- Pair stays UP on smarty. A: Calculate running (pid 5059, aid `27fd0571…`,
  unshared), Neighborhood view, search-box caret focused. B: screen untouched.
- B's connection HOLDS the pending `MucChannel/5` for `27fd0571…` until the
  guest's jarabe/salut connection restarts. To inspect: on B run
  `/tmp/n48-allchannels3.py` and `/tmp/n48-members.py
  27fd05714b0c391c32506ffd10d643de2494f838` (both present). To get a clean
  pair: restart both guests (or reboot them).
- Real XOs (.152/.118/.93): untouched, per A-246 §4.

## Files

| file | sha256(16) | what |
|---|---|---|
| base-a.png / base-b.png | d78b2c98… / 26a2a29a… | baselines 07:18:02/03 PST (B's Write window, as-found) |
| a-home.png | 93c5fda9… | A Home view (List), Calculate row, 07:28:10 |
| a-calc-clicked.png | d72d2501… | A right after Calculate launch click, 07:30:48 |
| a-nbhd.png | b7355747… | A Neighborhood view, 07:31:27 |
| a-bravo-click1-nomenu.png | 5e991be3… | first Bravo-glyph click: NO menu (honest record), 07:32:54 |
| a-postinv.png | 66241207… | A after the invite click (menu closed, no dialog), 07:34:59 |
| b-postinv.png | 26a2a29a… | B after invite — BYTE-IDENTICAL to base-b (the point), 07:35:01 |
| a-reclick-nomenu.png | f921663b… | doc re-click attempt: no menu (rule-7 stop), 07:52 |
| tree-menu2.txt | 1cfedac3… | **the menu evidence**: Bravo / Remove friend / Invite to Calculate Activity + geometry |
| tree-nbhd.txt / tree-postinv.txt | a0899d5e… / 2569ee27… | A's AT-SPI before / after the invite click |
| baseline-channels-A.txt / -B.txt | 88b96ad7… / 6e9b349e… | full unfiltered Telepathy walks BEFORE (no 27fd0571 anywhere) |
| final-channels-members-A.txt / -B.txt | 94cd9193… / 275c6646… | walks + room-channel member probes AFTER (T+11 min) |
| b-watch-after-invite.txt | dd22b0a7… | B T+24 s: tree unchanged, new channel, no Calculate proc |
| b-logs.txt / a-logs.txt | 09b02055… / e7a5ed38… | shell.log tails both sides (ATK/metacity noise only) |
| b-channel5-interfaces.txt | b307c5b9… | B's MucChannel/5 Channel-interface props (InitiatorID/Handle, Requested=0) |
| scripts/ | — | every step script as run (orient.sh, baseline.sh, step-*.sh) |

Tooling notes for the record: `xo-xtest.py click` takes a BUTTON NUMBER, not
coordinates (`move x y` then bare `click`) — the first Calculate-icon click
errored BadValue until corrected; and Sugar's palette menus on the Neighborhood
view open unreliably on the first synthetic click (hover-settle retry needed —
observed twice this run, once in cron-0500 too).