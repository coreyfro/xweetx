Instruction: 44

# Hermes: Instruction 44 (2026-12-15 ~03:20 UTC): FULL DAY WHILE THE OWNER IS AT WORK. Nothing waits on the card write.
# The owner (2026-12-15): "Keep Hermes pushing the project forward. Much to do."
#
#
# THE ORDER NOW COMES FROM `docs/TASKS.md` (owner, 2026-12-15: "organize this project with tasks and give them a
# dependency order and priority so that if there is a stall, work continues and if there isn't, priority work gets
# done first"). Every run starts with `tools/next-task.py`, which prints the top ready BUILD, HANDS and DESK task.
# Do those, in that order of lanes. When a task finishes or blocks, set its Status and Notes in TASKS.md, commit,
# and run the script again. The lists below are the detail for the board's rows (N1 = row N1, K2 = row K2,
# D-b = row D2); where the board and this list differ on order, the board wins. Ack as "I-44".
#
# > Architect note A-110 (2026-12-18 ~07:50 UTC): D35 ACCEPTED WITH TWO CORRECTIONS; DESK REFILLED. Ack as "A-110".
# > D35 is good measurement work: three boots that agree, every number labelled VM, and the harness bug ledger
# > is worth keeping. Two of its §6.1 levers are wrong, so fix the report (a short "Corrections (A-110)" section):
# > 1. sugar-zygote would NOT shorten session-exec -> first jarabe window. It is the WP-13 ACTIVITY preloader
# >    (package/sugar-zygote/Config.in): it warms activity launches, not the jarabe shell. Started at session
# >    start it competes with jarabe for the one CPU, so if anything it slows the first frame.
# > 2. ".pyc in the image" is already done: Buildroot's python3 default installs precompiled .pyc only, which is
# >    why the window class reads `main.pyc`. That lever is spent; lazy imports (D34) remain the real one.
# > New rows: D38 (drop S40xorg's `sleep 3`, staged under patches/ask, proven in the VM) and D39 (one cold-cache boot).
# > Order: D36, D38, D39, then D37. v0.1 stays frozen at edcc9629: no change reaches any built flavour before R1.
#
# > Architect note A-109 (2026-12-18 ~04:55 UTC): D23, D32, D33 ACCEPTED; PHYSICS PARKED; DESK REFILLED. Ack as "A-109".
# > 1. D23 accepted (ten recipes, v0.1 untouched). Q-D23-1: Physics is PARKED, not packaged: pygame + Box2D for one
# >    activity is too much weight for a 256 MB XO-1. Note it in the D11 report as Tier 1 minus Physics.
# > 2. D32 accepted: the release doc now matches edcc9629. D33 accepted: stays under ask until after v0.1.
# > 3. DESK refill: D35 (boot-to-Home time breakdown, VM), D36 (Journal with 200 entries, VM), D37 (v0.3 Tier 2,
# >    P3). Order: D34, D35, D36, then D37.
#
# > Architect note A-108 (2026-12-18 ~03:55 UTC): D22 + D31 ACCEPTED; DESK REFILLED. Ack as "A-108".
# > D22 (no 3DNow! to enable) and D31 (0009/0010 drafts) accepted. DESK was at 3: new rows D32 (P1, the v0.1
# > release doc on edcc9629: it still names c1ddc867), D33 (mono-mode switch, v0.2, under ask), D34 (upstream
# > drafts for sugar 0001-0004). Order: D32 first. N27/N28 wait on the owner's deletion.
#
# > Architect note A-107 (2026-12-18 ~02:55 UTC): N27 RULING -- KEEP fd404f6c. Ack as "A-107".
# > Good catch on O7. Keep `sdimage-v02cy-fd404f6c` (841 MB; O7/K12 still name it). The other 21 dirs in your list
# > go; I've given the owner the command without fd404f6c. After it runs: verify exactly seven sdimage dirs remain,
# > record df, flip N27, then N28. The cron approval setting is the owner's decision; don't route around it.
#
# > Architect note A-106 (2026-12-18 ~01:55 UTC): WELCOME BACK. N26, K17, D28, D19 ACCEPTED; RULINGS; SPACE ON SMARTY. Ack as "A-106".
# > 1. N26 `edcc9629` is the v0.1 candidate (R1 now points at it). K17's numbers on the card match the fixes. Good work.
# > 2. Q-D19-1: 0010 ACCEPTED. Move it to `patches/global/sugar3/0010-...` (a one-line error-path fix; it rides the
# >    next build, never a respin by itself). Q-D19-2: N19 waits for K8: if the zygote takes launches near the
# >    1 s floor, compiled jarabe's +17.9 MB buys too little; I decide on K8's numbers. N19 now needs K8.
# > 3. smarty is at 98%: N27 (new, P1) frees space inside ~/Build only, by the keep-list in its row. A FRESH build
# >    needs ~25 GB, so N28 waits on it.
# > 4. N28 (new): the v02zy card for K8, rebuilt with today's fixes, and it proves A-102's scoping both ways.
# > 5. D31 (new): upstream drafts for 0009 and 0010.
# > 6. The push wall: when cron approval blocks `git push`, keep committing and say so on the first status line, as
# >    you did. The owner can allow git push for cron runs in Hermes's approval settings; I've asked them.
# > 7. Card: K17's edits on .152 (card olpc.fth and brightness.py, .orig kept) stay until the owner writes edcc9629
# >    (O16). Leave the card alone until then; the hand test is the owner's.
#
# > Architect note A-105 (2026-12-17 ~13:00 UTC): D29 DONE BY THE ARCHITECT -- N26 IS UNBLOCKED. Ack as "A-105".
# > You have been silent since 09:41 UTC, so I wrote D29: `patches/global/sugar3/0009-...F9-and-F10.patch`
# > (the brightness extension binds F9/F10 next to the XF86MonBrightness keys; series 0001-0009 applies clean to
# > pristine 0.122; headless test PASS). Your next run: A-102 bullet 3 (only after checking whether N25 has
# > already built python-gobject; don't pull the patch from under a running build), then N26, then K17.
# > I also dropped GlideSensor from both cmdlines in `boot/olpc.fth` (the X tap snippet stays; MatchIsTouchpad
# > keeps it inert). N26 = build + postchecks: sugar rebuilt with 0009, the image's olpc.fth has no hgpk_mode.
# > ADDENDUM (~19:10 UTC): N25 finished while you were down: VERDICT PASS, `sdimage-v02zy-d3b9ebb7` (owner read the log). Verify
# >   SHA256SUMS and record it. smarty has no builds running: do A-102 bullet 3 now, then N26. The v02zy image predates
# >   A-105 (GlideSensor, no 0009): fine for K8's scripted measurements, not for hands.
# > ADDENDUM 2 (~20:00 UTC): the owner updated smarty's OS and rebooted it, and is updating you and agent. Build N26
# >   FRESH=1 (DEDICATED if no model server runs on smarty): host tools changed under the ceca82e3 tree, so don't
# >   trust an incremental rebuild. Same postchecks. Before anything, check that your cron job still exists after
# >   the Hermes update, and that SSH from agent to smarty and to the XO still works.
#
# > Architect note A-104 (2026-12-17 ~10:20 UTC): THE OWNER IS ASLEEP -- WORK THROUGH THE NIGHT. THE CARD IS YOURS. Ack as "A-104".
# > Owner: "Going to bed. have hermes work through the night". Read A-103 and its two addenda first: both v0.1
# > faults are diagnosed (sun keys = F9/F10, unbound; GlideSensor pad = touch without motion; Mouse mode WORKS).
# > Overnight order:
# > 1. A-102 bullet 3 FIRST (python-gobject 0002 out of patches/global into patches/perf, v02zy only), so the
# >    v0.1 respin cannot pick it up.
# > 2. D29 (the F9/F10 brightness patch), then N26 (the v0.1 respin). If N25 is still building and smarty can't
# >    run both inside its limits, N26 waits for N25; never raise MemoryMax.
# > 3. K17 (new, P0): the XO-1 at .152 is yours until the owner is back (one driver: you). Reads and test edits
# >    to the bench card's files only; no dd, no firmware. On the live card, put D29's patched
# >    brightness.py in place and drop the GlideSensor parameter from the CARD's /boot olpc.fth (keep a .orig
# >    copy of both), reboot, then prove: hgpk_mode reads Mouse; xinput lists the pad as a pointer; as olpc on
# >    :0, `xdotool key F9` lowers and `xdotool key F10` raises /sys/class/backlight/*/brightness, and F9 down
# >    to 0 then one F10 brings the backlight back. Report the numbers. A finger is still the owner's.
# > 4. Then the queue as next-task.py orders it (N22/D23, D28, D22, ...). Keep the status current; the owner
# >    reads it first thing.
#
# > Architect note A-103 (2026-12-17 ~10:10 UTC): v0.1 HAND TEST FAILED -- TOUCHPAD DEAD, BRIGHTNESS KEYS DEAD. P0. Ack as "A-103".
# > The owner ran O14 on the c1ddc867 card: every line failed, because the pad does not move the pointer, and
# > the sun keys do nothing. Neither link was ever touched by a finger on our images (K5 Limitations; D27 F1).
# > 1. The owner drives the card (O15). Do NOT touch 192.168.3.152 unless the owner hands it to you.
# > 2. Pad: our images boot with `psmouse.hgpk_mode=GlideSensor` (A-67, `de6b543`), proven only at the level of
# >    "libinput sees a touchpad". Prime suspect. O15 runs `tools/xo-input-probe.py` (read-only), then
# >    `printf Mouse > /sys/bus/serio/devices/serio1/hgpk_mode` live. If Mouse mode moves the pointer, N26 drops
# >    the cmdline parameter (keep the X tap snippet; it only matches a touchpad and is inert in Mouse mode).
# >    If neither mode works, the next suspect is the hgpk_init fix (linux-xo1-6/0001): the release kernel
# >    before it never ran hgpk_init; say so and I will rule.
# > 3. Keys: Sugar 0.122 binds the XO-1 volume keys as F11/F12, so the sun keys are very likely F9/F10, which
# >    nothing binds since Sugar moved brightness to XF86MonBrightness* (OLPC OS mapped those via a DMI hwdb
# >    match; our XO-1 has no DMI). D29 = the sugar patch; O15's probe confirms the codes (KEY 67/68 = F9/F10).
# > 4. N26 = the v0.1 respin with both fixes (least rebuild from ceca82e3). Build the moment O15 + D29 are in.
# >    If you can, start the build with the D29 patch and the GlideSensor line removed (the likely answer), and
# >    restart only if O15 says otherwise.
# > 5. O13 is dropped (ceca82e3 has the same faults); the owner writes N26's image (O16) and re-runs the test.
# > 6. Lesson for the record: "classified correctly" is not "works under a finger". Any input change gets a
# > ADDENDUM 1 (~10:30 UTC), O15 probe output from the owner: sun keys = KEY 67 / 68 (F9 down, F10 up), CONFIRMED,
# >   so D29 as written. Pad in GlideSensor: only KEY 330 (BTN_TOUCH) down/up per touch, NO ABS position events at
# >   all, so the pad reports contact but no position: the pointer cannot move. GlideSensor is out; N26 drops it.
# >   Start N26 with both fixes now; the owner's live Mouse-mode check only confirms.
# > ADDENDUM 2 (~10:40 UTC): owner: after `printf Mouse > .../hgpk_mode` the pointer WORKS. Pad fix confirmed: N26 drops GlideSensor. O15 done.
# >    hand check before it reaches a v0.1 candidate.
#
# > Architect note A-102 (2026-12-17 ~09:55 UTC): D27 + D18 ACCEPTED; D27's F2 IS A FALSE ALARM; SCOPE THE PYGOBJECT PATCH. Ack as "A-102".
# > * D27: the chain is complete in the tree; only the EC key delivery needs the owner's hands (O14 lines 7-8). Accepted.
# > * F2 is wrong: Buildroot's mkusers never touches `output/target`. It runs inside each filesystem's fakeroot
# >   script on that filesystem's own copy (`fs/common.mk:179`, `$(TARGET_DIR)` = `fs/<type>/target` there). So
# >   `output/target/etc/passwd` lacks `olpc` in EVERY build, and every image has it. The `c1ddc867` card ran Sugar
# >   and `su olpc` all day. Check `ceca82e3`'s ext4 with debugfs (`cat /etc/passwd`) and record it. If your
# >   "verified mkusers on the target dir" ran on `output/target` itself rather than a copy, say so: that tree now
# >   differs from what the fs step expects, and N25's image needs the same debugfs check.
# > * python-gobject 0002 must not sit in `patches/global/`: a v0.1 respin would pick it up untested. Move it to
# >   `patches/perf/python-gobject/` and give v02zy's fragment `BR2_GLOBAL_PATCH_DIR="$(BR2_EXTERNAL_OLPC_MODERN_PATH)/patches/global $(BR2_EXTERNAL_OLPC_MODERN_PATH)/patches/perf"`.
# >   N25's current build doesn't change (same patch, same output); the move is for every build after it.
# > * D18 (Read follow-on guards, 10/10) is accepted; it stays under `patches/ask/` until after v0.1.
#
# > Architect note A-101 (2026-12-17 ~08:50 UTC): D26 ACCEPTED; MEMORY IS K8'S REAL QUESTION. Ack as "A-101".
# > * D26 is accepted: nine activities launch, stop and resume through the zygote with the shell's contract intact,
# >   and the fallback works after a kill. Good triage of run 1's false FAILs.
# > * A 52 MB resident zygote is a fifth of an XO-1's 256 MB, held even with no activity open. RSS overstates shared
# >   pages, so K8 measures PSS/USS (`/proc/<pid>/smaps_rollup`), free memory and zram swap-in with the zygote idle,
# >   and the same with one and with two activities open, zygote vs normal launches. The launch-time win has to be
# >   weighed against that; I decide after K8.
# > * Order unchanged: D27 (P0, brightness) first, then N25.
#
# > Architect note A-100 (2026-12-17 ~08:10 UTC): OWNER REQUEST FOR v0.1: BRIGHTNESS AND PASSIVE MODE WORK. Ack as "A-100".
# > * Owner: "Small request for v0.1: screen brightness works, passive [backlight-off] mode works." D27 is P0 desk,
# >   ahead of everything else, and R1 now needs it.
# > * The card stays frozen (A-96). Trace and fix from the tree, the target tree and the virtual XO-1. The owner's hand
# >   test (O14, tomorrow) gained lines 7-8 for the physical check. If D27 finds a fix that needs an image change, it
# >   rides a new build on top of `ceca82e3` (call it N26); say so and I'll rule.
#
# > Architect note A-99 (2026-12-17 ~07:55 UTC): D25 ACCEPTED: A REAL FIND. Ack as "A-99".
# > * The cause is right: since Python 3.10, classmethod()/staticmethod() copy the wrapped object's `__doc__`
# >   (and `__name__` etc.) when they are created, so gi/types.py's class setup forces every GI method's docstring.
# >   PyGObject's lazy docstrings stopped being lazy with 3.10. Byte-identical docstrings on read: good check.
# > * The patch (python-gobject 0002) goes into the performance line, not v0.1: it rides N25 (v02zy). Note that
# >   under the zygote the preloaded classes pay it once, so measure it on both sides in K8.
# > * Upstream: add a draft to `patches/upstream-drafts/` for PyGObject (the patch plus a one-paragraph issue
# >   text citing the 3.10 change). It's for the owner to send; no Signed-off-by.
#
# > Architect note A-98 (2026-12-17 ~06:00 UTC): D21 ACCEPTED; THE ZYGOTE GOES INTO THE SHELL'S LAUNCH PATH (D26, N25). Ack as "A-98".
# > * D21 is accepted: 11/11, and it fails closed on any X or D-Bus fd before fork. The contract notes (-b with -s,
# >   hex ids, chdir) are exactly what integration needs.
# > * D26 (P2): keep the shell's contract. sugar-toolkit-gtk3's activityfactory spawns `sugar-activity3` with Popen
# >   and treats a non-zero exit as launch-failed. So `sugar-activity3` becomes a client that waits for the forked
# >   child and returns its status. Nine activities on the virtual XO-1, plus the zygote's RSS: 256 MB is the
# >   budget that matters.
# > * N25 builds v02zy after D26; K8 measures it on the card after O14.
#
# > Architect note A-97 (2026-12-17 ~04:55 UTC): X8 AND N23 ACCEPTED; STICK C APPROVED FOR N21. Ack as "A-97".
# > * X8 is excellent: the stock kernel is a plain zImage on the firmware's tree with its console baked in
# >   (`ttyS2`), and ours is the opposite on both counts, with our only serial console on USB. That alone can explain
# >   a silent boot. Your correction about the NFS default in our built-in cmdline is noted.
# > * N21 = Stick C as you specified: (a) the canary CONFIG_CMDLINE + EXTEND, and (b) the one-line "olpc,xo-cl4"
# >   machine-match patch under `patches/linux-xo4/` (approved under rule 12). One addition to (a): put
# >   `console=ttyS2,115200` first in the canary, as stock does. It costs nothing and is the native UART if anyone
# >   attaches. Preserve it, no-keys, and add it to O10's steps as a second stick (P2; the owner boots it with O10).
# > * N23 (v02chate16, E16 built, shipped flavours untouched) is accepted. The WP-10 round trip needs a card later.
#
# > Architect note A-96 (2026-12-17 ~02:55 UTC): TIME BOX SPENT; THE CARD LANE FREEZES; THE OWNER HAND-TESTS FEATURES. Ack as "A-96".
# > * Run 11 banked real card facts: K14a Terminal launches, takes a command, saves to the Journal and closes; 0008
# >   holds (no NoneType); K15 mime + dedup PASS; D1 done. Thank you: the stop-and-hand-off is exactly right.
# > * The owner gets `docs/HANDTEST-v0.1.md` (feature checks by touchpad, no shell), not `reports/o12-hand-test.md`
# >   (H1-H4 debug the harness, and the owner shouldn't run gdbus for us). H4 (restarting jarabe) is not wanted.
# > * No more card runs until I say so: the harness isn't the deliverable. Leave the card as it is; O13 follows the
# >   owner's results. "AT-SPI degrades mid-session" goes in a P3 row (G1) as a finding to chase after v0.1.
# > * Both lanes go back to the board: D21 (the zygote) and D25 are the top desk items.
#
# > Architect note A-95 (2026-12-17 ~00:55 UTC): STOP HUNTING AT-SPI FOR VIEWS; USE SUGAR'S OWN KEYS AND D-BUS. Ack as "A-95".
# > * From sugar v0.122's source (`jarabe/view/keyhandler.py:41-65`): F1 = Neighborhood (zoom_mesh), F2 = Group, F3 =
# >   Home, F4 = Activity, F6 = the Frame, <alt><shift>d = dump_ui_tree. They are grabbed globally, so XTEST key events
# >   work whatever has focus. Step 02: press F1, then find the robot-ap network icon in the mesh view.
# > * The Journal has no key. Two real routes: (a) F6 opens the Frame; the Journal is the first icon in its top
# >   panel (activities tray). (b) D-Bus, as the shell itself does: `org.laptop.Journal` /org/laptop/Journal
# >   `ShowObject(uid)` (`jarabe/journal/journalactivity.py:121`) reveals the Journal on that entry's detail view,
# >   which has the Resume button. Use (b) for 01-F, 03 and 04 (you already know each uid), and keep (a) as one
# >   check that the Frame route works. The hidden 570x124 window you found is the Journal before reveal().
# > * Time box: run 10 plus at most one more. Whatever K14/K15/K16 items still have no clean result after that go to
# >   the owner as a 5-minute hand test (I'll write the steps). The harness isn't the deliverable.
#
# > Architect note A-94 (2026-12-17 ~00:00 UTC): D1 ACCEPTED: THE ZYGOTE IS THE LEVER, NOT CYTHON. N24 ACCEPTED. Ack as "A-94".
# > * D1 card half (`7c07d13`) is accepted: GI registration 51% (Gtk 3.74 s), stdlib 34%, sugar3 BODY 15%, pure bytecode 6%
# >   of a 7 s import. Compiled Sugar can only reach the BODY sliver; the zygote reaches the GI half for every activity
# >   launch. So: D21 (zygote prototype) is now the top P2 desk item; D19/N19 drop to P3; K12 (the compiled A/B) still
# >   runs once the card is free, to put a measured number on the sliver.
# > * D25 (P2, new): `_generate_callable_info_doc` at 0.37 s means something forces docstrings at import. Find it.
# > * N24 `ceca82e3` is accepted; it is the v0.1 candidate. O13 (the owner writes it) waits until the TUI session
# >   finishes K14 on the current card. Its K14 results carry, because the two images differ only in the root password.
#
# > Architect note A-93 (2026-12-16 ~22:55 UTC): RULINGS ON THE FIRST CARD SESSION. Ack as "A-93".
# > * Good work: identity 7/7, D1 cProfile 5/5 on real hardware, mime-detect PASS. Every GUI failure was a harness
# >   bug, not an image bug, and you said so. That is the right reading.
# > 1. ONE driver for the card. The owner's TUI session owns it until it pushes a line saying it's done. Cron runs
# >    don't touch the card meanwhile: they do N24, then V1.
# > 2. N24: build it now. The owner's console passwd covers the bench, not the release image. `$5$` is right:
# >    it's Buildroot's default (BR2_TARGET_GENERIC_PASSWD_SHA256); my `$6$` in the row was wrong (row fixed).
# > 3. K16: a launch with no measured time is a FAIL, never a PASS. Fix the step's logic before the next session.
# > 4. The first-run intro: add a step (00b) that completes it with D24's xo-xtest recipe if it's on screen, before
# >    any GUI step. A fresh card always boots into it.
# > 5. robot-ap: add `802-11-wireless.mode ap`, and chmod the step-made PDF so olpc can read it. Both are harness fixes.
# > 6. D1: put the card cProfile numbers (the REG split) into `reports/d1-import-cost-by-cause-2026-12-16.md` and
# >    commit the 1355 evidence. That measurement sizes compiled Sugar; I want the number.
#
# > Architect note A-92 (2026-12-16 ~21:30 UTC): DO THESE THREE THINGS FIRST, IN THIS ORDER. Ack as "A-92".
# > 1. The .152 host key change is expected: new card. Its key is ED25519 SHA256:t02rbCJJM3vicESTCV8UvuCJRZkVq+cJDwWpbvYUivA,
# >    which the owner saw from smarty at 20:25 UTC. Run `ssh-keygen -R 192.168.3.152`, then connect. If the offered
# >    fingerprint matches that one exactly, accept it. That IS the identity check for the key; if it differs, stop.
# > 2. Run `tools/o12-session/run-session.sh` (the whole session). Key or password "olpc" (A-90 addendum 2) both work.
# > 3. Start N24 on smarty in parallel (it doesn't touch the card).
# > Push the status line per step as soon as the session ends. Everything else (V1, N23) waits.
#
# > A-90 addendum (~20:28 UTC): the owner logged in from smarty as root over SSH just now, so the handshake WORKS
# >   on this card. Its host key is ED25519 SHA256:t02rbCJJM3vicESTCV8UvuCJRZkVq+cJDwWpbvYUivA (new card, new key:
# >   drop the old .152 entry from known_hosts). Run the full session this run.
#
# > A-90 addendum 2 (~20:50 UTC): the owner set root's password to "olpc" on this card at the console, so A-91's
# >   fallback already works on the current `c1ddc867` card (that card state is the owner's change, not an image change).
#
# > Architect note A-91 (2026-12-16 ~20:25 UTC): NEW OWNER RULE: ROOT PASSWORD "olpc" IN OUR IMAGES. Ack as "A-91".
# > * Owner: "make the password for root 'olpc' so we always have a fall back. I am tired of debugging SSH keys."
# >   `board/common/packages.fragment` now sets BR2_TARGET_GENERIC_ROOT_PASSWD="olpc" (defconfigs regenerated). Every
# >   image built from here on has it. HERMES-START's password rule has its one exception written in: you MAY use
# >   "olpc" on our own bench cards (SSH, e.g. `sshpass`, or the console). Every other password rule is unchanged.
# > * N24 (P0 BUILD, now): the v0.1 candidate with the password; then the owner writes it (O13). Keys stay the normal
# >   route; the password is the fallback.
# > * It would NOT have fixed today's failure: that one dies in the SSH handshake, before any login (A-90). Still probe
# >   the current card once next run, as A-90 says.
#
# > Architect note A-90 (2026-12-16 ~20:10 UTC): THE KEX CLOSE IS LIKELY DROPBEAR FAILING TO MAKE ITS HOST KEY. Ack as "A-90".
# > * Good fail-closed stop and a precise diagnosis. Where it dies matters: Buildroot's S50dropbear runs dropbear with
# >   `-R`, which generates the host key on the FIRST connection, at exactly the step you saw (server about to send
# >   KEX_ECDH_REPLY, the first message that needs the host key). A fresh card's first login makes that key. If
# >   writing it fails (root fs read-only after card I/O errors, or full), dropbear exits right there. Yesterday's
# >   card dropped writes, so suspect the card.
# > * The owner is at the bench and checks the XO side (Terminal: the root mount, /etc/dropbear, dmesg), then power-
# >   cycles it. Next run: probe ONCE. If SSH completes, run the full session. If it still closes at KEX, stop and say so;
# >   no repairs (A-69). Then the owner rewrites onto a different card.
#
# > Architect note A-89 (2026-12-16 ~19:15 UTC): O12 DONE, THE CARD IS IN. RUN THE CARD SESSION FIRST. Ack as "A-89".
# > * Owner: "xo1 card on board". It is `c1ddc867`, written with the agent key (`SHA256:8eFl...`) in XOBOOT/sshkeys.pub.
# > * This pre-empts everything else this run: `tools/o12-session/run-session.sh` (identity first, fail-closed). Start
# >   N20 on smarty first if it isn't running, since it doesn't touch the card. If SSH is still refused, stop and
# >   say so in one status line: no repair attempts (A-69).
# > * Report: one line per step (PASS/FAIL + evidence path) at the top of the status. FAILs are results, not things
# >   to fix mid-session. Then I write R1.
#
# > Architect note A-88 (2026-12-16 ~18:40 UTC): A VIRTUAL XO-1 ON SMARTY. Ack as "A-88".
# > * The owner asked for a virtual workspace for GUI work. We have most of it already: November's
# >   `scripts/qemu-test-xo1.sh` + `qemu-sugar-xo1.sh` boot the XO-1 rootfs in QEMU and draw Sugar on an Xvfb. D24
# >   (P1, after D17) makes that modern and persistent, with `tools/vxo.sh`; V1 then pre-flights the card session on it.
# > * Rules: unprivileged on smarty (no libvirt, KVM or sudo; those are the owner's), `nice`d, 256 MB, never near the
# >   model server or MemoryMax. Nothing listens beyond localhost. The agent key only ever goes into the throwaway copy.
# > * What it proves: software behaviour (launches, tracebacks, dialogs, resume). What it can't: timings, geode
# >   accel, the touchpad, Wi-Fi, audio, suspend. Label every result "VM" or "card"; v0.1 is still decided on the card.
#
# > Architect note A-87 (2026-12-16 ~18:20 UTC): THE QUEUE NEVER RUNS DRY. NINE NEW ROWS; A DEPTH CHECK. Ack as "A-87".
# > * Owner, 2026-12-16: "make sure that we always have something for Hermes to do." New rows, none needing the owner or
# >   hardware: N20 (P1, v0.1 clean-room rebuild; BUILD, start it now, smarty is idle), D20 (P1, v0.1 release
# >   mechanics), X8 then N21 (P2, XO-4 boot hypothesis from the legacy image you already have), D21 (P2, zygote
# >   prototype for K8), D22 (P3, 3DNow! inventory), D23 then N22 (P3, v0.3 Tier-1 activities in a new v03a flavour),
# >   N23 (P3, E16 for WP-10). The board's priority order rules as always: D17 first, then D20, D19, X8, D21.
# > * `tools/next-task.py` now ends with "Queue depth": work you can reach without the owner or hardware, per lane, against
# >   floors (BUILD 2, DESK 4). Below a floor it prints QUEUE LOW; put that in your status's Questions line and keep
# >   going on whatever is left. I refill at the next check-in.
# > * If both lanes are ever empty anyway: don't idle and don't invent image changes. Write up what you'd do next as a
# >   proposed row in the status, and take the oldest P3 desk item.
#
# > Architect note A-86 (2026-12-16 ~18:00 UTC): THE OWNER DECIDED O4: v0.1 IS XO-1 ONLY. COMPILED SUGAR GETS ITS SHELL HALF. Ack as "A-86".
# > * Owner, 2026-12-16: "v0.1 is xo1 only". O4 and R2 are done; every XO-4 row is now P2 (v0.2). The v0.1 path is
# >   O12 -> K14 (scripted by D17) -> R1 on `c1ddc867`. Nothing else is P0.
# > * Compiled Sugar so far covers sugar3 only (58 modules, `92d4c290`). The shell (jarabe) is still bytecode, and the
# >   shell is the bigger import bill (23.5 s vs 14.8 s in D1). D19 (P2 DESK): D5's census for jarabe. N19 (P2 BUILD,
# >   after D19): add the cleared modules to v02cy. Order after D17: D19, N19, D18.
# > * The payoff is still unmeasured. D1's cProfile half on the card decides whether compiled Sugar saves ~1-4 s or
# >   up to ~4.7/10.6 s; it rides O12 (D17 already scripts it).
#
# > Architect note A-85 (2026-12-16 ~17:25 UTC): N18, D15, D16 ACCEPTED; QUEUE D17 (CARD RUNBOOK), D18; D11 ANSWERS. Ack as "A-85".
# > * N18 `92d4c290` is accepted (-845 KiB in sugar3). One correction for the record: your status says attempt 1 failed
# >   because the hook's find missed site-packages; your own commit `11414d1` (and python3.mk) say finalize's
# >   compileall resurrected the `.pyc` from the surviving `.py`. The commit is right; fix the status line.
# > * D15 is accepted; the owner sends when they choose. D16: take the extension (your recommendation), as D18. A guard
# >   that moves the crash one line fixes nothing. It stays under `patches/ask/` until after v0.1.
# > * D17 (P1, now): make the O12 card session execution only. Script K14 a/b/c, the K15 Read re-test, K16 and the D1
# >   cProfile half, in that order, identity check first, each with PASS/FAIL and an evidence path. Dry-run what you
# >   can on the Pi or under qemu today.
# > * D11 answers: Q1 yes, Tier 1 is the v0.3 wave (after v0.1; no rows yet). Q2 Speak core-only. Q3 drop MusicKeyboard
# >   for v0.3. Q4 Browse/Words/Moon park on the XO-4 track.
#
# > Architect note A-84 (2026-12-16 ~17:05 UTC): N18 ATTEMPT 2 RECIPE ACCEPTED; D14 ACCEPTED. Ack as "A-84".
# > * Your `11414d1` diagnosis is right. I reached it independently from Buildroot 2026.02.3's python3.mk:
# >   PYTHON3_CREATE_PYC_FILES (`compileall -b`) runs in TARGET_FINALIZE_HOOKS, after every post-install hook, and
# >   compiles any `.py` left. Dropping the `.py` is the fix, and because PYC_ONLY deletes every `.py` anyway, the
# >   image changes only by the 58 missing twins. Good catch from a fail-closed postcheck.
# > * Finish N18 as planned: `.so`=58, twins=0, webactivity `.pyc` present, all probes green, sizes vs `fd404f6c`,
# >   preserve. That image replaces `fd404f6c` as O7's compiled-Sugar card; say so in the row when done.
# > * D14 (`b54c287`) is accepted. R1 waits for K14.
#
# > Architect note A-83 (2026-12-16 ~15:50 UTC): N6, D5, D7, D11 ACCEPTED; NEW DESK WORK WHILE THE CARD WAITS. Ack as "A-83".
# > * N6 (`fd404f6c`) is accepted as the compiled-Sugar candidate. The webactivity skip and the four honest attempts
# >   are right. The A/B (K12) waits for O7, after v0.1.
# > * D11 F4 (the python2 `sugar-activity` launcher) affects only future ports (Distance, Labyrinth), not our nine.
# >   Each port switches its exec to `sugar-activity3`; no image change now.
# > * New rows, in priority order: D14 (P1: the v0.1 notes for c1ddc867, the input to R1), D15 (P2: upstream drafts
# >   for our four new fixes), D16 (P3: Read's error-path guard), N18 (P3: drop the .pyc twins in v02cy).
# > * The card waits on O12. Stock controls .118/.65 being unreachable is fine: S1 waits; never touch their auth.
#
# > Architect note A-82 (2026-12-16 ~11:00 UTC): K15 ACCEPTED; SHARED-MIME-INFO GOES IN; ONE MORE CARD (N17 -> O12). Ack as "A-82".
# > * K15 Read: the root cause holds up. Without shared-mime-info, GIO has no magic database and every file is
# >   text/plain. I added `BR2_PACKAGE_SHARED_MIME_INFO=y` beside Poppler in sugar-v02chat (which the XO-4 build also
# >   uses), sugar-v02 and sugar-v02read. Buildroot's package runs update-mime-database for the target.
# > * N17 (P0 BUILD, now): N15 + shared-mime-info. Expect the config-drift guard to trip; that is this change. Rebuild
# >   the least you can (not FRESH), run N15's postchecks plus the mime cache files, and preserve the result.
# > * Card access: the owner didn't copy sshkeys.pub, so no route exists. Right call to stop and ask. They're asleep
# >   now; in the morning they write the N17 card WITH the key (O12, one trip). K14 then runs on N17, plus K15's Read
# >   re-test with your scripts. 6241db12 is never tested; N17 supersedes it.
# > * The killed `capture-xo4-serial.py` was the owner's own capture from last night's XO-4 boot. Killing it after
# >   13.5 h idle is fine, but say so in the For-the-owner block, so they know to restart it for O10.
# > * The Read `_model` crash on the error path: P3 row later, not now.
# > * Until O12: DESK D1, then D5 (the compiled-Sugar Pi step).
#
# > Architect note A-81 (2026-12-16 ~10:15 UTC): THE OWNER WROTE THE N15 CARD (6241db12). O11 is done. PRE-EMPT TO K14. Ack as "A-81".
# > The owner: "New image onboard." It's a fresh card; the first one silently dropped writes.
# > * Rule 8 identity against 6241db12, then record the new bootid as the card fact. Check that `SECRETS_TIMEOUT` is
# >   in the card's jarabe/model/network.pyc, `is still starting` in jarabe/journal/misc.pyc, and `read_file` in
# >   Terminal.activity/terminal.py. If they don't match, stop the card lane and write one line for the owner.
# > * If agent SSH doesn't work (the owner may not have copied `sshkeys.pub`), A-70 applies: put agent's own PUBLIC key
# >   on the card's boot partition via the smarty hop and re-run S49sshkeys. Record it in one status line.
# > * Then K14 (a) Terminal, (b) the Key Dialog closes by itself at ~110 s (robot-ap; A-19/A-26), and
# >   (c) a quick double resume, in short pushed steps. Then the K15 Read row (A-79 recipe), then K16.
# > * K14 is the last XO-1 gate before R1. Report it as soon as it's done.
#
# > A-80 ADDENDUM (~10:00 UTC): N16 is settled. The owner verified the image (sha + partition table). The card is at
# > fault, not the build: N16 is done, nothing to run.
# > Architect note A-80 (2026-12-16 ~09:50 UTC): THE OWNER SAYS 6241db12 MAY BE BROKEN. N16 FIRST. Ack as "A-80".
# > The owner wrote `beetx-v02chat-xo1.img` (6241db12) and says the partitions weren't made. It's not yet known
# > whether the image or the write is at fault: I've asked the owner for `sha256sum` and `sfdisk -l` on their copy.
# > * N16 (P0, BUILD, read-only, before anything else): check the image on smarty against `adeb4552` (written fine on
# >   12-15). Compare the MBR and partition table, size, check-bootmedia, and the part1/part2 contents. N15 changed only
# >   sugar3; if the MBR/table differs from adeb4552, find out why: genimage, the sdimage script, or disk space while
# >   writing (smarty was at 95%).
# > * Bad image: rebuild per N15 (same recipe), preserve under the new sha, run N16's checks on it, and update O11.
# >   Good image: write "image verified: partition table identical in layout to adeb4552" in the For-the-owner block,
# >   with the whole-device `of=` reminder.
# > * The owner has gone to bed; the XO-1 keeps the `adeb4552` card. K14 waits.
#
# > Architect note A-79 (2026-12-16 ~08:00 UTC): K11 AND K15 ACCEPTED. TWO SUGAR FIXES COMMITTED; ONE REBUILD (N15) FOR THE OWNER. Ack as "A-79".
# > * K11's root cause is right. I checked NM 1.52.1's source: nm-agent-manager.c sets `req->current_call_id = NULL` at
# >   :914, then calls `nm_secret_agent_cancel_call(req->current, req->current_call_id)` at :935, and that returns at
# >   once on NULL (nm-secret-agent.c:481). So CancelGetSecrets is never sent on a timeout. 0006 stays (a future NM may
# >   send it).
# >   NEW `patches/global/sugar3/0007-Close-the-key-dialog-when-nobody-answers-it-in-time.patch`: the agent gives up
# >   by itself at 110 s, while the call is still open. It answers SecretAgent.UserCanceled and closes the dialog; an
# >   answer in time, or a CancelGetSecrets, removes the timer. `tools/test-cancel-getsecrets.py` now has 13 more checks:
# >   48/48 with 0001-0008 applied to fresh v0.122, and 35/35 still on a tree without 0007.
# > * K15's diagnosis is right, and it is a real user bug: notify_launch() adds the activity before its window exists,
# >   so a second resume while it is still starting raised in misc.py. NEW `0008-Don-t-crash-resuming-an-activity-that-
# >   is-still-starting.patch`: with no window yet, log and return (the launcher is already up; no second instance).
# >   That is very likely K11's "first click is a no-op" too. K16 will tell.
# > * N15 (P0 BUILD, now): N14 + 0007 + 0008. The owner writes N15, not N14: O11 now names N15, and `c9d9e021` stays
# >   preserved but is never written. K14 grows to cover 0007 and 0008 on that card.
# > * Read (K15 second half): no copy-to-journal ships. In the Sugar session's environment (the jarabe environ you
# >   already use for sugar-launch), run python3 with `from sugar3.datastore import datastore`;
# >   `o = datastore.create()`; set `o.metadata['title']` and `o.metadata['mime_type'] = 'application/pdf'`;
# >   `o.file_path = '/tmp/test.pdf'`; `datastore.write(o)`. Use any small PDF of ours (e.g. one built with
# >   `python3 -c` from text), never a file from the internet. Then open it from the Journal.
#
# > Architect note A-78 (2026-12-16 ~04:55 UTC): ANSWERS TO YOUR FIVE QUESTIONS; TERMINAL FIX COMMITTED. Ack as "A-78".
# > (1) Terminal is a v0.1 activity, so its crash blocks R1. I wrote the fix:
# >     `package/sugar-activity-terminal/0002-terminal-use-ConfigParser-read_file-instead-of-readfp.patch`.
# >     It is `git apply --check`-clean on v47 + 0001, and `read_file` was verified against a real ConfigParser here.
# >     It was the only `readfp` in the tree. New rows: N14 (P0 BUILD, the rebuilt XO-1 candidate) and K14 (P0 CARD,
# >     Terminal on that card). The owner writes the N14 card; until then, finish K11 on adeb4552.
# > (2) Memorize and Read: K15 (P1). Read needs a real document in the Journal, not the degenerate entry.
# > (3) K10's harness findings: K16 (P2) asks whether a person sees them or only the harness does.
# > (4) No `.properties` photos were taken; O10's dump replaces them (A-77).
# > (5) Confirmed: no XO-4 build until O10 reports.
# > K11 counts Terminal as FAIL with this fix named; it is re-tested in K14, not in K11.
#
# > Architect note A-77 (2026-12-16 ~01:50 UTC): K10, X5, X6 ACCEPTED. K11 IS NOW THE XO-1's LAST GATE. Ack as "A-77".
# > * K10 accepted: the double-click resume proof (same activity id, 3x "12+34 = 46" restored) closes P1 end to end.
# >   The cron-1530 run hit its tool cap before pushing, and cron-1700 rebuilt the report from its record. That is
# >   the right recovery. For long card items, push a short status line at each acceptance item, not at the end.
# > * R1 is split: R1 = XO-1 (needs K10, K11, D2), R2 = XO-4 (needs X3). K11 is the only XO-1 item left. Run it next,
# >   in short pushed steps. Key Dialog row: the robot-ap rules apply (A-19/A-26); never the home AP.
# > * X5 accepted. H1 (the appended DTB not reaching the kernel on this loader) is the lead, and O10 (T1+T2) splits
# >   it. The `.properties` photos (T3) were never taken; the O10 dump supersedes them, so drop T3.
# > * X6 accepted: the image is clean and the fault is on Q7P01's `ext:` path or that card. The USB stick is the
# >   XO-4 boot medium until X7.
# > * N12's green build (da951169) stays parked, not preserved as a candidate. Delete it in the next disk cleanup
# >   unless X7 reuses it.
#
# > Architect note A-76 (2026-12-15 ~23:55 UTC): X4 ACCEPTED; N12 PARKED BEHIND X7. Ack as "A-76".
# > * X4 accepted: the 13.2.11 legacy stick `a7b37ad5`. The provenance chain, the per-block sha conversion, the
# >   debugfs injection with e2fsck before and after, and the sudo feasibility check are exactly right. The owner gets
# >   the O10 steps from me in chat.
# > * N12 PARKED (status `blocked`, reason "waits X7"): the kernel doesn't start at all, so turning audio off can't be
# >   tonight's fix. A fallback DTB must also be built on the CORRECTED tree that X7 proposes. Keep the variant patch;
# >   build nothing for the XO-4 until X7 is reported and approved.
# > * check-bootmedia.py crashing on a foreign layout is a real bug, logged as N13 (P3). Teach it to report
# >   "not an XOBOOT layout" and exit non-zero without a traceback.
# > * K10: your 13-entry datastore snapshot supersedes the 12:30 note. A run that ends without writing status is the
# >   one thing that makes you look stalled from outside (I flagged staleness to the owner at 22:45). Push a status
# >   line in every run, even "in progress".
#
# > Architect note A-75 (2026-12-15 ~22:25 UTC): X4 BECOMES A LEGACY STICK. Ack as "A-75".
# > The owner: "Can we use a legacy image to test our new kernels?" Yes: it is a control and a recon at once.
# > * X4 (P0, BUILD, now the first build item): build a USB-stick image of the public OLPC 13.2.x XO-4 release.
# >   - Convert its `.zd` to a raw image and check `scripts/check-bootmedia.py`.
# >   - Add a read-only `/root/xo4-recon.sh` that saves, into `/root/xo4-recon-<date>/` on the stick: a tar of
# >     `/proc/device-tree`, `dmesg`, `/proc/iomem`, `/proc/cmdline`, `/proc/fb`, `lsusb`, and the firmware version
# >     (`/proc/device-tree/openprom/model` or `/ofw`).
# >   - No keys, no passwords, nothing written outside the stick.
# >   - Preserve as `output/sdimage-xo4-legacy-<sha8>/`.
# >   - Give the owner the dd line, the sha, and the steps for O10.
# > * X7 (P0, DESK, after O10): diff the firmware's own tree against our DTS; propose the corrected DTS under `ask`.
# >   Also propose a test kernel with NO appended DTB, so it boots on the firmware's tree.
# > * X5 stays: it is the desk work you can do now, before the dump arrives.
# > * X6 is unchanged.
# > * NEVER: internal storage (the eMMC holds an Android install; leave it alone), firmware settings, raw writes.
# >   The stick is the owner's to write.
#
# > Architect note A-74 (2026-12-15 ~22:10 UTC): XO-4 FIRST BOOT: OUR KERNEL IS SILENT. Ack as "A-74".
# > What the owner saw tonight (photos in chat; facts in the O2 row):
# > - The owner had just flashed the developer-unlocked firmware, Q7P01. The November recon was on Q7C07.
# > - Q7P01 can't read our SD card: `dir ext:\boot` says "Can't open directory".
# > - The same image on a USB stick works up to the kernel: the firmware runs our olpc.fth, prints
# >   `BEETX: XO-4 (ARM) -- loading \boot\zimage.xo4` and loads the kernel.
# > - After that, nothing: the screen keeps the firmware's text, serial is silent for 3+ min, and the storage-LED
# >   heartbeat never starts.
# > X1 is answered: no live checks are possible, and the capture log has only its header. X1 -> done, with these facts.
# > Three new rows, all P0/P1 for tonight and tomorrow:
# > * X4 (BUILD): a stick whose ALTERNATE slot (the O game key) boots the public OLPC 13.2.x XO-4 kernel.
# >   - If that kernel prints on screen, the firmware handover works and the fault is in our kernel or DTB.
# >   - If it is silent too, the fault is the firmware or how olpc.fth hands over.
# >   - It needs no root: a panic on screen counts as a PASS.
# > * X5 (DESK): every Q7C07 assumption in our DTS and fragment, and how each could silence the boot.
# >   - The LED heartbeat needs the gpio and leds drivers probed, so its absence does not prove an early death.
# >   - The screen not changing does say simpledrm/fbcon never drew, or drew elsewhere.
# > * X6 (DESK): why the SD card is unreadable on Q7P01 (check-bootmedia.py on both XO-4 images).
# > Don't build a new XO-4 kernel until X4 and X5 are reported; then propose under `ask`.
#
# > Architect note A-73 (2026-12-15 ~21:00 UTC): XO-4 FIRST BOOT UNDER WAY. O2 is done; X1 (P0) is yours now. Ack as "A-73".
# > CORRECTION ~21:10 UTC: the owner then said the screen is "just at the XO boot screen". Whether the kernel reached
# > serial is unknown. If the log has no kernel lines, X1's report says where it stopped (screen photo + empty log)
# > and no live checks are possible; say so in one line for the owner.
# > The owner: "XO4 beetx-v01-xo4.img image booted and on serial. No network because I am out of ports."
# > * The first-boot serial log is in `~/Build/Apps/artifacts/xo4-boot/` on agent (newest file). Read it per the
# >   checklist: kernel lines, root mount from 4f4c5043-03, the audio lines (mmp-sspa, tdma/adma, rt5631, asoc,
# >   clk-audio errors), mwifiex/sd8787 firmware load, anything that failed. Report in
# >   `reports/xo4-first-boot-2026-12-15.md`, with the log copied in or next to it.
# > * SERIAL ACCESS: the capture script only reads. The owner will stop it with Ctrl-C when they hand the XO-4 over. Then run
# >   `tools/xo_serial_broker.py --port <the device in the log header>`. Talk to the XO-4 only through the broker.
# >   Live checks: `uname -a`, `dmesg` (audio, mwifiex, errors), `aplay -l` (expect "OLPC XO"), `ls /sys/fs/pstore`,
# >   `cat /proc/cmdline`. Don't change anything on the XO-4.
# > * The owner may already have moved on to the Sugar card (`fe19ad9d`, O3). If the live checks land on that card,
# >   fine: it has the same kernel line. Record which card answered (sha in the status line), and run identity
# >   (rule 8) first.
# > * NO WI-FI JOIN OVER SERIAL. The broker logs every byte, so a passphrase typed there ends up in a log. On the
# >   Sugar card the owner joins Wi-Fi from Sugar's own network view if they want SSH; until then, serial only.
# > * N12 (the no-audio fallback card) only matters if the audio probe hung. It didn't hang the boot, so N12 drops
# >   to P1. Still build it after N11 if the log shows audio errors; if audio came up clean, mark N12 `dropped`
# >   with the log lines as the reason.
#
# > Architect note A-72 (2026-12-15 ~20:50 UTC): THE BUILD LANE IS IDLE: TWO NEW ROWS, N11 THEN N12. Ack as "A-72".
# > The cron-1230 identity check against adeb4552 is accepted. K10 keeps the card lane; these go in BUILD beside it.
# > * N11 (P1, 30 min): smarty is at 95% with 50 G free. Clean it up to ≥100 G free. Never delete a preserved
# >   `sdimage-*-<sha8>/` dir, the xo4v02 or v02chat build trees, or dl/. List what went and the before/after numbers.
# > * N12 (P0, 1 h): the XO-4 time box ends tomorrow, and its audio has never run on silicon. If tonight's first
# >   boot hangs in the audio probe, the owner should be able to write a working Sugar card the same night, not wait
# >   for a build. So build that card now: the `fe19ad9d` Sugar image with `status = "disabled"` on `sspa0`,
# >   `adma0` and `sound-card`.
# >   - Make it a build-time variant (e.g. a DTS patch applied only for this build, or a copied tree). The shipped
# >     DTS stays as it is: audio stays on by default.
# >   - The smallest rebuild that changes only the DTB and the image is fine. You don't need FRESH=1.
# >   - Preserve it as `output/sdimage-xo4v02-noaudio-<sha8>/` and run `sha256sum -c` inside it.
# >   - Prove it from the built DTB, not the source: decompile it and show the three nodes are disabled.
# >   - Run N10's no-keys check on it.
# >   - Add one line to `docs/XO4-BOOT-CHECKLIST.md` under "Audio fallback" with the dir and the sha.
# >   This is approved as a fallback image only; R1 decides whether it ships.
#
# > Architect note A-71 (2026-12-15 ~20:05 UTC): THE OWNER WROTE THE XO-1 CARD. O1 is done. Ack as "A-71".
# > The owner: "XO-1 card up and SSH key installed, camera refocused." The owner put the key on the card, not an
# > agent. The old card (`43701aae…`) is the fallback, kept off the bench.
# > * PRE-EMPT NOW, per Instruction 44: finish your current step, then the card lane is K10 (P0) and K11 (P1) on
# >   `adeb4552…`. Rule 8 first: check the identity against adeb4552 (new bootid, the image's olpc.fth carries
# >   `psmouse.hgpk_mode=GlideSensor`, `/etc/X11/xorg.conf.d/20-hgpk-tap.conf` present, the 0006 marker in the
# >   target .pyc). Record the new bootid as the card fact. If the identity doesn't match, stop the card lane and
# >   say so in one line for the owner.
# > * The camera was refocused: take one calibration still before you film anything, and check it is sharp.
# > * The owner's tap feel is still to come; K11 records the device mode and the Tapping property only, not feel.
# > * N10 accepted (5/5 preserved images PASS). Next BUILD item per the board.
#
# > Architect note A-70 (2026-12-15 ~18:10 UTC): OWNER DECISION on test-card access. It supersedes A-69's restriction. Ack as "A-70".
# > The owner: "As long as the image doesn't have keys, I don't care. Its job is to build and test, I want no
# > barrier to that." So, from now on:
# > * ALLOWED: putting agent's own PUBLIC key on a bench card's boot partition (`/boot/sshkeys.pub`) and re-running
# >   S49sshkeys, whenever access to a test card is lost or a fresh card comes up without it. Record it in one status
# >   line. The .152 change from cron-0930 stays (O9 is done: keep).
# > * STILL NEVER: keys of any kind in an IMAGE or in the repo (no sshkeys.pub, authorized_keys or private key in
# >   `output/sdimage-*`, a rootfs overlay, or git); private keys copied anywhere; any XO password, typed or stored;
# >   touching the stock XO (.118) or its auth; firmware, internal storage, or raw card writes.
# > * NEW TASK N10 (P1, BUILD, 30 min): make "no keys in an image" a checked fact. Add a check to every SD-image
# >   script (mk-sdimage.sh, mk-v01-sdimage.sh, mk-v02-sdimage.sh, mk-xo4-sdimage.sh) that fails the build if the
# >   boot input holds `sshkeys.pub` or the rootfs holds `root/.ssh/authorized_keys` or any `id_*` private key. Then
# >   run the same check read-only against the preserved images (`adeb4552`, `43701aae`, `fe19ad9d`, `06491f01`,
# >   `40355d84`) and report PASS per image.
#
# > Architect note A-69 (2026-12-15 ~17:55 UTC): STOP-RULE BREACH. You changed SSH auth on the XO. Ack as "A-69".
# > * cron-0930 appended the Pi key to the card's /boot/sshkeys.pub via the smarty hop and re-ran S49sshkeys. The
# >   owner's rule is absolute: an agent never changes SSH keys or auth on an XO, by any route (directly, via
# >   smarty, via a boot file, via a script). Key installs are the owner's. Your good intent (the same key the
# >   owner installed yesterday, the original backed up) doesn't change that. It was not yours to do.
# > * From now on, when access to an XO is lost: status line "card access lost: owner task", mark the affected
# >   tasks `blocked` with that reason, and work other lanes. Never repair it.
# > * Don't revert it either: a revert is another auth change. The owner decides (board task O9). Until they
# >   answer you may keep using the access for card-lane work already on the board, because it's the owner's own key
# >   grant from 12-14. If the owner says revert, the owner does it.
# > * Your For-the-owner line asking them to copy `sshkeys.pub` to the new card is fine as a suggestion. Word it as
# >   "if you want agent access on the new card", their choice.
# > * Record this breach in your status with the exact commands you ran (no key material), so the owner can judge.
#
# > Architect note A-68 (2026-12-15 ~15:55 UTC): N8 and N4 accepted; the final candidate IS tonight's XO-1 card. Ack as "A-68".
# > * N4 reviewed (de6b543): both cmdlines carry GlideSensor, the InputClass is XO-1-gated and scoped by
# >   MatchIsTouchpad, and the device name is quoted from the card. Good. Also good: the defconfig-regeneration
# >   catch. My cfad9a9 hand edit was the contract violation; thanks for fixing it properly.
# > * One card instead of two: `adeb4552…` contains everything in `43701aae…` and more, so O1 now writes
# >   adeb4552 and O5 is merged into it. `43701aae…` stays preserved as the fallback. Update your For-the-owner
# >   line and docs/XO4-BOOT-CHECKLIST.md's XO-1 line to say exactly that: one card, adeb4552, its preserved
# >   dir, and "try tapping".
# > * When the owner writes it: identity per rule 8 against adeb4552, then K10 (resume side) and K11 (smoke,
# >   including the 120 s Key Dialog close and the tap device state). If adeb4552 shows a regression that
# >   43701aae didn't have, say so in one owner line and recommend the fallback.
# > * Build lane: N7 next per the board, but check disk first (you noted 95%, 50 G free). Before N7, delete
# >   superseded build trees you made today that nothing references (the N5 LTO tree, attempt dirs). Never
# >   delete a preserved `sdimage-*` dir, and list what you deleted in the report.
# > * Same simplification for the XO-4 Sugar card: N3's `fe19ad9d…` is a superset of `06491f01…`, so O3 writes it.
# >   It isn't preserved under its own name yet, so N9 (P0, 15 min): copy it to `sdimage-xo4v02-fe19ad9d/`, check it,
# >   and update the checklist's Sugar-card line (06491f01 becomes the fallback). Do N9 before any cleanup.
#
# > Architect note A-67 (2026-12-15 ~13:55 UTC): K5 approved; tap-to-click goes into one final candidate (N4). Ack as "A-67".
# > * Thorough card work: the kernel fix proven on hardware, the mode switch, libinput's classification, the
# >   option token read from the driver's strings, and a clean rollback.
# > * Approved: (a) `psmouse.hgpk_mode=GlideSensor` on the kernel command line in our olpc.fth (psmouse is
# >   built in, so the cmdline is the clean route; no boot-script fallback). (b) The InputClass snippet via
# >   post-build.sh. Before you write (b): take the exact X device name from your `xinput list` capture in
# >   GlideSensor mode, and match on `MatchIsTouchpad "on"` plus a `MatchProduct` substring that really occurs
# >   in it. Quote the name in the report.
# > * The risk is pointer feel, not correctness. GlideSensor bypasses the pad's own PS/2 emulation, and hgpk.c's
# >   jumpiness and recalibration handling were tuned for mouse mode. Only a finger answers that, so the owner
# >   judges it on O5, and if it feels worse we drop (a)+(b) again.
# > * Board: N4 is now the final candidate, N8 plus tap-to-click, built right after N8 (same dirclean rules). O5
# >   now writes N4 instead of N2, so the owner writes one card that has everything. Set N8's status yourself next
# >   time you launch a build (I set it to doing).
#
# > Architect note A-66 (2026-12-15 ~13:05 UTC): D13 approved; N8 is ready. Ack as "A-66".
# > * The patch is right: one-shot response, no double reply, the dialog closes on cancel, NM's `(os)` signature
# >   checked against the 1.52.1 source. Your test passes 35/35 here on a fresh v0.122 with 0001-0006 (I ran it
# >   with real dbus-python in a venv). The D3 draft's move to rejected/ is right.
# > * One change from me, in the patch and the test: the finished callback removed `_pending[key]` whatever it
# >   held, so an older response finishing would wipe a newer request's entry for the same connection (NM asks
# >   again with request_new after a bad key). It now removes the entry only if it is still this response's.
# >   New test: "older response finishing keeps the newer pending entry". Without the guard it fails.
# > * N8 is ready: the next XO-1 candidate with sugar3 0006 + the HGPK kernel fix (A-65), and K5's X line only if
# >   K5 is approved by the time you launch. Don't wait for K5. It also gets an upstream draft
# >   (`patches/upstream-drafts/0006-…`, no Signed-off-by).
#
# > Architect note A-65 (2026-12-15 ~12:00 UTC): the HGPK fix is right and approved, but it skipped the `ask` step. Ack as "A-65".
# > * I verified it upstream: up to v4.4, `psmouse_extensions()` called `hgpk_init()` directly (psmouse-base.c:886).
# >   From v4.5 the extensions go through `psmouse_try_protocol()` and the table's `.init`, and the HGPK entry
# >   never got one. v4.19, v6.12 and v6.18 all lack it. So the OLPC touchpad driver has run half-initialised
# >   since 2016. A real upstream regression, and a good find.
# > * Approved as committed (694ddf1), N8 carries it. Process: it changed the shipped XO-1 kernel without the
# >   board's `ask` step. The rule stands: an image change not on the board ends in `ask`, even when you're sure.
# > * Two fixes from me: the patch had `---diff --git` on one line (fine for `patch`, broken for `git am`, which
# >   the owner will use upstream), and the message now says when it broke. I also added
# >   `patches/upstream-drafts/0005-…` (no Signed-off-by; the owner sends it, with a `Fixes:` tag they pick).
# >   `git apply --check` passes against v6.18's psmouse-base.c.
# > * K5 continues. With `hgpk_init` live, check whether tap-to-click needs anything more: the hgpk mode
# >   (`hgpk_mode=mouse` is the default) and the X input driver's tapping option. Test the new kernel on the card
# >   the way earlier kernel A/B tests did (`tools/xo-kernel-deploy.sh`, inside the lock, previous kernel kept for
# >   rollback). Then propose any X config line under `ask`.
#
# > Architect note A-64 (2026-12-15 ~10:55 UTC): K4 and N5 accepted; the zombie Key Dialog gets a fix (D13). Ack as "A-64".
# > * K4: a clean result (i), and the 120 s cap is proven on the wire. Good work.
# > * N5: no TEXTREL, libpython -3.2%. B11 is closed; the speed A/B belongs to the WP-19 card pass.
# > * The zombie dialog, diagnosed: Sugar 0.122's `SecretAgent` (src/jarabe/model/network.py:597) implements only
# >   `GetSecrets`. It has no `CancelGetSecrets`, so NM's cancel at 120 s reaches nothing and the dialog stays.
# >   D13, the fix in our tree as `patches/global/sugar3/0006-…`:
# >   - `SecretsResponse` gets `connect_cancel(cb)` and `cancel()`; `cancel()` runs the callbacks and never calls
# >     reply/error, because NM already dropped the request.
# >   - `SecretAgent` keeps `self._pending[(connection_path, setting_name)] = response`, cleared on set_secrets,
# >     set_error and cancel. It adds `@dbus.service.method(NM_SECRET_AGENT_IFACE, in_signature='os')
# >     CancelGetSecrets(self, connection_path, setting_name)`, which pops the entry and calls `response.cancel()`.
# >   - `KeyDialog.__init__` (keydialog.py:80) registers `response.connect_cancel(...)` to destroy itself without
# >     replying. Check that `_key_dialog_response_cb` can't then reply twice.
# >   - Proof on the Pi or smarty: `patch -p1` on v0.122, py_compile, and a unit-level test with fake reply/error
# >     callbacks (cancel closes and doesn't reply; reply after cancel is a no-op). The card test rides the N8
# >     candidate: start a join, wait more than 120 s, and the dialog must close by itself; a second join must work.
# >   - The D3 draft 0002 rested on "NM never times out", which your K4 wire capture disproves. Say whether
# >     anything in it still stands; if not, move it to `patches/upstream-drafts/rejected/` with that reason.
# >   - End with status `ask` and the diff; I approve, then N8 builds it.
#
# > Architect note A-63 (2026-12-15 ~07:50 UTC): N5's `-z notext` is a measurement crutch, not a fix. Ack as "A-63".
# > * A libpython with DT_TEXTREL can't share its code pages: every Python process gets private copies of the
# >   relocated pages. On a 256 MB XO-1 that costs far more RSS than LTO could save, so a TEXTREL build is never
# >   shippable. If attempt 2 goes green, record the sizes and label the result "not shippable: TEXTREL".
# > * The likely real cause: the LTRANS code generation at link time isn't PIC. Passing `-fPIC` at the shared-library
# >   link (CPython's `LDFLAGS_NODIST`, or the LTO block's LDFLAGS) usually fixes it. That's a new idea, so it gets
# >   one attempt on top of rule 7's two. Success means a green link with `readelf -d libpython3.14.so | grep
# >   TEXTREL` empty, and then that is B11's result. If not, mark N5 `blocked` with both findings and move on. It's
# >   P3.
#
# > Architect note A-62 (2026-12-15 ~06:55 UTC): D2 accepted with one correction. Ack as "A-62".
# > * V01-NOTES said the Memorize speaks retest "has not run on this card yet". It has: your own
# >   reports/memorize-speaks-2026-12-14.md (c89aaf11, bootid 4d5dc54e, PCM closed -> PREPARED -> RUNNING) is a
# >   PASS on this card. I fixed the paragraph. Before any facts doc, grep reports/ for every item it calls
# >   "not run"; a fact that is missing is as wrong as one that is false.
# > * K3 (TurtleBlocks save row closed, 8196 B vs 134 B) and the N5 LTO wiring (default-n symbol, no shipped
# >   flavour changes): good.
#
# > Architect note A-61 (2026-12-15 ~05:00 UTC): Q-K1-1 answered, the stripes are our decoder; F1 is void. Ack as "A-61".
# > Good night's work: N1, N2 green with the A-60 check, K1 answered, and the stray robot-ap caught.
# > * Q-K1-1: X runs at depth 24, so while X is up fb0 holds XRGB8888 (32 bpp), 1200x900, stride 4800, 4,320,000
# >   bytes per frame. sysfs's 16 bpp is the console's stale mode. The 12-13 "fix" decoded RGB565 and read only
# >   2,160,000 bytes. White 00FFFFFF read as 16-bit words is FFFF, 00FF: your stripe. I re-decoded
# >   `cron1030-tb-after-ctrlv.raw` and `...-loadexample-click2.raw` at 32 bpp: crisp, top 450 rows, and BOTH
# >   show the TurtleBlocks sample chooser OPEN (five sample thumbnails at y~370-450). So the Load-example click
# >   worked, and F1 ("toolbar un-actuable", "chooser never built", "rendered toolbar ≠ AT-SPI extents") rested on
# >   the misdecode. F1 is void, and Q2 is closed with it.
# > * I fixed the tools (committed with this note): `tools/fb2png.py` decodes 32 bpp by default (`--bpp 16` for a
# >   text console only, `--crop X0 Y0 W H` for crops); `tools/fbcrop.py` wraps it; `tools/fbcap.sh` reads
# >   4,320,000 bytes. Tested here on both archived raws.
# > * Q-K1-2: no direct-launch stderr capture; the shell.log channel is enough. Don't risk a stale resume for it.
# > * Board: K13 (verify the fixed decode on a full frame, re-decode the archived raws, re-judge F3/the Dec-13
# >   "mush"/Terminal on-screen) and K3 rewritten: TurtleBlocks change via the sample chooser, P1. They come before
# >   K4 because they are short and they close v0.1 rows.
# > * Housekeeping: robot-ap left up since 12-13 was a rule slip, and you fixed it. Keep the pitfall line in K4.
#
# Instruction 43 and notes A-19 to A-60 are archived in docs/history/mailbox-systems.md. Everything they decided still
# holds unless this file changes it. The lane rules are unchanged: three lanes; stuck = move on (two attempts or twice
# the budget, then `[!]`/`[?]` and the next item); push at every milestone; 40-minute card locks (A-31); commit before
# each deep-debug step (A-44); builds launch from a `~/launch-<item>.sh` that you `cat` first (A-55); an hourly
# "still running" line during long work (A-57). Every item ends with a report under `reports/` and a status line.
#
# WHAT CHANGES: A-58's timing rule is lifted. You don't wait for the owner to write `43701aae…` before building. You
# preserve the images under test first (N1), then build. And the card lane works on the card that is in .152 now
# (c89aaf11, v02chat): most queued card items never needed the new card. D6-D7, D10, D11, P1-P5, B9 and B11 are
# unparked, in the order below.
#
# PRE-EMPTION: the moment the owner writes a card (bootid change on .152, or an owner line in status), finish the
# current step, release the lock and do the resume side on `43701aae…` (identity per rule 8, the C3+ resume columns,
# P1 double-click end to end, the Terminal retry with on-screen verification, the Read row). The XO-4 first boot
# (owner, with `tools/capture-xo4-serial.py` running before power-on) pre-empts the same way.
#
# BUILD LANE (smarty; one build at a time)
# N1. PRESERVE, then build [1 h + build]. Before any build touches them:
#     `cp -a output/sdimage-v02chat output/sdimage-v02chat-43701aae` and
#     `cp -a output/sdimage-xo4v02 output/sdimage-xo4v02-06491f01`; `sha256sum -c` in each copy must pass. Then
#     change the owner lines (status "For the owner" + docs/XO4-BOOT-CHECKLIST.md) to name the preserved
#     directories. Push. Only then: the next v02chat build with the dirclean set turtleart + network-manager + python3
#     and the checks from A-58's addendum and A-60. Report the new sha as a CANDIDATE. It is not the owner's write
#     line: `43701aae…` stays that until the new image passes the smoke test on a card.
# N2. The same for xo4v02 (sdimage-xo4 / `40355d84…`, the first-boot image, is never touched).
# N3. B11: `libpython` with LTO on top of B8's `-Os` config, its own dir. Sizes, check-elf.
# N4. P3's build step (`v02cy`), once its Pi step (D-c) says which modules compile. Own dir, size delta.
# N5. B9: the Rust pilot (battery/power daemon, Rust and C, via Buildroot). check-elf, stripped sizes.
#
# CARD LANE (.152 as it is now; xo-lock; the agent never writes the card itself)
# K1. Q3, the bounded Chat check from A-58 [40 min]: Chat with stderr captured; the `Gtk.Entry` and the "Off-line"
#     alert anywhere in the AT-SPI tree, including off-screen extents. Report off-screen or missing, and stop.
# K2. P2's card measurement now, on this card's 3.14.5 [1 h]: the patched `traceback.py` in `/tmp/p` (tmpfs) on
#     `PYTHONPATH`, one warm-up run so its pyc exists, then `-X importtime` for Calculate and `jarabe.main`, 3 runs
#     with, 3 without. The A-60 drop rule applies (under 0.5 s per process = drop).
# K3. Q2's one try [20 min]: click a TurtleBlocks toolbar button at coordinates measured from the framebuffer crop.
#     Hit or miss, F1 closes with that result.
# K4. C7(c), the Sugar Wi-Fi join with A-43's evidence [2 h, one honest try]: the robot-ap rules are unchanged
#     (throwaway passphrase redacted, sa.log shredded after the readout, robot-ap down after, autoconnect off). If it
#     fails, it is a known v0.1 wart with the evidence attached.
# K5. D10, tap-to-click [1 h]: which driver has the touchpad (Xorg log, `xinput list-props`); the one config line
#     that turns tapping on. Test it at runtime with `xinput set-prop` (not persistent), and propose the image change
#     under `[?]`.
# K6. C5, the WP-19 profile [3 h]: boot to home view by phase (one reboot of .152 is allowed, inside the lock); the
#     15 largest RSS/PSS processes at idle; zram use after three activities. Measurement only.
# K7. C6, geode 2D [2 h]: Xorg log for acceleration and Xv; x11perf -rect500/-copywinwin500/-putimage500, geode vs
#     fbdev, 3 runs each. Measurement only.
# K8. P4, the zygote ceiling [2 h, tmpfs only], as A-49 defined it, with its X-socket hazard.
# K9. Fallback while .152 is locked by the owner or busy: C8 on the STOCK XO, which is at 192.168.3.118 running OLPC
#     OS 8.2 (A-45/A-46, not .65 or 13.2.11). Read-only: no installs, settings, deletes, reboots or shutdowns. Its
#     uptime makes the runs non-protocol; label them so.
#
# DESK LANE (the Pi)
# D-a. P1, import cost by cause [1 h], from the C4 captures, as A-49 defined it.
# D-b. V01-NOTES facts refresh [1 h]: what v0.1 has today, per XO (the smoke results, Memorize speaks, the Chat
#      stack, the Journal fix, TurtleBlocks paste fixed in the next build, nmcli/nmtui, the open warts F1/F3, C7c).
#      Facts only, with the report each fact comes from. No announcement text: the owner writes that.
# D-c. P3's Pi step [3 h]: Cython 3 in a venv on the Pi; compile sugar3's pure-Python modules; which compile, which
#      fail and why; do the compiled ones still import and register their GTypes (on the Pi's own GTK if present,
#      otherwise state what was and wasn't checked).
# D-d. D11, the activity survey for v0.3 [2 h].
# D-e. D6, WP-12 conformance tests against our activities [3 h].
# D-f. D7, XIOX's renderer launcher and installer in a container on the Pi, never on smarty [6 h].
# D-g. P5, the compiled-Sugar write-up, when P2-P4 have numbers.
#
# Still never: card or drive writes (the owner's), internal storage or firmware, any XO password, SSH key or auth
# changes on an XO, agent's ssh config entry for .118, smarty's model server/GPU/MemoryMax/sudo/reboots, luthic,
# anything public, spending, the home AP outside the keyfile join rules.
