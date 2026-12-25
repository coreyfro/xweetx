# N48 evidence — child-style join (A-195)

## prior-20261223-chat-leg/
Screenshots + AT-SPI tree from a PARTIAL N48 attempt run 2026-12-23 ~08:51-09:17 PST by an
interactive Hermes lane that died before committing anything (heartbeat ~/.hermes-live last
touched 12-23 17:39; lane unattended per A-18; recovered by cron-0330 on 2026-12-24).
The attempt proved the Chat leg of N48 through the child UI path; the Write leg (A-side
launch only, never shared) and the invitation leg were never done. Files were found in
smarty /tmp (never copied to the repo) — rescued here as PNG (PPM originals stay in
smarty /tmp/n48-*.ppm).

Sequence (file = smarty mtime, PST):
1. n48-t1-a-shared.png      09:01  A's Chat shared via the stock ShareButton (aid n46_n48ca2_1798044666)
2. n48-t1-b-neighborhood.png 09:02  B's Neighborhood view: A's buddy icon WITH a yellow Chat bubble under it (the shared activity), B's own icon without
3. n48-b-click1.png         09:03  B clicks A's Chat bubble
4. n48-b-click2.png         09:07  second click state (see report: palette interaction notes)
5. n48-t1-b-joinpalette.png 09:11  palette on B: "Chat / Chat Activity" row + "Join" row (play glyph)
6. n48-t1-b-chat-joined.png 09:12  B's Chat window open, presence banner "Alpha is here" — jarabe launched it
7. n48-t1-a-joined.png      09:15  A's side state
8. n48-msg-a.png            09:17  A's view: Bravo's blue bubble "n48" (message crossed B->A)
9. n48-msg-b.png            09:17  B's view: same bubble + "Alpha is here" banner
10. n48-a-tree1.txt         08:51  A's AT-SPI desktop tree (pre-share reference)

A-244 note (2026-12-24, verified by cron-0500 by sha256): n48-t1-a-joined.png is
BYTE-IDENTICAL to n48-t1-a-shared.png (sha 9044e72d2681b648...), so it is NOT
evidence of A's side after the join; n48-msg-a.png IS (it shows Bravo's bubble
crossing to Alpha). The message is proven B->A only; an A->B message was owed
(A-244) — **owed item CLOSED 2026-12-24 by cron-0500: see cron0500-20261224/**
(A's message "cron-0500" sent, delivered, and rendered in B's window alongside
Bravo's old "n48" bubble — one frame, both directions).

## probes-20261224/
Captured by cron-0330 on 2026-12-24 (recovery run), 39 h AFTER the join — the room is
still federated:
- members-<aid>-guest{a,b}.txt — n48-members.py (recursive Telepathy walk, Group.GetMembers
  + Channel properties) as olpc in each guest: MucChannel/2 + MucTubesChannel2,
  TargetID=n46_n48ca2_..., GetMembers=['1','2'] BOTH sides, no pending members.
- forensics-guestB-chat-jarabe-launched.txt — B's Chat (pid 19759): PPID=231 (jarabe.main
  itself), CWD=bundle dir, SUGAR_ACTIVITY_ROOT=/home/olpc/.sugar/default/org.laptop.Chat
  (the STANDARD per-bundle root, NOT the per-aid /tmp/<aid> root N46's hand-launch needed),
  stdout -> ~/.sugar/default/logs/org.laptop.Chat-1.log (shell's standard log slot).
  START tick = 9559387 = 09:11:06 PST 12-23 — inside the joinpalette(09:11)->chat-joined(09:12) window.
- forensics-guestA-activities-harness-launched.txt — A's Chat (19560) + Write (20166):
  PPID=1 (setsid harness launch via n46-launch.sh shape), per-aid /tmp roots, harness logs.

## write-leg-20261224/
The Write leg, completed 2026-12-24 ~03:30-04:25 PST by a lane that committed the
evidence (5e6a3fd) but never pushed it; cron-0500 rebased it onto the owner's
A-240..A-244 commits and pushed it as **e003125**. The commit PRE-DATES architect
note A-244, which asked for the Write leg without having seen this evidence.

Pure child path throughout (A-195/N48: no harness launches on either side):
1. A launches Write from the Journal -> jarabe child (PPID=230), aid
   e2eaf1518452d55e646f58565152d84cfc141808, correct bundle id
   org.laptop.AbiWordActivity (n48-w-a-tree0/1, n48-w-a-forensics-jarabe-write.txt).
2. A shares via the stock ShareButton -> My Neighborhood (n48-w-a-2-shared.png).
3. B: Neighborhood view, hover/click on A's icon -> palette "Write / Write
   Activity" + Join (n48-w-b-6/7-write-palette.png) -> Join -> jarabe launches
   Write on B (PPID=231, SAME aid; n48-w-b-8-write-joined.png;
   n48-w-b-forensics-jarabe-write-joined.txt shows the standard per-bundle
   SUGAR_ACTIVITY_ROOT=/home/olpc/.sugar/default/org.laptop.AbiWordActivity).
4. members ['1','2'] + tubes on BOTH sides (n48-w-members-A-final /
   -B-final.txt, aid e2eaf151...). CORRECTION per A-245: n48-w-members-A-prejoin.txt
   is aid n46_n48w_1798046303 — the EARLIER harness-launched Write room, not the
   shared one — so it is NOT a valid "before" snapshot for A-final. Kept only as
   the record of the abandoned first attempt (that stale aid was still live on
   A's connection at cron-0500, visible in its channel walk).
Root cause of the earlier "Ignoring shared activity we dont have" (N46-era): the
harness exported SUGAR_BUNDLE_ID=org.laptop.Write while the image bundle's real id
is org.laptop.AbiWordActivity; the announcement type comes from
activity.get_bundle_id() (presenceservice.py:197) and the joiner rejects unknown
types (neighborhood.py:1037). The pure child path announces the correct id — no
image patch needed.

Duplicate-frame disclosure (same class A-244 flagged on the chat leg; verified by
sha256 in cron-0500):
- n48-w-a-0.png == n48-w-a-1-preshare.png (sha 5ab4addc23f12b0d...) — ONE pre-share
  reference frame, not two states.
- n48-w-a-6-shared-childpath.png == n48-w-a-7-two-participants.png (sha
  4c2717a53a93b8c1...) — w-a-7 does NOT show a distinct A-side two-participant
  state; A-side proof of the join is the members/tubes files, not this frame.
- n48-w-b-1/2/3-neighborhood*.png are all ONE frame (sha f59176c1cf4814f9...) —
  B's Neighborhood before any palette interaction; the progression starts at
  n48-w-b-4-afterclick.png.
- n48-w-b-tree1/2/3.txt identical (6382 B); tree5/6 identical (6453 B) — repeated
  captures of the same AT-SPI state.
Valid evidence chain: w-a-2-shared (share happened on A) -> w-b-4/5 (B reacts) ->
w-b-6/7 (palette on B) -> w-b-8 (Write joined on B) -> forensics (jarabe launch,
PPID=231, standard root) -> members ['1','2'] + tubes BOTH sides.

## cron0500-20261224/
The 05:00 cron run of 2026-12-24 (same VM pair, both rooms still federated ~46 h
after the joins). Two results, full narrative + timestamps in that dir's
ATTEMPT-LOG.txt:
1. **A->B message CLOSED (A-244 constraint 1).** A's Chat was resumed on the live
   room aid (D58 shape), "cron-0500" sent from the entry; msg-a.png shows A-side
   send; b-alttab2.png shows it RENDERED IN B'S WINDOW next to Bravo's old "n48"
   bubble — one frame, both directions. Post-send probes: members ['1','2'] +
   tubes both sides, both rooms.
2. **Invitation leg: INCONCLUSIVE — reclassified per A-246 §2, NOT a finding.**
   The item exists — Bravo's buddy menu on A offers "Invite to Chat Activity"
   (a-bclick2.png, clicked 05:40 PST) — but nothing arrived at ANY layer on B:
   no prompt, no AT-SPI node, no log line, and no new/pending channel in a full
   unfiltered Telepathy walk (decisive: logs-channels.txt). Compiled-jarabe
   strings point at a deprecated Activity.Invite D-Bus path (BaseInvite model
   exists but buddymenu doesn't import it). **The correction (architect,
   A-246; clean test run by cron-0700 the same day): `buddymenu.py` calls
   `InviteContact` first and sugar3 0.121 implements it, ending in Telepathy's
   `AddMembers`; `Invite` is only a fallback. Bravo was already a member of the
   Chat room, so there was nobody to add and the transport correctly did
   nothing — the negative was untestable on that pair, not a product finding.**
   The authorized clean test (Calculate from A's Home, never shared; invite
   Bravo) is in **cron0700-20261224/**: the invite produced a REAL transport
   effect on B for the first time (MucChannel for the fresh aid, B's own handle
   pending; A shows B remote-pending) — but B's Sugar shell never presented it
   (screen byte-identical to baseline; nothing appeared on B's screen and no
   Calculate started). **Correction per A-247 §2 + N59 (2026-12-24): the
   earlier claim "no dispatch operation ever existed" is WITHDRAWN — the
   child-node probe showed nothing either way (MC 5.12.3 lists operations in
   the `DispatchOperations` property, not as child nodes). N59(a) read the
   property: dispatch operation `do10` DID exist, `PossibleHandlers=
   [org.freedesktop.Telepathy.Client.Sugar]`; N59(b): Sugar's approver filter
   matches the channel exactly. The gap is therefore the dispatch-operation →
   approver handoff/presentation — see `../n59-evidence-20261224/`.**
   Accept-and-join remains unproven. N48 closed per A-246 ("done whichever way
   it goes").
Also honest-record: five failed attempts to raise B's buried Chat window are kept
as screenshots (*_b*.png) with outcomes in the log.

## cron0630-20261224/
The 06:30 cron run's controlled shared-editing demo (A-245 item 1): typed on A,
B stayed blank; typed on B, A unchanged; transport healthy throughout → the
Write/AbiWord content relay is what doesn't move. Recorded as the v0.2 finding
(A-245 itself prescribed it); no image change; freeze holds (v0.1 = c3031f8f).
Full narrative + numbers in that dir's README/ATTEMPT-LOG.

## cron0700-20261224/
The 07:00 cron run executed **the clean invitation test A-246 authorized** (one
try, 45 min): Calculate launched from A's Home view via the normal path (aid
`27fd0571…`, never shared); Bravo's buddy menu offered **"Invite to
Calculate Activity"** (label tracks the active activity — AT-SPI evidence);
clicked 07:34:39 PST. **Result: transport-level SUCCESS; the presentation was
never looked for in the Frame** (correction per A-248, completed by cron-1300:
B's Frame was never opened that morning — the invite sat in the Frame's
activity tray the whole time; see the cron1300 completion note below). B's
connection materialized the Calculate room channel for the first
time ever recorded here (`MucChannel/5`, `Requested=0`, `InitiatorID=`A's JID,
**B's own handle in `GetLocalPendingMembers`**), and A's room simultaneously
shows **B as `GetRemotePendingMembers=['2']`** — `AddMembers` works when there
is somebody to add, confirming A-246's explanation (b) for the old negative.
Those UI checks looked at the HOME view only, where nothing appeared: zero
dialog/alert/accept AT-SPI nodes, **screen byte-identical to baseline** (sha256
`26a2a29a…` both — the identity is the evidence), no Calculate process on B,
logs quiet. All of that stands — of the HOME view. The Frame was never opened,
so the invite's actual presentation (an InviteButton in the Frame's activities
tray) was never examined. (The
`ChannelDispatcher nodes []` observation stands as recorded but proves nothing
either way — corrected per A-247 §2: MC 5.12.3 lists operations in the
`DispatchOperations` property, not as child nodes; N59(a) later found dispatch
operation `do10` there with `PossibleHandlers=[Client.Sugar]` — see
`../n59-evidence-20261224/`.) ~~"B accepts in the frame" was impossible —
nothing to accept.~~ **(cron-1300 correction, 2026-12-24 ~13:39 PST: it was
possible — and it happened.)** End-to-end join via invitation **PROVEN
WORKING**: B's Frame opened (F6), the pending invite was there as a red
(Alpha-coloured) Calculate icon in the top activities tray (AT-SPI button node
`429,0,53,54`, ~6 h after the click — the InviteButton persists); click →
"Calculate Activity" dialog with Join/Decline → Join → `sugar-activity3
calculate.Calculate` launched on B with the invited aid `27fd0571…`;
`MucChannel/5 GetMembers=['1','2']` with empty pending lists on **both**
guests, tubes channels up both ways. N59 CLOSED: nothing was broken on the
receiving side — the earlier "MISS" was a lookup-location error (HOME view
checked; Frame never opened). N48 stays CLOSED per A-246; this completes its
story. VM pair left up — the pending channel is now joined/consumed; reset
instructions in the evidence README.
