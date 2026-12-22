# N46 — Two-VM sharing proof (A-190), run of 2026-12-22 (cron-0031)

Work package: N46 (prove activity sharing between two XweetX guests on one virtual
LAN; v0.2 headline feature). Continues cron-0030 (commit `68e95d0`, proof (a) GREEN).
Runner: Hermes cron-0031, 2026-12-22 02:30–03:05 PST. Environment unchanged from
cron-0030: smarty QEMU pair, image `sdimage-v02chat-659b96a3-REHEARSAL`, A SSH 2246 /
B SSH 2247, LAN socket pair 127.0.0.1:4444, D74 tenant (2231) untouched.

Identities (unchanged): A=Alpha `bf80553e@xo-2` (169.254.46.1, color #CC0000/#FCE94F),
B=Bravo `decca7bf@xo` (169.254.46.2, color #3465A4/#73D216). Both Salut `available`;
gabble accounts offline by design (D85 note).

## Proof (a) — link-local LAN + mDNS discovery: GREEN (re-verified)

Both guests resolve both `_presence._tcp` services both directions after overnight run
(`avahi-browse -r _presence._tcp` inside each guest; `bf80553e@xo-2` and `decca7bf@xo`,
IPv4+IPv6). Ping A↔B 3/3 ~2.5 ms (cron-0030 evidence still valid; guests up 1h47m at
check time, load ~0).

## Proof (b) — Neighborhood view shows the other XO: GREEN

Evidence (taken 01:00–01:01 in cron-0030 wave, re-validated today):
- `n46-evidence/n46-a-hover-bravo.png` — A's neighborhood view ("Search in
  Neighborhood" placeholder), Bravo's icon clicked, palette shows **"Bravo"** +
  "Make friend".
- `n46-evidence/n46-b-hover-alpha.png` — B's neighborhood view, Alpha's icon hovered,
  palette shows **"Alpha"** + "Make friend".
- Today's AT-SPI dumps (`n46-evidence/n46-trees-now.txt`) confirm the friend icon
  panels present on both Home views (A: 118×118 composite + 38×38 panels; B: 38×38).

Note: icons carry no AT-SPI names; identity is only readable via the hover palette
(or the color coding: A renders red/orange = its own #CC0000, B green = #73D216).

## Proof (c) — Chat share/join with messages both ways: SHARE + DISCOVERY green, JOIN blocked

### What was proven today (all via stock UI / stock D-Bus, no image changes)

1. **Share via stock UI works.** A's Chat (direct-launched, aid `n46_cca1_1797936555`):
   clicked frame button (109,34) → ActivityToolbar expands (TitleEntry + Description +
   ShareButton; ShareButton label = current state, initially **"Private"**) → clicked
   ShareButton (604,106) → RadioPalette opened (frame at 570,144,225,176; radio items
   Private (593,234) / My Neighborhood (703,234)) → clicked "My Neighborhood" (737,268).
   Result on A's Salut connection (`/org/freedesktop/Telepathy/Connection/salut/local_xmpp/bf80553e`):
   - `GetActivity(n46_cca1_1797936555) -> dbus.UInt32(2)` (ActivityProperties interface)
   - new channels `MucChannel/2` (TEXT, TargetID=n46_cca1_1797936555) +
     `MucTubesChannel2` (TUBES), Requested=1, Initiator=self, Members=[self].
   - A's Chat entry placeholder changed from "You must be connected to a friend before
     starting to chat." to empty (shared state). Screenshots:
     `n46r3-a-chat.png` (private), `n46r3-a-share-click.png` (toolbar expanded),
     `n46r3-a-shared2.png`, `n46r4-a-final.png` (final).
   Mechanism confirmed in source: `sugar3/activity/widgets.py` ShareButton →
   `RadioPalette` → `Activity.share()` → `sugar3/presence/activity.py _ShareCommand`
   (RequestHandles ROOM + RequestChannel TEXT/TUBES + ActivityProperties.SetProperties).

2. **Activity-ID propagation across the link works.** ~15 s after A shared, B's Salut
   connection resolves A's activity: `GetActivity(n46_cca1_1797936555) -> dbus.UInt32(2)`
   on `/…/salut/local_xmpp/decca7bf`. (Propagated via Salut buddy-info / contact-list
   publish channels; jarabe `neighborhood.py _update_buddy_activities` path.)

3. **Join attempt via the stock path executes but does not federate.** Launched B's
   Chat with the *same* activity id (`sugar-activity3 -b org.laptop.Chat -a
   n46_cca1_1797936555`, PID 2391, SUGAR_ACTIVITY_ROOT=/tmp/n46_cca1_1797936555).
   B's sugar3 startup path (`_set_up_sharing` → `presenceservice.get_activity(aid)` →
   found on B's connection → `Activity.join()` → `_JoinCommand` → RequestChannel
   TEXT+TUBES ROOM handle 2 on **B's own connection**) created:
   - `MucChannel/2` + `MucTubesChannel2` on B's connection — but these are **B's own
     local rooms**: InitiatorID=`decca7bf@xo` (B), Requested=1, Members=[] (empty),
     RemotePendingMembers=[1] (B pending in its own room), SelfHandle=1.
   - **A's room 2 never sees B**: Members=[1(A)], RemotePendingMembers=[],
     MemberIdentifiers={1: bf80553e@xo-2} — Bravo's JID absent entirely.
   - B's Chat UI stays at "Please wait for a connection before starting to chat."
     (`n46r3-b-after-join.png`, `n46r4-b-final.png`).
   - Retry (killed B's Chat, relaunched same aid, waited 20 s): identical result.
     Rule 7 reached → stopped attempting; recorded as failure point.

### The anomaly worth the architect's attention

The *old* room-1 pair (cron-0030 wave; both guests had earlier launched Chat under the
same aid `n46_chat_a_1797930255`) **did** show cross-peer state at some point:
- A's `MucChannel/1`: Members=[A], **RemotePendingMembers=[2]** with
  MemberIdentifiers {1: bf80553e@xo-2, 2: decca7bf@xo} — i.e. a join from Bravo was
  registered on A's room at XMPP level.
- B's `MucChannel/1`: mirror room, **InitiatorID=bf80553e@xo-2 (A)**, Requested=0.
Yet even there the join never completed (no full membership on either side, no tubes
exchanged, Chat never connected). So: Salut sometimes registers a remote join against
the host room (room 1) but the admission/handshake never completes; for room 2 the join
didn't even register — B's request simply minted a same-TargetID local room. The
trigger difference between the two outcomes is not determinable from outside
(possible race: room-1 join happened while both Chats were long-running and both
rooms existed; room-2 join happened ~90 s after A's share and again 20 min later).

### Other precise failure points recorded (per N46 instruction)

- **No "Invite to Chat" in buddy palette for direct-launched activities.**
  `jarabe/view/buddymenu.py _update_invite_menu()` requires
  `shell.get_model().get_active_activity()`; a directly-launched activity is never
  registered with the shell Launcher (guest log: "ERROR root: Launcher was not
  registered for n46_chat_a_1797930255"), so the stock invite UI
  (`service.InviteContact(account, contact_id)` → dispatch op → B's InviteButton →
  InvitePalette Join/Decline, `jarabe/frame/activitiestray.py`) could not be exercised
  from this harness. The invite path remains untested end-to-end.
- **Group.AddMembers([2], msg) on A's room returned OK but changed nothing**
  (B stayed RemotePending in room 1; absent in room 2) — admission is governed at the
  XMPP/salut level, not client-callable.
- **Observability gap**: mission-control-5 / telepathy-salut emit no log lines
  anywhere in the guest (jarabe shell.log has zero Salut/MC entries; syslogd fails to
  start in this image: "Starting syslogd: FAIL"). Diagnosis had to go through D-Bus
  probes only. Salut version in image: **telepathy-salut 0.8.1** (build tree
  `~/Build/Apps/buildroot/output/xo1-v02chat/build/telepathy-salut-0.8.1`).
- MC5 `Channels` property is NotImplemented (use ListChannels on Connection instead);
  session D-Bus rejects root probes (run as `olpc` via `su -s /bin/sh olpc -c`).

### Proof (d) — Write/Memorize share/join: BLOCKED by the same join wall

Write/Memorize sharing rides on the identical mechanism (ActivityProperties + Salut
MUC + tubes). With Chat join non-federating, (d) cannot progress; not attempted
separately this run.

## Verdict

- (a) GREEN, (b) GREEN.
- (c)/(d): share + cross-link activity-ID discovery are GREEN; **cross-peer room
  federation/join admission in telepathy-salut 0.8.1 is the blocker** (MC level, below
  sugar3 — jarabe/sugar3 behaved per source at every step). Messages never crossed.
- Per rule 12, any fix (salut config/version, room-address propagation, or dropping
  Salut for activity transport — cf. D85/COLLABORATION.md design task) is the
  architect's call. Options for the status board are listed there.

## Harness state left behind

- VMs A/B still up (ports 2246/2247); D74 tenant untouched.
- A: Chat running (aid `n46_cca1_1797936555`, PID 2483, shared, room 2). B: Chat
  running (same aid, PID relaunched after retry, waiting). Stale `MucChannel/1`
  rooms (old aid) persist in both MC connections — harmless, MC keeps channels after
  owner death; a VM reboot clears them.
- Probes/scripts pushed to guests' /tmp (n46-mc-probe{6,7,8,9,10,11}.py,
  n46-tools/, .n46-session.env); copies in
  `~/.hermes/cache/scratch/n46-mc-probe*.py` (agent) — not in repo (harness tooling).
- No image changes; no builds; no D74 impact.

## Evidence index (reports/n46-evidence/)

| File | Content |
|---|---|
| n46-a-hover-bravo.png / n46-b-hover-alpha.png | proof (b): named palettes (01:00 wave) |
| n46-a-home-seeded.png / n46-b-home-seeded.png | both guests at Home post-seed (committed 68e95d0) |
| n46r2-a-now.png / n46r2-b-now.png | 02:33 state: A neighborhood canvas, B waiting Chat |
| n46r3-a-chat.png | A new Chat, private state ("You must be connected to a friend…") |
| n46r3-a-share-click.png | ActivityToolbar expanded, ShareButton="Private" |
| n46r3-a-shared2.png / n46r4-a-final.png | A after "My Neighborhood" click (shared) |
| n46r3-b-before-join.png / n46r3-b-after-join.png / n46r4-b-final.png | B join attempt → still waiting |
| n46-trees-now.txt | AT-SPI trees both guests (02:36) |
| n46r3-a-state.txt | tree + xtest click log for the share flow |
| n46-probe8-{a,b}.txt | full channel property dumps, pre-experiment (room 1 era) |
| n46-probe8-{a,b}2.txt | full channel property dumps, post-share experiment (room 2) |

Key D-Bus facts (verbatim, from probes run as `olpc` in-guest):
- A: `GetActivity(n46_cca1_1797936555) -> dbus.UInt32(2)`; channels
  `…/bf80553e/MucChannel/{1,2}`, `…/MucTubesChannel{1,2}`.
- B: `GetActivity(n46_cca1_1797936555) -> dbus.UInt32(2)`; channels
  `…/decca7bf/MucChannel/{1,2}`, `…/MucTubesChannel{1,2}`.
- A room2 Group: Members=[1], RemotePending=[], SelfHandle=1,
  MemberIdentifiers={1:'bf80553e@xo-2'}.
- B room2 Group: Members=[], RemotePending=[1], SelfHandle=1,
  InitiatorID='decca7bf@xo', Requested=1, TargetID='n46_cca1_1797936555'.