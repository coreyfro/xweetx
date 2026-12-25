# N46 — Two-VM sharing proof (A-190), run of 2026-12-22 (cron-0031)

Work package: N46 (prove activity sharing between two XweetX guests on one virtual
LAN; v0.2 headline feature). Continues cron-0030 (commit `f929516`, proof (a) GREEN).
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

## Evidence index (workshop/reports/n46-evidence/)

| File | Content |
|---|---|
| n46-a-hover-bravo.png / n46-b-hover-alpha.png | proof (b): named palettes (01:00 wave) |
| n46-a-home-seeded.png / n46-b-home-seeded.png | both guests at Home post-seed (committed f929516) |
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

---

## A-193 lead 1 RESULT — proof (c) GREEN: share + join + messages both ways (2026-12-22 ~04:00–05:30 PST, cron-0330)

**Ruling applied:** A-193 lead 1 — `ip route add 224.0.0.0/4 dev eth0` in BOTH guests. Applied and verified: `ip route get 224.0.0.251` → `multicast 224.0.0.251 dev eth0 src 169.254.46.{1,2}` (pre-fix it exited via eth1/slirp `10.0.2.15`, corroborating the ruling's diagnosis). The route is NON-persistent (lost on guest reboot) — for hardware this must be baked in (NetworkManager dispatcher or N47's kernel multicast).

**The fix works — room multicast now crosses the LAN pair.** Pre-fix baseline capture (window 1, 300 s): A 334 frames/306 mc, B 329/301. Post-fix (window 3, 600 s, spanning B's join + both messages): **A 1017 frames/959 ipv4-multicast, B 1025/967** — destinations `239.255.71.106/.220/.73` (Salut's reliable-multicast **clique** room groups — note these sit in 224.0.0.0/4 but OUTSIDE 224.0.0.x, so they were following the default route out slirp exactly as A-193 predicted) + `224.0.0.251` mDNS. Captured in-guest with an AF_PACKET raw-socket pcap script (`n46-lan-capture.py`) standing in for a QEMU filter-dump (VMs were already running; smarty has no tcpdump).

**Fresh-cycle experiment (the decisive one).** The old aid (`n46_cca1_…`) was retried post-route first and failed identically (each side re-minted its own local room — the 12-hour-old room state confounded retries). A brand-new share→join cycle on aid **`n46_cca2_1797942166`** then federated cleanly:

1. **Share (stock UI, A):** frame button → ActivityToolbar → ShareButton ("Private") → RadioPalette → right radio ("My Neighborhood") → `Activity.share()`. A's channels 6→8: new `MucChannel/3` + `MucTubesChannel3` for the aid, Members=[1].
2. **Join (stock sugar3 path, B):** launched B's Chat with the same activity id. Result — **A's `MucChannel/3` Members went [1] → [1,2]** (B's handle admitted into A's room, RemotePendingMembers=[] — no pending anomaly this time), and B's mirror channels show the same TargetID with **Members=[1,2]** on both sides. Yesterday's failure mode (B minting an isolated local room, Members=[1]) is GONE.
3. **Messages both ways (stock UI):** B typed `hello from bravo` → visible on A (blue/Bravo-colour left-aligned bubble). A typed `hello from alpha` → visible on B (red/Alpha-colour bubble) beside B's own right-aligned bubble, with the presence banner **"Alpha is here"**. Identity colours render correctly per-peer in both directions.
4. **Discovery evidence:** `avahi-browse -art` inside B shows `_clique._udp` records for the aid on **eth0** (the LAN NIC), not just eth1. **Record-type note for the architect:** A-193 §1 expected a `_salut-room._udp` record; the actual announcement type in this image (telepathy-salut 0.8.1) is `_clique._udp` — same evidence class, different label.

**Proof (d) — Write share/join: BLOCKED at a new, UI-level failure point (rule 7 reached after 3 attempts; join itself untested).** Write (`org.laptop.Write`, present in the image) launched on BOTH guests with the same fresh aid `n46_wr1_1797944223` — the activity-id discovery/launch path worked (B's Write started cleanly against A's aid). But A's Write **ShareButton never opened its RadioPalette under synthetic input**: AT-SPI reports `button|Private|596,69,69,75`; centre (630,106) clicked twice (scripted + interactive) and hovered — click reported delivered, window frontmost confirmed by screenshot, but no palette frame appeared in the AT-SPI tree and no channel for the aid was ever created on either side (Chat's identical widget opens on the same click pattern). Failure recorded exactly per the row instruction; next-run options: (i) dump both toolbars' full AT-SPI subtrees and compare widget states, (ii) try Memorize, (iii) drive the share via the stock D-Bus property/call the button makes. **The join-wall fix itself is unaffected by this** — (c) proves the transport; (d) is confirmatory for a second activity type.

**N47 status:** per A-193 §4 the N47-first path was NOT triggered (lead 1 greens (c)). Empirical note for the architect's ruling: multicast worked in-guest on the stock kernel WITHOUT `CONFIG_IP_MULTICAST=y`, so N47 is not needed for the VM proof; its Wi-Fi-AP-snooping rationale stands for real hardware regardless — architect decides whether N47 still proceeds as written.

### Evidence index — `workshop/reports/n46-evidence/n46a193-lead1/`
| File | What |
|---|---|
| c1-a-received-bubble.png | A after exchange: Bravo's blue bubble (scrolled top) + Alpha's red "hello from alpha" |
| c2-b-both-messages-banner.png | **B: both bubbles (Bravo right-aligned, Alpha left) + "Alpha is here" banner** — strongest single frame |
| c3-a-after-share.png / c4-a-pre-share.png / c0-a-first-check.png / c5-b-pre.png | share-state sequence both guests |
| d1-a-write-toolbar.png / d2-a-write-after-share-click.png | Write toolbar expanded, ShareButton present, NO palette after click — the (d) blocker |
| d3-a-write-launched.png / d4-b-write-joined.png | Write launched on both guests, same aid |
| lan3-{a,b}.pcap + lan4-{a,b}.pcap | in-guest AF_PACKET eth0 captures: lan3 = join+messages window, lan4 = Write-attempt window |
| capture-stats-{a,b}.txt | frame/multicast counts + per-destination mc stats, windows 3+4 |
| channels-{A,B}.txt | full Telepathy channel dumps post-exchange (MucChannel/3 + TubesChannel3, Members=[1,2]) |
| netstate-{a,b}.txt | `ip route` (224.0.0.0/4 dev eth0), `ip route get`, avahi clique records incl. eth0 |

### Harness state left behind (this run)
VMs A/B UP (2246/2247); D74 tenant (2231) untouched. A's Chat shared+fed on `n46_cca2_…` (still federated, Members=[1,2]); B's Chat joined same. Write activities still running on both (aid `n46_wr1_1797944223`, A private/unshared). Multicast routes applied (non-persistent). All guest capture processes stopped/collected (CLEAN both). No image changes; probes/scripts in guests' /tmp + smarty /tmp only. smarty: N45 build finished green (see TASKS N45 row), 134 G free.

---

## (d) Write share/join — cron-0530 progress: mechanism UNBLOCKED, A-side SHARE proven, B join pending one relaunch fix (~06:30 PST)

### What was found (this run)

1. **Option (i) done — widget-state comparison.** New probes staged in-guest (`atspi-states.py` = roles+extents+STATE FLAGS walker; `tp-probe.py` = Telepathy channel walker; both committed under `workshop/reports/n46-evidence/n46d-20261222/`). Result: Write's `Private` ShareButton and Chat's `My Neighborhood` ShareButton are in **identical healthy states** (SENSITIVE, ENABLED, SHOWING, VISIBLE, FOCUSABLE) — the insensitivity hypothesis is **rejected**. Bundle metadata too: Write declares `max_participants = 6` (activity.info), so sugar3's `ShareButton.__init__` disable path (`max_participants == 1`, widgets.py) does not apply. (Housekeeping: Chat WAS still running on A — pid 3852, aid cca2; an earlier case-sensitive ps pattern missed it.)
2. **The palette opens fine on a SINGLE click.** Live experiment: one XTEST click at (630,106) — the button centre, 120 ms hold, via `click_xy.py` — and within 1 s the RadioPalette frame **appears in the AT-SPI desktop tree** at (596,144,225,176), directly under the button, ACTIVE, containing the two radio buttons (Private CHECKED + My Neighborhood). Evidence: `a-states-before-click.txt` vs `a-states-after-click-palette-open.txt` (+17 nodes, new frame). **Leading explanation for the old blocker:** the previous run clicked TWICE ("scripted + interactive") — `RadioMenuButton`'s invoker has `toggle_palette = True` (radiopalette.py:30), so the second click CLOSED the palette again, and the after-the-fact tree check saw nothing. One click = palette. The rule-7 wall was a harness-side input-pattern artifact, not a widget defect.
3. **A-side SHARE proven through stock UI.** Click on the My Neighborhood radio (763,268) → `activity.share()` fired: Write's ShareButton label flipped **Private → My Neighborhood** (`__update_share_cb` on the `shared` signal — `a-post-share-labels.txt`), and A's Telepathy tree now carries **`MucChannel TargetID = n46_wr1_1797944223, Requested = 1`** on the salut connection (`a-channels-probe.txt`) — the old wr1 aid is now a real room. (Members/RemotePendingMembers read NotImplemented via Properties.Get on this mc5 build — same probe limitation as the (c)-era files; channel presence + label flip + Requested=1 are the evidence here.) Screenshot: `d-a-shared.png`.
4. **B join — pending, mechanism known, one env var to align.** B's old Write (launched BEFORE the room existed) never joined — its startup `get_activity` found nothing and it sat waiting; killed for the relaunch attempt. Relaunch with the same aid (`-a n46_wr1_1797944223`) hit sugar-activity3's usage error (bundle resolution) in both my single-line and the verbatim `n46-launch.sh`-shape attempts (`b-channels-probe.txt` + relaunch log in evidence). **Diagnosis:** A's WORKING Write (pid 4496) runs with `SUGAR_ACTIVITY_ROOT=/tmp/n46_wr1_1797944223` — a PER-AID root, not the generic `/tmp` that `n46-launch.sh` exports — and its full working env is captured from `/proc/4496/environ` (reproducible next run). Next-run step: relaunch B's Write with that env shape (verify `/usr/share/sugar/activities/Write.activity` present on B), probe B's channels for wr1, screenshot both sides → **(d) GREEN**.

### State left running (do NOT kill — next run needs it)

- **A: Write pid 4496 SHARED** (room `n46_wr1_1797944223` live, button = My Neighborhood); Chat pid 3852 (cca2, federated).
- **B: no Write** (killed for relaunch); Chat pid 3729 (cca2).
- Multicast route fix (`ip route add 224.0.0.0/4 dev eth0`) still in place on BOTH guests (no reboots since the 00:45 seed reboot).
- N45 guest stopped (N45 row closed this run); D74 tenant (2231) untouched throughout. No image changes; probes/scripts in guests' /root + /tmp and smarty only.

### Harness note for K30 (A-194 §4, acked 2026-12-22)

The VM route fix (`ip route add 224.0.0.0/4 dev eth0`) is a **harness artefact**: QEMU slirp gives the
guests two interfaces and room multicast was following the default route out eth1/slirp. A real XO has
ONE interface with the default route on it, so the fix neither exists nor should be needed on hardware.
**If K30 fails to join: check `ip route` first** (default route on the Wi-Fi interface), then look at
IGMP/AP snooping — that is what N47 addresses.

## (d) Write share/join — GREEN: N46 COMPLETE (cron-0630, 2026-12-22 ~06:30–06:55 PST)

**Result: (d) passes on Write through the stock UI — the A-194 §2 pass criterion.** With this,
all four N46 proofs (a)–(d) are GREEN and the row flips `done`. Full record + evidence:
`workshop/reports/n46-evidence/n46d2-20261222/` (20 files). No image/source changes anywhere in the
whole N46 arc — sugar3/jarabe/telepathy behaved per source at every step; every blocker we hit
was harness-side (double-click toggle artifact, then a wrong `SUGAR_ACTIVITY_ROOT`).

### The one-line fix that closed (d)

B's join relaunch needed the **per-aid** activity root, matching A's working Write:
`SUGAR_ACTIVITY_ROOT=/tmp/<aid>` (captured from A's `/proc/4496/environ`), not the generic
`/tmp` that `n46-launch.sh` exported, plus cwd = the bundle dir. With that shape B's Write
launches clean (no sugar-activity3 usage error) and joins A's room through the stock sugar3
path. Script: `n46d2-20261222/n46-launch-write-aid.sh` (sha-verified both ends).

### Clean reproduction (fresh aid `n46_wr2_1797950471`, single boot generation)

1. **A shares via stock UI** — three XTEST *single* clicks, each AT-SPI-verified:
   frame button (109,34) → ActivityToolbar expands + ShareButton "Private" (596,69,69,75);
   ShareButton centre (630,106) → RadioPalette frame (596,144,225,176) with Private +
   My Neighborhood radios; My Neighborhood centre (763,268) → **label flips to
   "My Neighborhood"** (`activity.share()` fired) + `MucChannel/1` + `MucTubesChannel1`
   + DBusTube for wr2 appear on A's salut connection. Trees: `a-tree-{1..4}-*.txt`;
   screenshot `n46-d2-a-shared.png`. (ShareButton renders icon-only in this build — same
   rendering as the accepted (c)-era shots; state is AT-SPI-read, as in every prior acked proof.)
2. **B joins via the stock sugar3 path** — Write launched with the same aid + the per-aid
   root; clean start (`b-write-wr2-launch.log`, no usage error).
3. **Federation proven** — `n46-members.py` (Group.GetMembers) on BOTH sides:
   **`MucChannel/1` + `MucTubesChannel1` wr2, `GetMembers=['1','2']`, Local/RemotePending
   `[]`, SelfHandle=1**, and the **same DBusTubeChannel suffix `_1_1698900688`** on both
   connections (one tube pair). Identical signature to the accepted (c) proof. Raw output:
   `wr2-probes.txt`. B screenshot: `n46-d2-b-joined.png`.

This reproduces the earlier wr1-generation capture (`pre-incident-probes.txt`: wr1 room
also reached `['1','2']` both sides before the VMs were restarted), so (d) is proven twice
on two independent aids.

### Incident record (disclosed, per the collaboration model)

While setting up the screenshot capture I sent the QEMU-monitor **`quit`** command during a
"screendump test" — `quit` exits the emulator, so **both N46 guests died** (~06:36 PST). This
was my harness error, not an image or guest fault. Recovery: relaunched both VMs from their
on-disk images via `relaunch-n46-vm.sh` (B-as-listener first, then A; byte-verified script),
re-applied the non-persistent multicast route, and redid the whole (d) cycle from scratch on a
fresh aid — which is why the record above is a single clean boot generation. The wr1-generation
membership readings had already been captured and are preserved in `pre-incident-probes.txt`.
**Harness lesson for the skills file:** never send `quit` to a QEMU monitor you want to keep;
`screendump <file>` alone (then close the connection) is the safe capture pattern — now encoded
in `n46-shot.sh`. The D74 tenant (2231) was never touched. No model server touched.

### State left running (for K30 prep / follow-ups)

- **A: Write (pid 436) SHARED** on wr2 (button = My Neighborhood); **B: Write (pid 517) JOINED** wr2.
  Both guests federated on the wr2 room (members ['1','2'] both sides).
- Multicast route fix re-applied on both guests post-reboot (non-persistent; lost on reboot).
- smarty: no builds running; D74 tenant (2231) untouched; ~134 G free.

### Next up (board order)

N46 `done` → **N47** (A-194 §3: PROCEEDS as written — CONFIG_IP_MULTICAST on a branch off
`n37-rehearsal`, bzImage/resident cost via the N41 method, rerun N46 (c) on it) → D86 (syslogd
FAIL) → D85 (COLLABORATION.md). K30 stays owner-gated (real hardware); its prerequisite note
(harness-artefact route fix; check `ip route` first) is already written into the harness notes above.
