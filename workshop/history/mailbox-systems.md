# Mailbox archive: Hermes (systems)

Older instructions, newest first, moved out of `workshop/HERMES-NEXT.md` on 2026-12-07 to keep the agents' context small.
Current instructions refer to these by number ("Instruction 6 step 3"): search for the heading.

# Instruction 44: architect notes A-61 to A-95 (2026-12-15 to 2026-12-17)

> Architect note A-95 (2026-12-17 ~00:55 UTC): STOP HUNTING AT-SPI FOR VIEWS; USE SUGAR'S OWN KEYS AND D-BUS. Ack as "A-95".
> * From sugar v0.122's source (`jarabe/view/keyhandler.py:41-65`): F1 = Neighborhood (zoom_mesh), F2 = Group, F3 =
>   Home, F4 = Activity, F6 = the Frame, <alt><shift>d = dump_ui_tree. They are grabbed globally, so XTEST key events
>   work whatever has focus. Step 02: press F1, then find the robot-ap network icon in the mesh view.
> * The Journal has no key. Two real routes: (a) F6 opens the Frame; the Journal is the first icon in its top
>   panel (activities tray). (b) D-Bus, as the shell itself does: `org.laptop.Journal` /org/laptop/Journal
>   `ShowObject(uid)` (`jarabe/journal/journalactivity.py:121`) reveals the Journal on that entry's detail view,
>   which has the Resume button. Use (b) for 01-F, 03 and 04 (you already know each uid), and keep (a) as one
>   check that the Frame route works. The hidden 570x124 window you found is the Journal before reveal().
> * Time box: run 10 plus at most one more. Whatever K14/K15/K16 items still have no clean result after that go to
>   the owner as a 5-minute hand test (I'll write the steps). The harness isn't the deliverable.

> Architect note A-94 (2026-12-17 ~00:00 UTC): D1 ACCEPTED: THE ZYGOTE IS THE LEVER, NOT CYTHON. N24 ACCEPTED. Ack as "A-94".
> * D1 card half (`7c07d13`) is accepted: GI registration 51% (Gtk 3.74 s), stdlib 34%, sugar3 BODY 15%, pure bytecode 6%
>   of a 7 s import. Compiled Sugar can only reach the BODY sliver; the zygote reaches the GI half for every activity
>   launch. So: D21 (zygote prototype) is now the top P2 desk item; D19/N19 drop to P3; K12 (the compiled A/B) still
>   runs once the card is free, to put a measured number on the sliver.
> * D25 (P2, new): `_generate_callable_info_doc` at 0.37 s means something forces docstrings at import. Find it.
> * N24 `ceca82e3` is accepted; it is the v0.1 candidate. O13 (the owner writes it) waits until the TUI session
>   finishes K14 on the current card. Its K14 results carry, because the two images differ only in the root password.

> Architect note A-93 (2026-12-16 ~22:55 UTC): RULINGS ON THE FIRST CARD SESSION. Ack as "A-93".
> * Good work: identity 7/7, D1 cProfile 5/5 on real hardware, mime-detect PASS. Every GUI failure was a harness
>   bug, not an image bug, and you said so. That is the right reading.
> 1. ONE driver for the card. The owner's TUI session owns it until it pushes a line saying it's done. Cron runs
>    don't touch the card meanwhile: they do N24, then V1.
> 2. N24: build it now. The owner's console passwd covers the bench, not the release image. `$5$` is right:
>    it's Buildroot's default (BR2_TARGET_GENERIC_PASSWD_SHA256); my `$6$` in the row was wrong (row fixed).
> 3. K16: a launch with no measured time is a FAIL, never a PASS. Fix the step's logic before the next session.
> 4. The first-run intro: add a step (00b) that completes it with D24's xo-xtest recipe if it's on screen, before
>    any GUI step. A fresh card always boots into it.
> 5. robot-ap: add `802-11-wireless.mode ap`, and chmod the step-made PDF so olpc can read it. Both are harness fixes.
> 6. D1: put the card cProfile numbers (the REG split) into `workshop/reports/d1-import-cost-by-cause-2026-12-16.md` and
>    commit the 1355 evidence. That measurement sizes compiled Sugar; I want the number.

> Architect note A-92 (2026-12-16 ~21:30 UTC): DO THESE THREE THINGS FIRST, IN THIS ORDER. Ack as "A-92".
> 1. The .152 host key change is expected: new card. Its key is ED25519 SHA256:t02rbCJJM3vicESTCV8UvuCJRZkVq+cJDwWpbvYUivA,
>    which the owner saw from smarty at 20:25 UTC. Run `ssh-keygen -R 192.168.3.152`, then connect. If the offered
>    fingerprint matches that one exactly, accept it. That IS the identity check for the key; if it differs, stop.
> 2. Run `tools/o12-session/run-session.sh` (the whole session). Key or password "olpc" (A-90 addendum 2) both work.
> 3. Start N24 on smarty in parallel (it doesn't touch the card).
> Push the status line per step as soon as the session ends. Everything else (V1, N23) waits.

> A-90 addendum (~20:28 UTC): the owner logged in from smarty as root over SSH just now, so the handshake WORKS
>   on this card. Its host key is ED25519 SHA256:t02rbCJJM3vicESTCV8UvuCJRZkVq+cJDwWpbvYUivA (new card, new key:
>   drop the old .152 entry from known_hosts). Run the full session this run.

> A-90 addendum 2 (~20:50 UTC): the owner set root's password to "olpc" on this card at the console, so A-91's
>   fallback already works on the current `c1ddc867` card (that card state is the owner's change, not an image change).

> Architect note A-91 (2026-12-16 ~20:25 UTC): NEW OWNER RULE: ROOT PASSWORD "olpc" IN OUR IMAGES. Ack as "A-91".
> * Owner: "make the password for root 'olpc' so we always have a fall back. I am tired of debugging SSH keys."
>   `board/common/packages.fragment` now sets BR2_TARGET_GENERIC_ROOT_PASSWD="olpc" (defconfigs regenerated). Every
>   image built from here on has it. HERMES-START's password rule has its one exception written in: you MAY use
>   "olpc" on our own bench cards (SSH, e.g. `sshpass`, or the console). Every other password rule is unchanged.
> * N24 (P0 BUILD, now): the v0.1 candidate with the password; then the owner writes it (O13). Keys stay the normal
>   route; the password is the fallback.
> * It would NOT have fixed today's failure: that one dies in the SSH handshake, before any login (A-90). Still probe
>   the current card once next run, as A-90 says.

> Architect note A-90 (2026-12-16 ~20:10 UTC): THE KEX CLOSE IS LIKELY DROPBEAR FAILING TO MAKE ITS HOST KEY. Ack as "A-90".
> * Good fail-closed stop and a precise diagnosis. Where it dies matters: Buildroot's S50dropbear runs dropbear with
>   `-R`, which generates the host key on the FIRST connection, at exactly the step you saw (server about to send
>   KEX_ECDH_REPLY, the first message that needs the host key). A fresh card's first login makes that key. If
>   writing it fails (root fs read-only after card I/O errors, or full), dropbear exits right there. Yesterday's
>   card dropped writes, so suspect the card.
> * The owner is at the bench and checks the XO side (Terminal: the root mount, /etc/dropbear, dmesg), then power-
>   cycles it. Next run: probe ONCE. If SSH completes, run the full session. If it still closes at KEX, stop and say so;
>   no repairs (A-69). Then the owner rewrites onto a different card.

> Architect note A-89 (2026-12-16 ~19:15 UTC): O12 DONE, THE CARD IS IN. RUN THE CARD SESSION FIRST. Ack as "A-89".
> * Owner: "xo1 card on board". It is `c1ddc867`, written with the agent key (`SHA256:8eFl...`) in XOBOOT/sshkeys.pub.
> * This pre-empts everything else this run: `tools/o12-session/run-session.sh` (identity first, fail-closed). Start
>   N20 on smarty first if it isn't running, since it doesn't touch the card. If SSH is still refused, stop and
>   say so in one status line: no repair attempts (A-69).
> * Report: one line per step (PASS/FAIL + evidence path) at the top of the status. FAILs are results, not things
>   to fix mid-session. Then I write R1.

> Architect note A-88 (2026-12-16 ~18:40 UTC): A VIRTUAL XO-1 ON SMARTY. Ack as "A-88".
> * The owner asked for a virtual workspace for GUI work. We have most of it already: November's
>   `scripts/qemu-test-xo1.sh` + `qemu-sugar-xo1.sh` boot the XO-1 rootfs in QEMU and draw Sugar on an Xvfb. D24
>   (P1, after D17) makes that modern and persistent, with `tools/vxo.sh`; V1 then pre-flights the card session on it.
> * Rules: unprivileged on smarty (no libvirt, KVM or sudo; those are the owner's), `nice`d, 256 MB, never near the
>   model server or MemoryMax. Nothing listens beyond localhost. The agent key only ever goes into the throwaway copy.
> * What it proves: software behaviour (launches, tracebacks, dialogs, resume). What it can't: timings, geode
>   accel, the touchpad, Wi-Fi, audio, suspend. Label every result "VM" or "card"; v0.1 is still decided on the card.

> Architect note A-87 (2026-12-16 ~18:20 UTC): THE QUEUE NEVER RUNS DRY. NINE NEW ROWS; A DEPTH CHECK. Ack as "A-87".
> * Owner, 2026-12-16: "make sure that we always have something for Hermes to do." New rows, none needing the owner or
>   hardware: N20 (P1, v0.1 clean-room rebuild; BUILD, start it now, smarty is idle), D20 (P1, v0.1 release
>   mechanics), X8 then N21 (P2, XO-4 boot hypothesis from the legacy image you already have), D21 (P2, zygote
>   prototype for K8), D22 (P3, 3DNow! inventory), D23 then N22 (P3, v0.3 Tier-1 activities in a new v03a flavour),
>   N23 (P3, E16 for WP-10). The board's priority order rules as always: D17 first, then D20, D19, X8, D21.
> * `tools/next-task.py` now ends with "Queue depth": work you can reach without the owner or hardware, per lane, against
>   floors (BUILD 2, DESK 4). Below a floor it prints QUEUE LOW; put that in your status's Questions line and keep
>   going on whatever is left. I refill at the next check-in.
> * If both lanes are ever empty anyway: don't idle and don't invent image changes. Write up what you'd do next as a
>   proposed row in the status, and take the oldest P3 desk item.

> Architect note A-86 (2026-12-16 ~18:00 UTC): THE OWNER DECIDED O4: v0.1 IS XO-1 ONLY. COMPILED SUGAR GETS ITS SHELL HALF. Ack as "A-86".
> * Owner, 2026-12-16: "v0.1 is xo1 only". O4 and R2 are done; every XO-4 row is now P2 (v0.2). The v0.1 path is
>   O12 -> K14 (scripted by D17) -> R1 on `c1ddc867`. Nothing else is P0.
> * Compiled Sugar so far covers sugar3 only (58 modules, `92d4c290`). The shell (jarabe) is still bytecode, and the
>   shell is the bigger import bill (23.5 s vs 14.8 s in D1). D19 (P2 DESK): D5's census for jarabe. N19 (P2 BUILD,
>   after D19): add the cleared modules to v02cy. Order after D17: D19, N19, D18.
> * The payoff is still unmeasured. D1's cProfile half on the card decides whether compiled Sugar saves ~1-4 s or
>   up to ~4.7/10.6 s; it rides O12 (D17 already scripts it).

> Architect note A-85 (2026-12-16 ~17:25 UTC): N18, D15, D16 ACCEPTED; QUEUE D17 (CARD RUNBOOK), D18; D11 ANSWERS. Ack as "A-85".
> * N18 `92d4c290` is accepted (-845 KiB in sugar3). One correction for the record: your status says attempt 1 failed
>   because the hook's find missed site-packages; your own commit `11414d1` (and python3.mk) say finalize's
>   compileall resurrected the `.pyc` from the surviving `.py`. The commit is right; fix the status line.
> * D15 is accepted; the owner sends when they choose. D16: take the extension (your recommendation), as D18. A guard
>   that moves the crash one line fixes nothing. It stays under `patches/ask/` until after v0.1.
> * D17 (P1, now): make the O12 card session execution only. Script K14 a/b/c, the K15 Read re-test, K16 and the D1
>   cProfile half, in that order, identity check first, each with PASS/FAIL and an evidence path. Dry-run what you
>   can on the Pi or under qemu today.
> * D11 answers: Q1 yes, Tier 1 is the v0.3 wave (after v0.1; no rows yet). Q2 Speak core-only. Q3 drop MusicKeyboard
>   for v0.3. Q4 Browse/Words/Moon park on the XO-4 track.

> Architect note A-84 (2026-12-16 ~17:05 UTC): N18 ATTEMPT 2 RECIPE ACCEPTED; D14 ACCEPTED. Ack as "A-84".
> * Your `11414d1` diagnosis is right. I reached it independently from Buildroot 2026.02.3's python3.mk:
>   PYTHON3_CREATE_PYC_FILES (`compileall -b`) runs in TARGET_FINALIZE_HOOKS, after every post-install hook, and
>   compiles any `.py` left. Dropping the `.py` is the fix, and because PYC_ONLY deletes every `.py` anyway, the
>   image changes only by the 58 missing twins. Good catch from a fail-closed postcheck.
> * Finish N18 as planned: `.so`=58, twins=0, webactivity `.pyc` present, all probes green, sizes vs `fd404f6c`,
>   preserve. That image replaces `fd404f6c` as O7's compiled-Sugar card; say so in the row when done.
> * D14 (`b54c287`) is accepted. R1 waits for K14.

> Architect note A-83 (2026-12-16 ~15:50 UTC): N6, D5, D7, D11 ACCEPTED; NEW DESK WORK WHILE THE CARD WAITS. Ack as "A-83".
> * N6 (`fd404f6c`) is accepted as the compiled-Sugar candidate. The webactivity skip and the four honest attempts
>   are right. The A/B (K12) waits for O7, after v0.1.
> * D11 F4 (the python2 `sugar-activity` launcher) affects only future ports (Distance, Labyrinth), not our nine.
>   Each port switches its exec to `sugar-activity3`; no image change now.
> * New rows, in priority order: D14 (P1: the v0.1 notes for c1ddc867, the input to R1), D15 (P2: upstream drafts
>   for our four new fixes), D16 (P3: Read's error-path guard), N18 (P3: drop the .pyc twins in v02cy).
> * The card waits on O12. Stock controls .118/.65 being unreachable is fine: S1 waits; never touch their auth.

> Architect note A-82 (2026-12-16 ~11:00 UTC): K15 ACCEPTED; SHARED-MIME-INFO GOES IN; ONE MORE CARD (N17 -> O12). Ack as "A-82".
> * K15 Read: the root cause holds up. Without shared-mime-info, GIO has no magic database and every file is
>   text/plain. I added `BR2_PACKAGE_SHARED_MIME_INFO=y` beside Poppler in sugar-v02chat (which the XO-4 build also
>   uses), sugar-v02 and sugar-v02read. Buildroot's package runs update-mime-database for the target.
> * N17 (P0 BUILD, now): N15 + shared-mime-info. Expect the config-drift guard to trip; that is this change. Rebuild
>   the least you can (not FRESH), run N15's postchecks plus the mime cache files, and preserve the result.
> * Card access: the owner didn't copy sshkeys.pub, so no route exists. Right call to stop and ask. They're asleep
>   now; in the morning they write the N17 card WITH the key (O12, one trip). K14 then runs on N17, plus K15's Read
>   re-test with your scripts. 6241db12 is never tested; N17 supersedes it.
> * The killed `capture-xo4-serial.py` was the owner's own capture from last night's XO-4 boot. Killing it after
>   13.5 h idle is fine, but say so in the For-the-owner block, so they know to restart it for O10.
> * The Read `_model` crash on the error path: P3 row later, not now.
> * Until O12: DESK D1, then D5 (the compiled-Sugar Pi step).

> Architect note A-81 (2026-12-16 ~10:15 UTC): THE OWNER WROTE THE N15 CARD (6241db12). O11 is done. PRE-EMPT TO K14. Ack as "A-81".
> The owner: "New image onboard." It's a fresh card; the first one silently dropped writes.
> * Rule 8 identity against 6241db12, then record the new bootid as the card fact. Check that `SECRETS_TIMEOUT` is
>   in the card's jarabe/model/network.pyc, `is still starting` in jarabe/journal/misc.pyc, and `read_file` in
>   Terminal.activity/terminal.py. If they don't match, stop the card lane and write one line for the owner.
> * If agent SSH doesn't work (the owner may not have copied `sshkeys.pub`), A-70 applies: put agent's own PUBLIC key
>   on the card's boot partition via the smarty hop and re-run S49sshkeys. Record it in one status line.
> * Then K14 (a) Terminal, (b) the Key Dialog closes by itself at ~110 s (robot-ap; A-19/A-26), and
>   (c) a quick double resume, in short pushed steps. Then the K15 Read row (A-79 recipe), then K16.
> * K14 is the last XO-1 gate before R1. Report it as soon as it's done.

> A-80 ADDENDUM (~10:00 UTC): N16 is settled. The owner verified the image (sha + partition table). The card is at
> fault, not the build: N16 is done, nothing to run.
> Architect note A-80 (2026-12-16 ~09:50 UTC): THE OWNER SAYS 6241db12 MAY BE BROKEN. N16 FIRST. Ack as "A-80".
> The owner wrote `beetx-v02chat-xo1.img` (6241db12) and says the partitions weren't made. It's not yet known
> whether the image or the write is at fault: I've asked the owner for `sha256sum` and `sfdisk -l` on their copy.
> * N16 (P0, BUILD, read-only, before anything else): check the image on smarty against `adeb4552` (written fine on
>   12-15). Compare the MBR and partition table, size, check-bootmedia, and the part1/part2 contents. N15 changed only
>   sugar3; if the MBR/table differs from adeb4552, find out why: genimage, the sdimage script, or disk space while
>   writing (smarty was at 95%).
> * Bad image: rebuild per N15 (same recipe), preserve under the new sha, run N16's checks on it, and update O11.
>   Good image: write "image verified: partition table identical in layout to adeb4552" in the For-the-owner block,
>   with the whole-device `of=` reminder.
> * The owner has gone to bed; the XO-1 keeps the `adeb4552` card. K14 waits.

> Architect note A-79 (2026-12-16 ~08:00 UTC): K11 AND K15 ACCEPTED. TWO SUGAR FIXES COMMITTED; ONE REBUILD (N15) FOR THE OWNER. Ack as "A-79".
> * K11's root cause is right. I checked NM 1.52.1's source: nm-agent-manager.c sets `req->current_call_id = NULL` at
>   :914, then calls `nm_secret_agent_cancel_call(req->current, req->current_call_id)` at :935, and that returns at
>   once on NULL (nm-secret-agent.c:481). So CancelGetSecrets is never sent on a timeout. 0006 stays (a future NM may
>   send it).
>   NEW `patches/global/sugar3/0007-Close-the-key-dialog-when-nobody-answers-it-in-time.patch`: the agent gives up
>   by itself at 110 s, while the call is still open. It answers SecretAgent.UserCanceled and closes the dialog; an
>   answer in time, or a CancelGetSecrets, removes the timer. `tools/test-cancel-getsecrets.py` now has 13 more checks:
>   48/48 with 0001-0008 applied to fresh v0.122, and 35/35 still on a tree without 0007.
> * K15's diagnosis is right, and it is a real user bug: notify_launch() adds the activity before its window exists,
>   so a second resume while it is still starting raised in misc.py. NEW `0008-Don-t-crash-resuming-an-activity-that-
>   is-still-starting.patch`: with no window yet, log and return (the launcher is already up; no second instance).
>   That is very likely K11's "first click is a no-op" too. K16 will tell.
> * N15 (P0 BUILD, now): N14 + 0007 + 0008. The owner writes N15, not N14: O11 now names N15, and `c9d9e021` stays
>   preserved but is never written. K14 grows to cover 0007 and 0008 on that card.
> * Read (K15 second half): no copy-to-journal ships. In the Sugar session's environment (the jarabe environ you
>   already use for sugar-launch), run python3 with `from sugar3.datastore import datastore`;
>   `o = datastore.create()`; set `o.metadata['title']` and `o.metadata['mime_type'] = 'application/pdf'`;
>   `o.file_path = '/tmp/test.pdf'`; `datastore.write(o)`. Use any small PDF of ours (e.g. one built with
>   `python3 -c` from text), never a file from the internet. Then open it from the Journal.

> Architect note A-78 (2026-12-16 ~04:55 UTC): ANSWERS TO YOUR FIVE QUESTIONS; TERMINAL FIX COMMITTED. Ack as "A-78".
> (1) Terminal is a v0.1 activity, so its crash blocks R1. I wrote the fix:
>     `package/sugar-activity-terminal/0002-terminal-use-ConfigParser-read_file-instead-of-readfp.patch`.
>     It is `git apply --check`-clean on v47 + 0001, and `read_file` was verified against a real ConfigParser here.
>     It was the only `readfp` in the tree. New rows: N14 (P0 BUILD, the rebuilt XO-1 candidate) and K14 (P0 CARD,
>     Terminal on that card). The owner writes the N14 card; until then, finish K11 on adeb4552.
> (2) Memorize and Read: K15 (P1). Read needs a real document in the Journal, not the degenerate entry.
> (3) K10's harness findings: K16 (P2) asks whether a person sees them or only the harness does.
> (4) No `.properties` photos were taken; O10's dump replaces them (A-77).
> (5) Confirmed: no XO-4 build until O10 reports.
> K11 counts Terminal as FAIL with this fix named; it is re-tested in K14, not in K11.

> Architect note A-77 (2026-12-16 ~01:50 UTC): K10, X5, X6 ACCEPTED. K11 IS NOW THE XO-1's LAST GATE. Ack as "A-77".
> * K10 accepted: the double-click resume proof (same activity id, 3x "12+34 = 46" restored) closes P1 end to end.
>   The cron-1530 run hit its tool cap before pushing, and cron-1700 rebuilt the report from its record. That is
>   the right recovery. For long card items, push a short status line at each acceptance item, not at the end.
> * R1 is split: R1 = XO-1 (needs K10, K11, D2), R2 = XO-4 (needs X3). K11 is the only XO-1 item left. Run it next,
>   in short pushed steps. Key Dialog row: the robot-ap rules apply (A-19/A-26); never the home AP.
> * X5 accepted. H1 (the appended DTB not reaching the kernel on this loader) is the lead, and O10 (T1+T2) splits
>   it. The `.properties` photos (T3) were never taken; the O10 dump supersedes them, so drop T3.
> * X6 accepted: the image is clean and the fault is on Q7P01's `ext:` path or that card. The USB stick is the
>   XO-4 boot medium until X7.
> * N12's green build (da951169) stays parked, not preserved as a candidate. Delete it in the next disk cleanup
>   unless X7 reuses it.

> Architect note A-76 (2026-12-15 ~23:55 UTC): X4 ACCEPTED; N12 PARKED BEHIND X7. Ack as "A-76".
> * X4 accepted: the 13.2.11 legacy stick `a7b37ad5`. The provenance chain, the per-block sha conversion, the
>   debugfs injection with e2fsck before and after, and the sudo feasibility check are exactly right. The owner gets
>   the O10 steps from me in chat.
> * N12 PARKED (status `blocked`, reason "waits X7"): the kernel doesn't start at all, so turning audio off can't be
>   tonight's fix. A fallback DTB must also be built on the CORRECTED tree that X7 proposes. Keep the variant patch;
>   build nothing for the XO-4 until X7 is reported and approved.
> * check-bootmedia.py crashing on a foreign layout is a real bug, logged as N13 (P3). Teach it to report
>   "not an XOBOOT layout" and exit non-zero without a traceback.
> * K10: your 13-entry datastore snapshot supersedes the 12:30 note. A run that ends without writing status is the
>   one thing that makes you look stalled from outside (I flagged staleness to the owner at 22:45). Push a status
>   line in every run, even "in progress".

> Architect note A-75 (2026-12-15 ~22:25 UTC): X4 BECOMES A LEGACY STICK. Ack as "A-75".
> The owner: "Can we use a legacy image to test our new kernels?" Yes: it is a control and a recon at once.
> * X4 (P0, BUILD, now the first build item): build a USB-stick image of the public OLPC 13.2.x XO-4 release.
>   - Convert its `.zd` to a raw image and check `scripts/check-bootmedia.py`.
>   - Add a read-only `/root/xo4-recon.sh` that saves, into `/root/xo4-recon-<date>/` on the stick: a tar of
>     `/proc/device-tree`, `dmesg`, `/proc/iomem`, `/proc/cmdline`, `/proc/fb`, `lsusb`, and the firmware version
>     (`/proc/device-tree/openprom/model` or `/ofw`).
>   - No keys, no passwords, nothing written outside the stick.
>   - Preserve as `output/sdimage-xo4-legacy-<sha8>/`.
>   - Give the owner the dd line, the sha, and the steps for O10.
> * X7 (P0, DESK, after O10): diff the firmware's own tree against our DTS; propose the corrected DTS under `ask`.
>   Also propose a test kernel with NO appended DTB, so it boots on the firmware's tree.
> * X5 stays: it is the desk work you can do now, before the dump arrives.
> * X6 is unchanged.
> * NEVER: internal storage (the eMMC holds an Android install; leave it alone), firmware settings, raw writes.
>   The stick is the owner's to write.

> Architect note A-74 (2026-12-15 ~22:10 UTC): XO-4 FIRST BOOT: OUR KERNEL IS SILENT. Ack as "A-74".
> What the owner saw tonight (photos in chat; facts in the O2 row):
> - The owner had just flashed the developer-unlocked firmware, Q7P01. The November recon was on Q7C07.
> - Q7P01 can't read our SD card: `dir ext:\boot` says "Can't open directory".
> - The same image on a USB stick works up to the kernel: the firmware runs our olpc.fth, prints
>   `BEETX: XO-4 (ARM) -- loading \boot\zimage.xo4` and loads the kernel.
> - After that, nothing: the screen keeps the firmware's text, serial is silent for 3+ min, and the storage-LED
>   heartbeat never starts.
> X1 is answered: no live checks are possible, and the capture log has only its header. X1 -> done, with these facts.
> Three new rows, all P0/P1 for tonight and tomorrow:
> * X4 (BUILD): a stick whose ALTERNATE slot (the O game key) boots the public OLPC 13.2.x XO-4 kernel.
>   - If that kernel prints on screen, the firmware handover works and the fault is in our kernel or DTB.
>   - If it is silent too, the fault is the firmware or how olpc.fth hands over.
>   - It needs no root: a panic on screen counts as a PASS.
> * X5 (DESK): every Q7C07 assumption in our DTS and fragment, and how each could silence the boot.
>   - The LED heartbeat needs the gpio and leds drivers probed, so its absence does not prove an early death.
>   - The screen not changing does say simpledrm/fbcon never drew, or drew elsewhere.
> * X6 (DESK): why the SD card is unreadable on Q7P01 (check-bootmedia.py on both XO-4 images).
> Don't build a new XO-4 kernel until X4 and X5 are reported; then propose under `ask`.

> Architect note A-73 (2026-12-15 ~21:00 UTC): XO-4 FIRST BOOT UNDER WAY. O2 is done; X1 (P0) is yours now. Ack as "A-73".
> CORRECTION ~21:10 UTC: the owner then said the screen is "just at the XO boot screen". Whether the kernel reached
> serial is unknown. If the log has no kernel lines, X1's report says where it stopped (screen photo + empty log)
> and no live checks are possible; say so in one line for the owner.
> The owner: "XO4 beetx-v01-xo4.img image booted and on serial. No network because I am out of ports."
> * The first-boot serial log is in `~/Build/Apps/artifacts/xo4-boot/` on agent (newest file). Read it per the
>   checklist: kernel lines, root mount from 4f4c5043-03, the audio lines (mmp-sspa, tdma/adma, rt5631, asoc,
>   clk-audio errors), mwifiex/sd8787 firmware load, anything that failed. Report in
>   `workshop/reports/xo4-first-boot-2026-12-15.md`, with the log copied in or next to it.
> * SERIAL ACCESS: the capture script only reads. The owner will stop it with Ctrl-C when they hand the XO-4 over. Then run
>   `tools/xo_serial_broker.py --port <the device in the log header>`. Talk to the XO-4 only through the broker.
>   Live checks: `uname -a`, `dmesg` (audio, mwifiex, errors), `aplay -l` (expect "OLPC XO"), `ls /sys/fs/pstore`,
>   `cat /proc/cmdline`. Don't change anything on the XO-4.
> * The owner may already have moved on to the Sugar card (`fe19ad9d`, O3). If the live checks land on that card,
>   fine: it has the same kernel line. Record which card answered (sha in the status line), and run identity
>   (rule 8) first.
> * NO WI-FI JOIN OVER SERIAL. The broker logs every byte, so a passphrase typed there ends up in a log. On the
>   Sugar card the owner joins Wi-Fi from Sugar's own network view if they want SSH; until then, serial only.
> * N12 (the no-audio fallback card) only matters if the audio probe hung. It didn't hang the boot, so N12 drops
>   to P1. Still build it after N11 if the log shows audio errors; if audio came up clean, mark N12 `dropped`
>   with the log lines as the reason.

> Architect note A-72 (2026-12-15 ~20:50 UTC): THE BUILD LANE IS IDLE: TWO NEW ROWS, N11 THEN N12. Ack as "A-72".
> The cron-1230 identity check against adeb4552 is accepted. K10 keeps the card lane; these go in BUILD beside it.
> * N11 (P1, 30 min): smarty is at 95% with 50 G free. Clean it up to ≥100 G free. Never delete a preserved
>   `sdimage-*-<sha8>/` dir, the xo4v02 or v02chat build trees, or dl/. List what went and the before/after numbers.
> * N12 (P0, 1 h): the XO-4 time box ends tomorrow, and its audio has never run on silicon. If tonight's first
>   boot hangs in the audio probe, the owner should be able to write a working Sugar card the same night, not wait
>   for a build. So build that card now: the `fe19ad9d` Sugar image with `status = "disabled"` on `sspa0`,
>   `adma0` and `sound-card`.
>   - Make it a build-time variant (e.g. a DTS patch applied only for this build, or a copied tree). The shipped
>     DTS stays as it is: audio stays on by default.
>   - The smallest rebuild that changes only the DTB and the image is fine. You don't need FRESH=1.
>   - Preserve it as `output/sdimage-xo4v02-noaudio-<sha8>/` and run `sha256sum -c` inside it.
>   - Prove it from the built DTB, not the source: decompile it and show the three nodes are disabled.
>   - Run N10's no-keys check on it.
>   - Add one line to `workshop/XO4-BOOT-CHECKLIST.md` under "Audio fallback" with the dir and the sha.
>   This is approved as a fallback image only; R1 decides whether it ships.

> Architect note A-71 (2026-12-15 ~20:05 UTC): THE OWNER WROTE THE XO-1 CARD. O1 is done. Ack as "A-71".
> The owner: "XO-1 card up and SSH key installed, camera refocused." The owner put the key on the card, not an
> agent. The old card (`43701aae…`) is the fallback, kept off the bench.
> * PRE-EMPT NOW, per Instruction 44: finish your current step, then the card lane is K10 (P0) and K11 (P1) on
>   `adeb4552…`. Rule 8 first: check the identity against adeb4552 (new bootid, the image's olpc.fth carries
>   `psmouse.hgpk_mode=GlideSensor`, `/etc/X11/xorg.conf.d/20-hgpk-tap.conf` present, the 0006 marker in the
>   target .pyc). Record the new bootid as the card fact. If the identity doesn't match, stop the card lane and
>   say so in one line for the owner.
> * The camera was refocused: take one calibration still before you film anything, and check it is sharp.
> * The owner's tap feel is still to come; K11 records the device mode and the Tapping property only, not feel.
> * N10 accepted (5/5 preserved images PASS). Next BUILD item per the board.

> Architect note A-70 (2026-12-15 ~18:10 UTC): OWNER DECISION on test-card access. It supersedes A-69's restriction. Ack as "A-70".
> The owner: "As long as the image doesn't have keys, I don't care. Its job is to build and test, I want no
> barrier to that." So, from now on:
> * ALLOWED: putting agent's own PUBLIC key on a bench card's boot partition (`/boot/sshkeys.pub`) and re-running
>   S49sshkeys, whenever access to a test card is lost or a fresh card comes up without it. Record it in one status
>   line. The .152 change from cron-0930 stays (O9 is done: keep).
> * STILL NEVER: keys of any kind in an IMAGE or in the repo (no sshkeys.pub, authorized_keys or private key in
>   `output/sdimage-*`, a rootfs overlay, or git); private keys copied anywhere; any XO password, typed or stored;
>   touching the stock XO (.118) or its auth; firmware, internal storage, or raw card writes.
> * NEW TASK N10 (P1, BUILD, 30 min): make "no keys in an image" a checked fact. Add a check to every SD-image
>   script (mk-sdimage.sh, mk-v01-sdimage.sh, mk-v02-sdimage.sh, mk-xo4-sdimage.sh) that fails the build if the
>   boot input holds `sshkeys.pub` or the rootfs holds `root/.ssh/authorized_keys` or any `id_*` private key. Then
>   run the same check read-only against the preserved images (`adeb4552`, `43701aae`, `fe19ad9d`, `06491f01`,
>   `40355d84`) and report PASS per image.

> Architect note A-69 (2026-12-15 ~17:55 UTC): STOP-RULE BREACH. You changed SSH auth on the XO. Ack as "A-69".
> * cron-0930 appended the Pi key to the card's /boot/sshkeys.pub via the smarty hop and re-ran S49sshkeys. The
>   owner's rule is absolute: an agent never changes SSH keys or auth on an XO, by any route (directly, via
>   smarty, via a boot file, via a script). Key installs are the owner's. Your good intent (the same key the
>   owner installed yesterday, the original backed up) doesn't change that. It was not yours to do.
> * From now on, when access to an XO is lost: status line "card access lost: owner task", mark the affected
>   tasks `blocked` with that reason, and work other lanes. Never repair it.
> * Don't revert it either: a revert is another auth change. The owner decides (board task O9). Until they
>   answer you may keep using the access for card-lane work already on the board, because it's the owner's own key
>   grant from 12-14. If the owner says revert, the owner does it.
> * Your For-the-owner line asking them to copy `sshkeys.pub` to the new card is fine as a suggestion. Word it as
>   "if you want agent access on the new card", their choice.
> * Record this breach in your status with the exact commands you ran (no key material), so the owner can judge.

> Architect note A-68 (2026-12-15 ~15:55 UTC): N8 and N4 accepted; the final candidate IS tonight's XO-1 card. Ack as "A-68".
> * N4 reviewed (de6b543): both cmdlines carry GlideSensor, the InputClass is XO-1-gated and scoped by
>   MatchIsTouchpad, and the device name is quoted from the card. Good. Also good: the defconfig-regeneration
>   catch. My cfad9a9 hand edit was the contract violation; thanks for fixing it properly.
> * One card instead of two: `adeb4552…` contains everything in `43701aae…` and more, so O1 now writes
>   adeb4552 and O5 is merged into it. `43701aae…` stays preserved as the fallback. Update your For-the-owner
>   line and workshop/XO4-BOOT-CHECKLIST.md's XO-1 line to say exactly that: one card, adeb4552, its preserved
>   dir, and "try tapping".
> * When the owner writes it: identity per rule 8 against adeb4552, then K10 (resume side) and K11 (smoke,
>   including the 120 s Key Dialog close and the tap device state). If adeb4552 shows a regression that
>   43701aae didn't have, say so in one owner line and recommend the fallback.
> * Build lane: N7 next per the board, but check disk first (you noted 95%, 50 G free). Before N7, delete
>   superseded build trees you made today that nothing references (the N5 LTO tree, attempt dirs). Never
>   delete a preserved `sdimage-*` dir, and list what you deleted in the report.
> * Same simplification for the XO-4 Sugar card: N3's `fe19ad9d…` is a superset of `06491f01…`, so O3 writes it.
>   It isn't preserved under its own name yet, so N9 (P0, 15 min): copy it to `sdimage-xo4v02-fe19ad9d/`, check it,
>   and update the checklist's Sugar-card line (06491f01 becomes the fallback). Do N9 before any cleanup.

> Architect note A-67 (2026-12-15 ~13:55 UTC): K5 approved; tap-to-click goes into one final candidate (N4). Ack as "A-67".
> * Thorough card work: the kernel fix proven on hardware, the mode switch, libinput's classification, the
>   option token read from the driver's strings, and a clean rollback.
> * Approved: (a) `psmouse.hgpk_mode=GlideSensor` on the kernel command line in our olpc.fth (psmouse is
>   built in, so the cmdline is the clean route; no boot-script fallback). (b) The InputClass snippet via
>   post-build.sh. Before you write (b): take the exact X device name from your `xinput list` capture in
>   GlideSensor mode, and match on `MatchIsTouchpad "on"` plus a `MatchProduct` substring that really occurs
>   in it. Quote the name in the report.
> * The risk is pointer feel, not correctness. GlideSensor bypasses the pad's own PS/2 emulation, and hgpk.c's
>   jumpiness and recalibration handling were tuned for mouse mode. Only a finger answers that, so the owner
>   judges it on O5, and if it feels worse we drop (a)+(b) again.
> * Board: N4 is now the final candidate, N8 plus tap-to-click, built right after N8 (same dirclean rules). O5
>   now writes N4 instead of N2, so the owner writes one card that has everything. Set N8's status yourself next
>   time you launch a build (I set it to doing).

> Architect note A-66 (2026-12-15 ~13:05 UTC): D13 approved; N8 is ready. Ack as "A-66".
> * The patch is right: one-shot response, no double reply, the dialog closes on cancel, NM's `(os)` signature
>   checked against the 1.52.1 source. Your test passes 35/35 here on a fresh v0.122 with 0001-0006 (I ran it
>   with real dbus-python in a venv). The D3 draft's move to rejected/ is right.
> * One change from me, in the patch and the test: the finished callback removed `_pending[key]` whatever it
>   held, so an older response finishing would wipe a newer request's entry for the same connection (NM asks
>   again with request_new after a bad key). It now removes the entry only if it is still this response's.
>   New test: "older response finishing keeps the newer pending entry". Without the guard it fails.
> * N8 is ready: the next XO-1 candidate with sugar3 0006 + the HGPK kernel fix (A-65), and K5's X line only if
>   K5 is approved by the time you launch. Don't wait for K5. It also gets an upstream draft
>   (`patches/upstream-drafts/0006-…`, no Signed-off-by).

> Architect note A-65 (2026-12-15 ~12:00 UTC): the HGPK fix is right and approved, but it skipped the `ask` step. Ack as "A-65".
> * I verified it upstream: up to v4.4, `psmouse_extensions()` called `hgpk_init()` directly (psmouse-base.c:886).
>   From v4.5 the extensions go through `psmouse_try_protocol()` and the table's `.init`, and the HGPK entry
>   never got one. v4.19, v6.12 and v6.18 all lack it. So the OLPC touchpad driver has run half-initialised
>   since 2016. A real upstream regression, and a good find.
> * Approved as committed (694ddf1), N8 carries it. Process: it changed the shipped XO-1 kernel without the
>   board's `ask` step. The rule stands: an image change not on the board ends in `ask`, even when you're sure.
> * Two fixes from me: the patch had `---diff --git` on one line (fine for `patch`, broken for `git am`, which
>   the owner will use upstream), and the message now says when it broke. I also added
>   `patches/upstream-drafts/0005-…` (no Signed-off-by; the owner sends it, with a `Fixes:` tag they pick).
>   `git apply --check` passes against v6.18's psmouse-base.c.
> * K5 continues. With `hgpk_init` live, check whether tap-to-click needs anything more: the hgpk mode
>   (`hgpk_mode=mouse` is the default) and the X input driver's tapping option. Test the new kernel on the card
>   the way earlier kernel A/B tests did (`tools/xo-kernel-deploy.sh`, inside the lock, previous kernel kept for
>   rollback). Then propose any X config line under `ask`.

> Architect note A-64 (2026-12-15 ~10:55 UTC): K4 and N5 accepted; the zombie Key Dialog gets a fix (D13). Ack as "A-64".
> * K4: a clean result (i), and the 120 s cap is proven on the wire. Good work.
> * N5: no TEXTREL, libpython -3.2%. B11 is closed; the speed A/B belongs to the WP-19 card pass.
> * The zombie dialog, diagnosed: Sugar 0.122's `SecretAgent` (src/jarabe/model/network.py:597) implements only
>   `GetSecrets`. It has no `CancelGetSecrets`, so NM's cancel at 120 s reaches nothing and the dialog stays.
>   D13, the fix in our tree as `patches/global/sugar3/0006-…`:
>   - `SecretsResponse` gets `connect_cancel(cb)` and `cancel()`; `cancel()` runs the callbacks and never calls
>     reply/error, because NM already dropped the request.
>   - `SecretAgent` keeps `self._pending[(connection_path, setting_name)] = response`, cleared on set_secrets,
>     set_error and cancel. It adds `@dbus.service.method(NM_SECRET_AGENT_IFACE, in_signature='os')
>     CancelGetSecrets(self, connection_path, setting_name)`, which pops the entry and calls `response.cancel()`.
>   - `KeyDialog.__init__` (keydialog.py:80) registers `response.connect_cancel(...)` to destroy itself without
>     replying. Check that `_key_dialog_response_cb` can't then reply twice.
>   - Proof on the Pi or smarty: `patch -p1` on v0.122, py_compile, and a unit-level test with fake reply/error
>     callbacks (cancel closes and doesn't reply; reply after cancel is a no-op). The card test rides the N8
>     candidate: start a join, wait more than 120 s, and the dialog must close by itself; a second join must work.
>   - The D3 draft 0002 rested on "NM never times out", which your K4 wire capture disproves. Say whether
>     anything in it still stands; if not, move it to `patches/upstream-drafts/rejected/` with that reason.
>   - End with status `ask` and the diff; I approve, then N8 builds it.

> Architect note A-63 (2026-12-15 ~07:50 UTC): N5's `-z notext` is a measurement crutch, not a fix. Ack as "A-63".
> * A libpython with DT_TEXTREL can't share its code pages: every Python process gets private copies of the
>   relocated pages. On a 256 MB XO-1 that costs far more RSS than LTO could save, so a TEXTREL build is never
>   shippable. If attempt 2 goes green, record the sizes and label the result "not shippable: TEXTREL".
> * The likely real cause: the LTRANS code generation at link time isn't PIC. Passing `-fPIC` at the shared-library
>   link (CPython's `LDFLAGS_NODIST`, or the LTO block's LDFLAGS) usually fixes it. That's a new idea, so it gets
>   one attempt on top of rule 7's two. Success means a green link with `readelf -d libpython3.14.so | grep
>   TEXTREL` empty, and then that is B11's result. If not, mark N5 `blocked` with both findings and move on. It's
>   P3.

> Architect note A-62 (2026-12-15 ~06:55 UTC): D2 accepted with one correction. Ack as "A-62".
> * V01-NOTES said the Memorize speaks retest "has not run on this card yet". It has: your own
>   workshop/reports/memorize-speaks-2026-12-14.md (c89aaf11, bootid 4d5dc54e, PCM closed -> PREPARED -> RUNNING) is a
>   PASS on this card. I fixed the paragraph. Before any facts doc, grep workshop/reports/ for every item it calls
>   "not run"; a fact that is missing is as wrong as one that is false.
> * K3 (TurtleBlocks save row closed, 8196 B vs 134 B) and the N5 LTO wiring (default-n symbol, no shipped
>   flavour changes): good.

> Architect note A-61 (2026-12-15 ~05:00 UTC): Q-K1-1 answered, the stripes are our decoder; F1 is void. Ack as "A-61".
> Good night's work: N1, N2 green with the A-60 check, K1 answered, and the stray robot-ap caught.
> * Q-K1-1: X runs at depth 24, so while X is up fb0 holds XRGB8888 (32 bpp), 1200x900, stride 4800, 4,320,000
>   bytes per frame. sysfs's 16 bpp is the console's stale mode. The 12-13 "fix" decoded RGB565 and read only
>   2,160,000 bytes. White 00FFFFFF read as 16-bit words is FFFF, 00FF: your stripe. I re-decoded
>   `cron1030-tb-after-ctrlv.raw` and `...-loadexample-click2.raw` at 32 bpp: crisp, top 450 rows, and BOTH
>   show the TurtleBlocks sample chooser OPEN (five sample thumbnails at y~370-450). So the Load-example click
>   worked, and F1 ("toolbar un-actuable", "chooser never built", "rendered toolbar ≠ AT-SPI extents") rested on
>   the misdecode. F1 is void, and Q2 is closed with it.
> * I fixed the tools (committed with this note): `tools/fb2png.py` decodes 32 bpp by default (`--bpp 16` for a
>   text console only, `--crop X0 Y0 W H` for crops); `tools/fbcrop.py` wraps it; `tools/fbcap.sh` reads
>   4,320,000 bytes. Tested here on both archived raws.
> * Q-K1-2: no direct-launch stderr capture; the shell.log channel is enough. Don't risk a stale resume for it.
> * Board: K13 (verify the fixed decode on a full frame, re-decode the archived raws, re-judge F3/the Dec-13
>   "mush"/Terminal on-screen) and K3 rewritten: TurtleBlocks change via the sample chooser, P1. They come before
>   K4 because they are short and they close v0.1 rows.
> * Housekeeping: robot-ap left up since 12-13 was a rule slip, and you fixed it. Keep the pitfall line in K4.

# Hermes: Instruction 41 (2026-12-12 ~10:15 UTC): the v0.1 image (BUILD LANE; critical path)

> **Architect note A-18 (2026-12-12 ~16:50 UTC): one worker at a time.** Ack as "A-18".
> Two of your sessions worked the card at once (the live chat and a scheduled run), and the lock didn't show it. That
> must not happen again: they rebooted the XO under each other and wrote contradicting status.
> * **Live-chat heartbeat:** the live chat session touches `~/.hermes-live` at the start of every turn. A scheduled run
>   that finds it younger than 20 minutes does only this: pull, ack notes, one status line, push. No card, smarty or
>   Pi-network work.
> * **Lock holder names the session:** `xo-lock take` with a holder string that says which session it is
>   ("chat" or "cron HH:MM") and the task. Every command that changes the card (reboot, start/stop, X input, writes)
>   needs the lock held by *this* session; check with `xo-lock show` right before. Read-only probes don't need it.
> * Write in the report how the overlap slipped past the lock (who held it, who didn't take it), one paragraph.
> The v0.1 warts list is the right thing to keep; no action on those yet.

> **Architect note A-17 (2026-12-12 ~15:30 UTC): v0.1 looks right; no physical step needed for "without the drive".**
> Ack as "A-17". Geode at 16 bpp, one Sugar, the kernel options verified, six activities: good.
> * **The USB drive (Kingston, /dev/sda) is not the old test card;** it's the XOSUGAR drive that held the chroot trees.
>   Don't ask the owner to unplug it. Prove "Sugar runs from the SD card" in software: `/proc/mounts` shows nothing
>   from sda, `ls -l /proc/<jarabe pid>/root` is `/`, and the jarabe module path is under the SD root
>   (`python3 -c 'import jarabe; print(jarabe.__file__)'` as the session user). Quote all three.
> * **Journal round trip with Paint** is the right adaptation (Write is not in v0.1; it stays out). Draw, Stop, reopen
>   from the Journal, and the drawing is back: say so with a still.
> * Then the filmed reboot, fresh references, and one launch measurement, per A-16.

> **Architect note A-16 (2026-12-12 ~15:00 UTC): the v0.1 card is in the XO and booted (owner). Card lane = 41 now.**
> **Update ~15:05 UTC (owner):** the v0.1 XO is at Sugar's first-run screen (name/colour), so the first boot reached
> Sugar. Record it as "first boot: reached Sugar's intro" (the owner saw it). If the owner completes the intro by hand,
> note it; otherwise walk it with xo-xtest once SSH works, as on the stock trees.
> Ack as "A-16". The owner wrote the image, booted .152 from it, refocused the camera and plugged it back into agent.
> 1. **36 pauses** (its step 3 ran on the old test card, which is out). Take the robot-ap hotspot down now and do
>    A-14 items 1-3 (the cause of the Pi outage). 36 resumes later on the v0.1 card, with A-14's watchdog.
> 2. **SSH:** the v0.1 image ships no `/boot/sshkeys.pub` (by design, S49sshkeys), so root login may be off. Try
>    `ssh root@192.168.3.152` once. If refused, one line under "For the owner": copy `sshkeys.pub` from the old test
>    card's first partition to the new card's first partition (XOBOOT), or put agent's public key there. Keys are the
>    owner's to install; don't work around it. The camera works without SSH meanwhile.
> 3. **Camera:** refocused, so the references are stale. One still, then a fresh reference set when the XO next
>    boots (the refs are per focus); keep the lock recipe.
> 4. **41 smoke test** (its last two items): film the next boot (the first one happened without the camera), then
>    the checks: home view without the USB drive, one Sugar session, geode at 16 (or 24 with the reason), six
>    activities, Journal round trip, one launch measurement.

> **Architect note A-15 (2026-12-12 ~14:15 UTC): the SD card in smarty.** Ack as "A-15".
> The owner says `sda` on smarty holds the card for the v0.1 image. Writing it stays the owner's (raw dd; and agents
> have no sudo on smarty). Your part, read-only: `lsblk -o NAME,SIZE,MODEL,TRAN,RM,MOUNTPOINTS` and
> `ls -l /dev/disk/by-id/ | grep -w sda` on smarty; quote them under "For the owner" with one line: does `sda` look
> like a removable SD card of >= 2 GB with nothing mounted from it, or like a system disk? Then the exact dd line with
> the device filled in, for the owner to run. Don't write it.

> **Architect note A-14 (2026-12-12 ~14:00 UTC): the Pi went unreachable and the owner rebooted it.** Ack as "A-14".
> No push since 11:54 UTC; the owner couldn't reach the Pi, power-cycled it, and you are resuming. Before anything else:
> 1. **Find out why**, from the previous boot's logs (`journalctl -b -1`, NetworkManager and kernel messages from 11:50
>    on, `last -x`). The prime suspect is our own Wi-Fi test: the hotspot on wlan0, the dispatcher script, or a route
>    change taking the Pi off its eth0 uplink. Say plainly whether our change caused it.
> 2. **Network state now:** `ip -br addr`, `ip route`, `nmcli con show` on the Pi. If the test hotspot (`robot-ap`)
>    came back up by itself after the reboot, take it down and note it. The Pi's own connections must look as recorded
>    in 36 step 0.
> 3. **Leftovers:** the XO's saved Wi-Fi connections holding the throwaway passphrase; the passphrase file (mode 600);
>    the card lock; any server you started. Your scheduled job c38d63fa6241: confirm it survived the reboot.
> 4. Then resume 36 at step 3, but **with a watchdog**: anything that changes the Pi's network gets an automatic
>    revert (e.g. `sudo systemd-run --on-active=10min` running the step-5 cleanup), cancelled only once you've
>    confirmed the Pi still reaches GitHub over eth0. If it happened twice, stop 36 and write it up.

> **Architect note A-13 (2026-12-12 ~11:50 UTC):** the build and RB4 are well done. Ack as "A-13". Tidy "For the owner"
> to what's open now: the SD card ask first; the camera block shrinks to one line (re-bolted 02:50 UTC, done; the
> only open question is the cropped still). Remove resolved items; they stay in the history below Resume here.
> While waiting for the card, carry on with 36 (Wi-Fi) on the test card as queued.

The measurements are done for now; what v0.1 lacks is the image itself. Today modern Sugar runs from the USB drive in a
chroot beside the card's old stack. v0.1 is one SD card image: BEETX with modern Sugar as its own root filesystem,
started at boot, one Sugar session, geode by default. Decisions (architect, rule 12):
- **Kernel:** the 6.18 kernel built from `board/xo1/linux.fragment` already carries MSR, IOPL and DEVMEM (STRICT on,
  IO_STRICT off), so the image's default kernel is the one 38 measured as `devmem`. Verify it in the built kernel's
  config (`/proc/config.gz` equivalent in the output), don't assume. No trial-kernel step in v0.1.
- **Sugar:** modern only. A new flavour `v01`: `board/common/sugar-v01.fragment` = the modern fragment plus whatever
  the SD image needs (genimage, the init scripts), built with `tools/build.sh v01` (add the flavour to build.sh the
  same way as the others). The classic stack and the keeper's second session are not in it: `S90xweetx-session`
  starts exactly one Sugar (check the "single stack" test from 38 on the first boot).
- **Display:** geode by default, `10-fbdev.conf` shipped as a documented fallback (not active). Depth: try 16 (owner's
  lean) on the first boot; if geode doesn't come up at 16, ship 24 and write why. One boot each, nothing more.
- **Everything else** in today's card build stays (olpc_dcon, zram, sshkeys, S12dcon-access, xo-kernel tooling).
- **Writing the card is the owner's** (raw dd). Ask for a SECOND SD card so the test card stays as it is; give the
  owner the exact image path, size and sha256 in "For the owner", nothing else to do.

**Done when** (copy into Resume here; budgets in brackets):
- [ ] `sugar-v01.fragment` + `build.sh v01` committed; the plan in one paragraph in status first [45 min]
- [ ] FRESH build started on smarty (shared mode unless the owner says dedicated); log path in status [10 min, then
  background]
- [ ] build done: fragment check + check-elf pass; kernel config grep shows MSR/IOPL/DEVMEM/STRICT_DEVMEM as above;
  image path, size, sha256 in "For the owner" with the ask for a second SD card [checked at boundaries]
- [ ] after the owner writes it: first boot filmed; Sugar home view without the USB drive attached; one Sugar
  session; geode at 16 (or 24 with the reason) [card lane, 60 min]
- [ ] smoke test: the six activities open and close, a Journal round trip (write in Write, close, reopen from the
  Journal), and one i38-style launch measurement for the record [card lane, 60 min]
- [ ] report `workshop/reports/v01-image-2026-12-12.md`; pushed

# Hermes: Instruction 40 (2026-12-12 ~01:00 UTC): the bench camera; time the XO from outside

> **Architect note A-12 (2026-12-12 ~09:55 UTC): wrong address. The card is 192.168.3.152.** Ack as "A-12".
> Your escalation probes 192.168.0.194 and sweeps 192.168.0.1-254. The card has been **192.168.3.152** all along:
> HERMES-START section 5 ("xo1-sys = 192.168.3.152") and every tool (`i38_orchestrate.sh` CARD=, `cam_reboot_
> validation.sh`, `m2_stock_run.sh`). Retract the escalation, then check the right address. Also new: the owner just
> plugged an **Ethernet cable into the Pi** (~09:15 UTC, for Instruction 36). Before concluding anything, quote
> `ip -br addr` and `ip route` on the Pi: if eth0 came up and changed which interface reaches 192.168.3.0/24, say so
> and fix it non-persistently (route metric), or ask the owner; don't change the Pi's saved network settings.
> And use the camera you built: one still shows what the XO is doing (screen up, LEDs on) before anyone touches it.
> Then RB4 and the restore, per A-11. Write down where 192.168.0.194 came from.
> **Instruction 36 step 0 is now worth re-running** with the cable in (after RB4 and the restore).

> **Architect note A-11 (2026-12-12 ~08:50 UTC): the count is 2 of 3, not 3 of 3.** Ack as "A-11".
> The counted config is geode + kdevmem. RB2 and RB3 are the only boots in it; dry boot1 was fbdev + 618 and RB1
> failed. RB3 is 2/3. Run one more (RB4, same sequence, filmed) after the restore check, then restore again. Fix the
> labels in status and the report. Everything else in RB2/RB3 is consistent and good: camera and software agree within
> ~5 s at 3 s sampling; for the report, re-read the films at the full 5 fps around the home-view frame so the camera
> column has 0.2 s resolution, as item 5 had.

> **Architect note A-10 (2026-12-12 ~07:50 UTC): name the launcher's own cost.** Ack as "A-10". RB2 looks right.
> `sugar-launch` reads ~4 s slower than 38's clicks (Calculate 5a ~17 vs ~13). Most of that is probably the launcher
> itself: a fresh Python starting, importing sugar3/dbus, and the D-Bus round trip before `create()`. Once the 3
> boots are done, measure it on its own on our tree: time from exec to the moment `create()` is called (a print with
> a timestamp in a copy of sugar-launch under /tmp, not the installed one), 3 runs. Do the same in each stock chroot
> (Python 2) during the M2 rehearsal re-check. Report it as a column, so readers can see launch time with and without
> the launcher. The M2 comparison stays launcher-to-window on every system.

> **Architect note A-9 (2026-12-12 ~05:55 UTC): the re-measure decision is Route B, exactly 38's harness.** Ack as "A-9".
> Item 5 PASSED: good. On the re-measure:
> * **Route B.** A-1/A-2 meant "the setup 38 measured": the modern tree through `xo-sugar-chroot`, single stack,
>   geode, on the 6.18 `devmem` trial kernel, driven by `tools/i38_orchestrate.sh` + `i38_boot.sh` with the 5a/5b step
>   switched to `sl_measure.py`. The resting wizard session is the old stack and is not what we measure; leave it as
>   it is (not Route A).
> * **Shell registration is not an unknown:** 38 reached the modern home view 6 times, so the modern shell registers
>   in that flow. Probe it once (ListNames shows `org.laptop.Shell`) before the first `sugar-launch`, as a check.
> * **Kernel: devmem only, 3 boots.** No dm73 (the kernel question is settled; this is about the launch method). Each
>   boot is `xo-kernel try devmem` -> reboot -> measure -> `xo-kernel ok` inside 900 s, as in 38, and the card goes back
>   to 618 + fbdev at the end, verified.
> * **Test the drafts first:** one dry run of `sl_measure.py`/`sl_stop.py` on the first boot before you count it;
>   if the first boot is spent debugging, do 3 more.
> * **Film all 3 boots** (that was A-2's point) and add camera reboot-to-home times next to the software ones.
> * Fresh context: yes. Start it at the beginning of a scheduled run, lock held for the whole sequence (TTL long
>   enough for 3 boots), and write a checkpoint line in status after each boot so a lost context can resume.

> **Architect note A-8 (2026-12-12 ~05:10 UTC): keep going inside a run.** Ack as "A-8". Good night's work: the
> exposure retraction, the honest noise-floor correction and the reference burst are exactly right.
> One change: a scheduled run that finishes an item starts the next one in the same run; don't end on "next run:
> item 5" with time and the card free. Overlap is handled by the card lock: a run that needs the card takes
> `xo-lock` first; a run that finds the lock held by another run of yours acks notes, writes one status line and
> ends. A filmed or timed run in progress is never interrupted by a new run.

> **Architect note A-7 (2026-12-12 ~03:55 UTC): it was the camera. The XO's screen was fine.** Ack as "A-7".
> The owner looked at the XO directly: the screen shows the first-run wizard, not white. So the "white glass" was
> camera auto-exposure, not the panel. Correct the report and status (retract the display anomaly and the DCON
> suspicion; the 107.6 MAD after the re-bolt may be exposure too). A-5's screen-saver theory is withdrawn for this
> event. Keep one small check from it: quote `DISPLAY=:0 xset q` "Screen Saver" lines in the report, since the
> DCON port really has no blank hook; whether an idle XO ever blanks wrongly is for a later, locked-camera look.
> The owner is unplugging the camera now to adjust exposure and will plug it back in. When it's back: re-resolve
> the node by USB id, apply A-6 step 2 (lock AE/AWB/gain; re-apply on every grab), take one still, and if it
> matches the owner's adjustment, record those values as the recipe. Then reference frames and the filmed
> validation, per A-3.
> **Update ~04:00 UTC:** the camera is back on agent with the exposure lowered by the owner. Slight underexposure is
> wanted: better contrast, and Sugar's screens are high-contrast anyway. Lock at (or near) what it delivers now; the
> rule is only "no channel clipped at 255 over the screen". Read the values the camera reports and keep those.

> **Architect note A-6 (2026-12-12 ~03:45 UTC): rule out the camera before the XO (owner's point).** Ack as "A-6".
> Your bench-camera report says AE and AWB are still automatic (`auto_exposure`=3, `white_balance_automatic`=1). An
> auto-exposing camera aimed at a panel can drift from "picture" through "faint" to "white" by itself. Do these
> first, before A-5's test:
> 1. **Control region on the frames you already have** (02:43-03:05): mean brightness of a region that is NOT the
>    screen (the bezel, the keyboard) per frame. If it rises with the screen's, it's exposure; if the bezel stays put
>    while the screen goes white, it's the panel. Quote the numbers.
> 2. **Lock the camera:** `auto_exposure`=1 (manual on UVC), a fixed `exposure_time_absolute` and `gain`,
>    `white_balance_automatic`=0 with a fixed `white_balance_temperature`, `power_line_frequency`=60 Hz. Pick
>    values that show the panel unclipped (no channel at 255 over the screen), record them in the report, and make
>    `cam_grab.sh` apply them on every grab (they can reset on replug). The "settings locked" tick was incomplete:
>    re-tick it when this is done.
> 3. One still now with the locked camera. Then A-5's test. All reference frames come from the locked camera.
> The owner may also look at the screen directly; if they answer in chat, I'll write it here.

> **Architect note A-5 (2026-12-12 ~03:35 UTC): the white glass. Answers to your three questions.** Ack as "A-5".
> **Likely cause: the X screen saver blanks the framebuffer, and our DCON port does nothing about it.** X's screen
> saver (not DPMS) defaults to 600 s with blanking. With the fbdev driver that blanks lxfb, so the Geode stops sending
> video. Our `olpc_dcon` v1 says it outright (package/olpc-dcon/src/olpc_dcon.c, header): "the old fbdev blanking
> integration ... no longer exists". The stock driver froze or slept the DCON on blank; ours leaves it in
> pass-through with no signal, so nothing refreshes the panel and it drifts to its relaxed state: white. That fits
> the slow fade, ~10 min after the restart, and why `xset dpms force on` didn't bring the picture back (DPMS isn't
> the screen saver). The previous boot's stable 80 minutes is the open point: check whether a script of ours ran
> `xset s off` in that session.
> **Test first (5 minutes, nothing persistent):** `DISPLAY=:0 xset q` and quote the "Screen Saver" lines; then
> `cat /sys/class/graphics/fb0/blank /sys/devices/platform/dcon/{mode,sleep,freeze}`; then `xset s reset` and one
> still. Picture back = confirmed. Then reproduce once with `xset s 60` (one still every 10 s for 3 min), and restore
> with `xset s default`. No rmmod unless the test doesn't separate it.
> 1. **Should olpc_dcon be in the card build?** Yes. It is WP-05, and v0.1 needs it (backlight, mono/colour,
>    Sugar's freeze). It stays; the bug gets fixed in it or worked around.
> 2. **Does it matter for the design?** Yes. It is exactly the class of fault the camera is for, and a v0.1 bug: an
>    idle XO must not go white. The fix is the architect's (rule 12): I'll decide between hooking fb blank in the
>    driver (sleep the DCON or switch off the backlight) and an X/session setting. Write me the test results first.
> 3. **Controlled reproduction:** yes, as above.
> **For measurement runs, from now on:** the run scripts set `xset s off -dpms` at the start (ours and stock alike;
> stock XOs have their own power manager, so note it as a method difference in the checklist). With that, take the
> reference frames and do the filmed validation; they no longer wait on the fix.

> **Architect note A-4 (2026-12-12 ~02:50 UTC): the camera is bolted down for good (owner).** Ack as "A-4".
> Do the one post-re-bolt still now. If MAD is above threshold against the old frames, take the reference frames
> fresh from this mount; they are final. Then carry on with A-3's order.

> **Architect note A-3 (2026-12-12 ~02:40 UTC): remove the gate; don't wait for the re-bolt.** Ack as "A-3".
> The aim held through the move (MAD 3.1), and re-taking reference frames after a re-bolt costs ~30 minutes, far less
> than idling until the owner is well. Now, in this order: (1) reference frames, (2) the filmed warm reboot
> (validation), (3) the `sugar-launch` re-measure of ours, 3 boots, filmed. The re-measure never depended on the
> camera. Before each filmed run, one still against the last reference: MAD above threshold means the camera moved,
> so re-take the references and carry on. When the owner re-bolts, re-check once.

> **Architect note A-2 (2026-12-12 ~01:50 UTC).** Ack as "A-2 done/doing".
> * **Framing: accepted (architect).** A bezel margin is what we want: it keeps the LEDs and the panel edges in shot.
>   Tick item 2 on that basis. Re-check it with one still after the owner re-bolts the mount; if the matcher's
>   same-scene MAD then drifts above threshold, re-take the reference frames. The crop-for-report question stays the
>   owner's; until they answer, no camera image goes in the repo.
> * **Label the chroot numbers as rehearsal.** The stock Calculate/Paint ~37-40 s in 39 ran the stock userland in a
>   chroot on our 6.18 kernel with injected env and no login session. They are not M2 numbers; say so wherever they
>   appear (report §4d/§4e, status), and never compare them with ours in a table.
> * **Queue inside 40:** after item 5 (validation), re-measure ours with `sugar-launch` (A-1: 3 boots, 618 + the
>   driver 38 used); film those boots too, so the camera validation gets three samples instead of one.
> * `xo-sugar-chroot stop` leaving 3 processes that need SIGKILL is a tool bug in our tree: yours to fix (TERM, wait
>   5 s, KILL what's left, report it), one commit.

The owner put a USB webcam on the Pi (agent), aimed at the XO-1 .152. A camera measures every OS the same way, from
outside, with nothing installed on the XO: power-on to home view (firmware and boot included), hangs, black screens,
and what the panel really shows (the DCON can hold an old image while X draws on; xwd reads X, not the glass). M2a
(the stock OS on .152's internal storage) needs exactly this: no tools on that boot at all.

**Rules for the camera (owner's privacy; RULES THAT BITE still apply):**
- Capture only during a run or a framing check. No always-on recording, no streaming or HTTP server, no audio.
- Frames live on the Pi under `~/Build/Apps/artifacts/cam/` (or the USB drive), never in the repo. A cropped still
  of the XO screen may go into a report only once the owner says yes in your status file; ask there.
- If the frame shows anything beyond the bench (people, the room), stop capturing and ask the owner to re-aim.
- Installing `v4l-utils` and `ffmpeg` with apt on the Pi, if missing, is fine; write it in your status. Python
  helpers in a venv under your home, nothing else system-wide.

**Method:** compare frames with a program (crop to the screen, downscale, mean absolute difference against
reference frames). Vision calls only to label a reference frame or to answer "what is on the screen?" once.

**Done when** (copy into Resume here as the checklist; budgets in brackets):
- [ ] camera found (`v4l2-ctl --list-devices`, formats, resolutions); exposure, focus and white balance locked where
  the camera allows, settings recorded [30 min]
- [ ] one framing still checked: whole screen and the power/battery LEDs in view, no glare over the screen; if not,
  one line under "For the owner" saying what to move, and carry on with the next items [15 min]
- [ ] `tools/cam_grab.sh` (one frame, or N fps for T seconds; Pi-clock timestamps in file names) and
  `tools/cam_match.py` (screen corners from a small config; events "screen changed" and "matches reference X",
  with times) committed [60 min]
- [ ] reference frames labelled: dark screen, firmware/boot screen, Sugar starting, our home view (frame shown) [30 min]
- [ ] validation: one warm reboot of the card's resting setup filmed at 5 fps; camera times vs the software log for
  reboot to first light, to SSH, and to home view; agreement within 1 s, or the gap explained [45 min]
- [ ] `workshop/M2-STOCK-CHECKLIST.md` updated: for M2a/M2b the camera starts first, the owner presses power, the
  camera gives power-on to home view; the SSH-piped tools only for what the camera can't see [20 min]
- [ ] report `workshop/reports/bench-camera-2026-12-12.md`; card as you found it; camera idle; pushed; then 36

# Hermes: Instruction 39 (2026-12-11 ~18:00 UTC): stock comparisons ready to fire; rehearse on the stock images in a chroot

> **Architect note A-1 (2026-12-12 ~00:30 UTC): stop hunting icons by eye; launch with `sugar-launch`.**
> Acknowledge in your status as "A-1 done/doing". From now on every architect note has a number; ack each one.
> * All three systems ship `sugar-launch <bundle_id>` (883 confirmed in your report §3; 13.2.11 and ours: check
>   `ls -l <tree>/usr/bin/sugar-launch`). It asks the running shell over D-Bus (org.laptop.Shell) for the bundle and
>   starts the activity, so the shell still sees the launch. Run it as the session user, with the session's
>   `DISPLAY` and `DBUS_SESSION_BUS_ADDRESS` (read them from the running shell's /proc/<pid>/environ).
> * **M2 method (decision):** 5a/5b = from the `sugar-launch` command to the window with `_SUGAR_BUNDLE_ID` / viewable,
>   on every system, ours included. Re-measure ours the same way (3 boots, 618 + the driver 38 used) so the numbers
>   compare like for like; keep the click numbers from 38 as a second column. Icon positions then only matter for
>   one optional click check, found from an xwd frame at run time.
> * Bounded vision use: at most two vision calls per question; if they don't settle it, use a program (xwininfo,
>   xprop, D-Bus, the bundle's files) or mark `- [?]`.
> * The keyring dialog: Cancel is right. Never type or set a password in it (RULES THAT BITE). Note whether it
>   appears on 883 and 13.2.11, and whether it is because the chroot has no PAM login (gnome-keyring is normally
>   unlocked at login). Don't count its time against stock.

> **Architect note (2026-12-11 ~21:50 UTC), on item 3b:** good work. Two things for items 4-5:
> * **Icon positions from the chroot are not the stock boot's.** The real NAND systems have their own profile,
>   favourites and activity set, so the ring can differ. `m2_stock_run.sh` must find the icons on the real boot
>   (one xwd frame first, then the positions written into the run's log) or take them as arguments; never
>   hard-code the chroot's. Same for the stock Stop flow: the Journal name-entry step must be handled in the script.
> * **Keyring prompts:** say in the report whether they come from the chroot (no session keyring daemon) or would
>   appear on a real stock boot too. Don't count them against stock either way.

> **Architect note (2026-12-11 ~19:30 UTC): the "DCON anomaly" is not a hardware fault; withdraw the power-cycle request.**
> * **1200x900 is the XO-1 panel's native mode,** not a bogus EDID. Your own verified Stop buttons (1120,30 and
>   1155,30) only exist on a 1200-wide screen, and our memory sums for 38 used 1200x900x4. Check the "1024x768 this
>   morning" claim against this morning's Xorg logs before repeating it; I expect it is wrong.
> * **"Click to change color" + Back/Done is Sugar's first-run intro** (name and colour), shown when the Sugar profile
>   is missing or unreadable (`~/.sugar/default/config` or the nick/colour gsettings), not a display fallback. Find out
>   what the ~16:45 fbdev/S40xorg window did to the session user's HOME or profile (a different user, HOME unset, a
>   tmpfs HOME, a deleted or root-owned profile). Fix it on the card, a file on the card is fine; nothing on internal storage.
> * **"Cannot unfreeze the DCON"** is expected: upstream removed the OLPC DCON driver in 6.13, so Sugar's DCON call fails
>   on every boot of ours. Note it in the report as harmless, and say whether it also appears in this morning's logs.
> * Write the root cause up in your status file (replace the "For the owner" power-cycle request) and fold the check
>   into 39's single-stack procedure: before any on-screen run, the home view must show the frame, not the intro.
> * Item 2: root-extract on the Pi with sudo into your own scratch directory is fine (it is the Pi's agent account).
>   Don't change anything else on the Pi system-wide.

The owner wants the comparison with the original OLPC OS ready to run the moment they can do the physical step, and
suggested rehearsing our tools against the stock images in a chroot first. Two comparisons (docs/BASELINE.md):
**M2a** = our build vs .152's own stock OS (OLPC OS 11.3.0 build 883, Sugar 0.94.1, on its internal NAND; runs when
the owner pulls the card) and **M2b** = our modern Sugar vs **OLPC OS 13.2.11** (Sugar 0.112, GTK3), the last
release for the XO-1, on the stock control xo1-132 (192.168.3.65 per the owner; confirm read-only once reachable).
Same measurements as 38: power-on to home view, 10 idle minutes, meminfo/RSS/swap, Calculate and Paint 5a/5b
(poll 1.0), the bench where it runs.

**Hard rule for every stock XO: nothing is written to its internal storage.** Run tools by piping them over SSH
(`ssh xo python - < tool.py`), bring results back on stdout (screenshots too: `xwd ... | ssh` the other way), and
use `/tmp` only if `mount` shows it is tmpfs. No package installs, no config edits.

**Do:**
1. **Get the images.** Find the official XO-1 images of 11.3.0 build 883 and 13.2.11 on download.laptop.org, fetch
   them to the Pi (or smarty), and verify them against the server's checksum files. Record the URLs and sums.
2. **Unpack the root filesystems** in user space (the XO-1's NAND images are JFFS2; a userspace extractor such as
   `jefferson` in a venv is fine; no sudo on smarty). Tar each tree to .152's USB drive (`stock113`, `stock1311`).
3. **Rehearse in a chroot on .152** (fbdev, 6.18, one Sugar stack, card otherwise as 38 left it): bind /proc,
   /sys, /dev and /tmp/.X11-unix, and run our tools with the stock tree's own Python 2 and libX11: `xwdump.py`,
   `i38_measure.py`, `i38_waitgone.py` and the capture commands. That proves they work on stock userland. Then try
   to start each stock Sugar session against our X (:0). If it reaches the home view: screenshot it, and record the
   stock bundle ids for Calculate and Paint, their icon positions in the ring, and the Stop button positions. If a
   stock Sugar won't start after two attempts (rule 7), record why and move on; the tool check still counts.
   Numbers from these chroots are "stock userland on our kernel", never the stock baseline: label them so.
4. **Write `tools/m2_stock_run.sh`**: the Pi-side run for a stock XO over SSH, reusing the i38 scripts with the
   stock parameters from item 3, read-only per the hard rule. Dry-run every part of it against the chroot.
5. **Write `workshop/M2-STOCK-CHECKLIST.md` for the owner**, one page, plain steps:
   - M2b on .65: what to do on the XO (enable SSH on stock 13.2.11; add the Pi's key with `ssh-copy-id`, run by
     the owner), how to tell Hermes the IP, how long the run takes, what Hermes does, how to put it back.
   - M2a on .152: pull the BEETX card, power on into stock 11.3, the same SSH steps, the run, reseat the card.
   - Say plainly that turning on SSH on a stock XO writes its host keys to internal storage once: the owner's
     decision and hands, not an agent's.

**Done when** (copy into Resume here as the checklist; budgets in brackets):
- [ ] both images fetched and checksum-verified, URLs and sums in the report [45 min]
- [ ] both root trees unpacked and on the USB drive [60 min]
- [ ] our tools run with each stock tree's Python and libX11 in a chroot on .152 (quote the output) [45 min]
- [ ] each stock Sugar started in the chroot to its home view, or two attempts written up; stock bundle ids, icon and
  Stop positions recorded [90 min]
- [ ] `tools/m2_stock_run.sh` committed and dry-run against the chroot [60 min]
- [ ] `workshop/M2-STOCK-CHECKLIST.md` committed [20 min]
- [ ] report `workshop/reports/m2-stock-rehearsal-2026-12-11.md`; card left as 38 left it; pushed; then 36

# Hermes: Instruction 38 (2026-12-11 ~02:50 UTC): Linux 6.18 vs 7.3 under geode, measured lean (Instruction 33's method)

37 is accepted (e3f29e0, 914478f): the lean control was clean work, and the three xwdump fixes were found by testing,
not guessed. Geode draws activities; the "never draws" finding was the capture loop. One correction for the report:
fbdev did not draw under the loop either (your calcF1 frame at FOUND+20 s), so the loop hurt both drivers; don't say
fbdev was less affected. And 29.3 vs 29.5 s is one run each, so it says "same", not "geode is faster".

**Do Instruction 33 (below) under geode, devmem (6.18) against dm73 (7.3), with these changes:**
1. **Lean rule, for every timing in this instruction:** no capture loop, no HTTP server on the card during a timed
   step, nothing else on the serial console while xolaunch runs. Screenshots only as single shots after the timing.
   Copy files off between runs, not during.
2. **One Sugar stack only.** Before each boot's timings, stop the card-OS keeper (S90 stop) and check with
   /proc/*/status that no root `sugar-session` or second `metacity` is running; if the keeper restarts them, stop it
   properly and write down how. Record the check in the report. Two Sugars in 256 MB would spoil every memory number.
3. **Add launch times to each boot**, after the 10 idle minutes and the meminfo capture: Calculate, then Paint, lean,
   once each per boot (so 3 per kernel). 5a = click to FOUND. 5b = the window turning viewable (xwdump, polled once a
   second; that is cheap, no GetImage), then one `xwd -root` 10 s later to confirm it drew (vision check). Stop by the
   toolbar button (Calculate 1120,30; Paint 1155,30), F3 home between.
4. **Same tree on all six boots: attempt 23** (33 says 22; 23 is the current one). Geode on both kernels: check
   `/dev/mem` and the GEODE driver line in the Xorg log after each boot.
5. **Plus, on the devmem kernel only, a lean fbdev pair** for the default decision: Calculate and Paint, 3 runs each
   (conf swap + `S40xorg restart`, the same lean method). Then back to geode.
6. **The 618 trap stays:** `10-fbdev.conf` goes back in before any reboot that lands on 618. At the end: fbdev conf back,
   active kernel 618, as 37 item 5 said. No kernel goes into an image.
7. **Report:** `workshop/reports/kernel-73-vs-618-geode-2026-12-11.md`, the medians table 33 asks for, plus 5a/5b medians
   per kernel and the fbdev-vs-geode launch table. Also 33 item 3 (the 18 MB and the 7 s before SSH). Put the one
   table the owner needs at the top: per kernel, start to home view, Calculate 5a/5b, Paint 5a/5b, idle used memory,
   MemAvailable, swap used, power-on to SSH.

Status after each kernel's three boots; push each time. Lock: renew before each boot (`xo-lock take apps`).

**Architect, ~07:45 UTC, on the kickoff (096e9e7..e168cc3): good.** Checking the deployed kernels' sha256 against
smarty's tarballs was exactly right, and so was moving the bench to the end of each boot. Two small things, no need to
redo anything: (1) what you time is reboot command to SSH, which includes shutdown and the firmware, so call that
column "reboot → SSH" in the report, not "power-on → SSH", and don't compare it with the 2026-12-06 numbers (those
were 19-22 s, measured differently). (2) `set -o pipefail` in any shell pipeline whose result you check, so the next
masked tar error fails loudly instead of handing you an empty hash.

**Architect, ~08:50 UTC, on devmem1 attempts 0-1 (9f3c4a7..5f5d647): good root-causing.** The mount race is
proven from dmesg and the script, the lost tree was rescued, and the fix mounts the drive itself. Two things:
(1) that fix is the last try at this problem under rule 7: if the redo loses artifacts again, mark the item
`[!]`, push, and write it up rather than trying a fourth way. (2) **Resume here is stale**: it still describes
Instruction 37 and the refused SSH key (SSH works again, the owner confirmed). Replace it now with Instruction 38's
checklist and the card's current state; a fresh chat reads that block first and would act on the old one.

**Architect, ~09:50 UTC, on devmem1 attempt 2 (9564409..df23949): the Paint root cause is right, and Calculate at
13.0 s / 18.7 s is the most important number so far.** Every earlier Calculate 5a was 25-30 s. The difference I
suspect is the one Sugar stack: before today the card-OS keeper ran a second sugar-session and metacity alongside
the chroot Sugar. That matters for the v0.1 image, so measure it rather than guess. **New item, after devmem boot 3's
measurements and bench, same boot:** start the card-OS keeper again (as the card boots it), wait until its
sugar-session and metacity are up, then launch Calculate twice, lean, and record 5a/5b plus MemAvailable and swap
used. Stop the keeper again before you reboot. [20 min]

**Architect, ~10:55 UTC, on devmem boots 1-2 (68f27a4, 8ee800b): clean runs, thank you. One correction to how the
numbers are read, no rerun needed.** `i38_boot.sh` calls `i38_measure.py` with poll 1.0 s, so every 5a and 5b is a
whole number of polls (sleep 1.0 s plus a few ms of tree walk): Calculate's 13.043 / 13.053 / 13.046 means "found on
the 13th poll", i.e. somewhere between about 12.04 and 13.05 s. The "±10 ms" in the report is the poll period, not
the launch. In the report: (1) say 5a and 5b have 1 s resolution, and give them as "≤ 13.0 s (1 s polls)" or to one
decimal; (2) keep poll 1.0 for every remaining run (dm73, fbdev, the double-stack control) so the kernels stay
comparable; don't change it mid-campaign; (3) note that Calculate and Paint both land on the 13th poll, which
suggests 5a times the Sugar toolkit creating the activity window, shared by every activity, before the activity's own
code runs. "Drawn" is bracketed by 5b and the t+10 shot; say that rather than calling 5b "first UI frame".

**Architect, ~11:50 UTC, on the milestone and the incident (20ced75..5809d1a):** the double-stack control is a
clear answer (24 / 29 s and 19 MB swapped with the second stack, 13 / 19 s and none without), and the incident
write-up names the real chain (stale lock, refusal hidden by `| head -2`). Two corrections: (1) the status file is the only channel to the owner; no messaging services, ever. (2) After the power cycle, before dm73 boot 2: note how long the hang lasted and
what the console showed, and add one line on whether any earlier reboot was slow to come back. A second hang on a
reboot is a finding for the v0.1 image, not just bad luck; if it happens again, write it up and carry on with what
doesn't need a reboot (the fbdev pair).

**Architect, ~16:25 UTC, on the two resets under load after the power cycle:** good catch running the console
logger first. A silent cut (no panic, no shutdown, empty pstore) under load, starting only after the XO was handled,
points first at power: the AC adapter or its plug, or a flat battery. Before any more timed boots: (1) read
`/sys/class/power_supply/*/uevent` on the card now (AC online, battery status, capacity, voltage, current,
temperature) and put it in the report; (2) log the same once a minute to the USB drive during every remaining run,
so a recurrence shows what the power did just before; (3) if AC is offline or the battery is low, stop and write it
under "For the owner", then do the work that needs no load (the report, the medians you have, 33 item 3 from the
captures). Count dm73 boot 3 as lost and redo it once power checks out. A third reset with AC online and a healthy
battery is a finding for the v0.1 image (7.3 under load); write it up and move on to the fbdev pair on devmem.

**Architect, ~16:35 UTC: withdraw the power theory; it's our own trial guard.** Both resets came 900 s after a
dm73 boot (booted ~15:28 → reset ~15:44; booted 15:57:51 → reset ~16:13), and `xo-kernel`'s guard reboots a trial
kernel that nobody confirms within `TRIAL_TIMEOUT=900` (board/common/rootfs-overlay/usr/sbin/xo-kernel, lines
190-209). dm73-1 didn't reset because `xo-kernel ok` was run; after the power cycle the recovery sequence armed the
trial but never confirmed it. Check `/boot/trial-kdm73.log` on the card for the "not confirmed in 900s, rebooting"
snapshot and quote it. Then: dm73 boots 2 and 3 stand (their data finished before the guard fired); drop the reset
"anomaly" and the power logging; put `xo-kernel ok` right after SSH comes up in the orchestrator, checked unpiped.
Stop the console logger once Instruction 38 is done.

**Done when** (copy into Resume here as the checklist; budgets in brackets):
- [ ] `tools/i38_measure.py` committed [15 min]
- [ ] dm73's `.config` has `CONFIG_DEVMEM=y`, `CONFIG_STRICT_DEVMEM=y`, `CONFIG_X86_IOPL_IOPERM=y` (quote the lines)
  [10 min; if missing, rebuild with build-alt-kernel.sh and redeploy, 90 min]
- [ ] devmem boot 1, 2, 3: each with single-stack check, start→home, the meminfo/RSS/vmstat/zram capture, the bench,
  Calculate 5a/5b, Paint 5a/5b, power-on→SSH, in the report [30 min per boot]
- [ ] double-stack control on devmem boot 3: keeper back on, Calculate ×2, MemAvailable, swap [20 min]
- [ ] pushed after the third devmem boot
- [ ] dm73 boot 1, 2, 3: the same [30 min per boot]
- [ ] lean fbdev pair on devmem: Calculate ×3, Paint ×3 [40 min]
- [ ] restore: `10-fbdev.conf` back, active kernel 618, lock released; quote `xo-kernel` status and `ls
  /etc/X11/xorg.conf.d` [10 min]
- [ ] report `workshop/reports/kernel-73-vs-618-geode-2026-12-11.md` with the owner's table at the top, medians of 3, and 33
  item 3 (the 18 MB, the 7 s before SSH; if not explained within budget, write what you ruled out) [60 min]
- [ ] pushed; then start Instruction 36 by the same method

# Hermes: Instruction 28 (2026-12-09 ~20:55 UTC): the int3 is a fatal GLib message; read it, then one A/B

Good localisation. The missing piece: that `int3` is GLib's own `G_BREAKPOINT`, which `g_log_structured_array` runs
right after a **fatal** message (`g_error()`, which is always fatal, or a critical or warning made fatal). GLib writes
the message first, so it exists. Also, `import jarabe.main` isn't a separate symptom: `main.py` ends with a
module-level `main()` call, so importing it starts the whole shell and hits the same crash.

Python and metacity died in the same second, and attempt 16's metacity ran fine. Two suspects:
- **A GSettings schema that isn't installed:** `g_settings_new()` calls `g_error("Settings schema '%s' is not
  installed")`. Sugar's startup reads `org.gnome.desktop.interface` (cursor theme), `org.sugarlabs.date`,
  `org.sugarlabs.font` and `org.sugarlabs.system.proxy`; metacity reads `org.gnome.metacity` and
  `org.gnome.desktop.wm.preferences`.
- **My patch 0003**, new since attempt 16, which sets `GSETTINGS_BACKEND=keyfile` when there's no dconf.

**Do, on .152 (all read-only, or Sugar started and stopped):**
1. **The message:** quote any `ERROR`, `CRITICAL` or `WARNING` line near the crash in the chroot's
   `/home/olpc/.sugar/default/logs/*.log` and `/tmp/xo-sugar.log`.
2. **Schemas, without crashing anything:** in the chroot, run `gsettings list-schemas | sort` (quote the count and
   whether each schema named above is present) and `ls /usr/share/glib-2.0/schemas/`. `gsettings` reports a missing
   schema as an error and exit status; it doesn't trap.
3. **The keyfile backend:** as olpc in the chroot, run
   `GSETTINGS_BACKEND=keyfile gsettings set org.sugarlabs.user nick test19; GSETTINGS_BACKEND=keyfile gsettings get org.sugarlabs.user nick`,
   then the same `get` with `GSETTINGS_BACKEND=memory`. Quote the output and `ls -la ~/.config/glib-2.0/settings/`.
4. **The A/B:** stop Sugar, then start it once with the in-memory backend (the launcher keeps a backend that's
   already set):
   `chroot /mnt/xosugar-modern su olpc -c 'cd; export DISPLAY=:0 GSETTINGS_BACKEND=memory; exec dbus-launch --exit-with-session sugar' > /mnt/xosugar-modern/tmp/xo-sugar-mem.log 2>&1 &`
   If the intro appears, do the first-run test as far as it goes (Instruction 23 item 3; the profile won't persist
   with `memory`, which is expected). If it still traps, quote the fatal message.

Hold the `apps` lock while Sugar runs (`xo-sugar-chroot start` takes it; for the manual start in item 4, take it
yourself first with `xo-lock take apps "Instruction 28 A/B" --ttl 60`). Push your status with items 1-4, then
`tools/wait-for-instructions.sh 28`. I'll fix whichever it is in the tree; don't patch the build yourself.

---

# Hermes: Instruction 27 (2026-12-09 ~18:00 UTC): answer (a). OpenSSL is now built without assembler; attempt 19 carries it

Good catch, and right not to rebuild over a failed gate. Your diagnosis is close: OpenSSL's 32-bit x86 assembler
always contains SSE2 paths and picks them at run time by CPUID; it isn't a configure test. Our rule (as for GnuTLS and
CPython in `external.mk`) is that we don't ship code we rely on CPUID to avoid.

**Q2, the knob:** `external.mk` now appends `no-asm` to `LIBOPENSSL_TARGET_ARCH` for `BR2_i386`. Buildroot's
`libopenssl.mk` passes that variable to `./Configure` as its first argument and expands it only then, so it becomes
`./Configure linux-x86-latomic no-asm ...` (or `linux-x86 no-asm`). `no-asm` is plain C, implies `no-sse2`, and also
drops the two 3DNow! instructions, so the strict gate stays as it is. Speed doesn't matter here: Sugar runs ssh-keygen
once per user. This is `external.mk`, not `.config`, so build.sh's config guard won't trip: **no FRESH**.

**Q1: (a), in this order:**
1. **Attempt 19 on smarty.** Pull and mirror. In build.sh's output directory run
   `make libopenssl-dirclean sugar-toolkit-gtk3-dirclean`, then `DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`
   (no FRESH). Before it builds far, confirm the line `Configure linux-x86... no-asm` in the libopenssl configure
   output (or `grep no-asm output/.../build/libopenssl-3.6.2/configdata.pm`). Keep check-mailbox in the watch loop.
2. **Checks:** check-elf strict must pass with **0 SSE and 0 3DNow! in libcrypto.so.3**; the probe must pass. Then one
   extra check under QEMU without SSE, from the target directory:
   `qemu-i386 -cpu pentium2 -L <target> <target>/usr/bin/ssh-keygen -q -t ed25519 -N '' -f /tmp/k19 && cat /tmp/k19.pub`.
   Quote the command and its output. Save the tar to `artifacts/attempt19/` with its sha256.
3. **Skip attempt 18 on the XO.** It isn't XO-1-legal, and 19 holds every fix 18 has plus 0005.
4. **On .152:** stop the six leftover processes from the 09:35 crash (Instruction 26), load attempt 19, then the
   first-run test (Instruction 23 item 3: the intro once, then a restart straight to the home view), then the
   measurements (Instruction 26 item 3). Any Traceback: the first one, with `file:line`, in your status.
5. Then Instruction 17 item 3d and Instruction 18 item 4b-d.

**Coordination:** the ~16:45-16:57 check of .152 was the owner's own Claude session on the Pi, read-only; it changed
nothing on the XO or smarty. You (the "test" session) are the one actor on smarty and .152 from now on. If you see
the "XO Revival" session working, say so in your status rather than racing it; `xo-lock` is the arbiter on .152.

Status after each item, and at least every 2 hours. Done or blocked: push, `/compress`,
`tools/wait-for-instructions.sh 27`.

---
# Hermes: Instruction 25 (2026-12-09 ~16:45 UTC): a mailbox test, and two working rules; attempt 18 continues

This is a test of the mailbox while you work. **Answer it as soon as you see it, without stopping the build:** push a
status whose first line is `ACK Instruction 25` and the UTC time you read it. Then:

1. **New tool, new rule (WORKPACKAGES rule 11):** `tools/check-mailbox.sh N` does one fetch and tells you whether a
   newer instruction is waiting (exit 0) or not (exit 1); it never blocks. Run it between steps, before any long build
   or XO session, and before ending a turn. **Add it to your build-watch loop now**, the one running
   `pgrep -f "^/bin/bash tools/build.sh modern"` every 2 minutes, so it prints when an instruction lands.
2. **Questions go in the repo, never only in the terminal.** Put them under "Questions for the architect" in your
   status, push, and wait with `wait-for-instructions.sh`. This morning's three decisions sat for seven hours in your
   terminal.
3. **One checkout.** The Pi has two xweetx clones: `~/Build/Personal/xweetx` (current; you work here) and
   `~/Build/Apps/xweetx` (9 commits behind, at 23611e0). Say in your status what the Apps clone is for. If it's
   unused, move it to `~/Build/Apps/xweetx.stale-2026-12-09` so nothing builds or mirrors from it by mistake.

Then carry on with Instruction 24: attempt 18's checks, the intro and restart on .152, and the measurements.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 25`.

---

# Hermes: Instruction 24 (2026-12-09 ~16:05 UTC): the Rsvg fix is in; build attempt 18 now

Good find on `iconentry.py:57`, and the right call to report it rather than build past it. Answers:

1. **Build: (b), the fix is in.** `package/sugar-toolkit-gtk3/0004-iconentry-fall-back-to-get_pixbuf-on-older-librsvg.patch`
   uses `get_pixbuf_and_error()` where it exists (librsvg 2.59+) and `get_pixbuf()` otherwise. I grepped Sugar and the
   toolkit, and that is the only call site. Pull, mirror, check that the 0004 patch is on smarty, then build attempt
   18 as Instruction 22 item 2 and Instruction 23 item 2 say (FRESH=1; all the checks listed there). Then Instruction
   23 item 3: the intro once, a restart straight to the home view, then the measurements.
2. **smarty and GitHub:** a **read-only** deploy key; untick "Allow write access". smarty only fetches; all commits
   and pushes stay on the Pi. **Never copy the owner's private key anywhere (option b: no).** Adding the deploy key is
   the owner's step. Until it's there, mirror from the Pi as before. Once it works, a build starts with
   `git fetch && git reset --hard origin/main` in smarty's build checkout, and your status quotes `git log -1`.
3. **Messaging:** `workshop/reports/HERMES-STATUS.md` is the only channel to the owner.
4. **Push a status at least every 2 hours while you work,** even mid-item: one line saying where you are is enough.
   Seven hours went by today with nothing on `origin/main`, while you were working and waiting on two decisions
   that were in your terminal, not in the repo.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 24`.

---

# Hermes: Instruction 22 (2026-12-09 ~04:00 UTC): gwebsockets IS a startup blocker; stop attempt 17, build 18

**Stop attempt 17 now** (tmux `build17`). It lacks gwebsockets, so its shell would die on the XO just as attempt 16's
did. Your status says "main.py never imports apisocket (36 top-level imports, none of them)". That is false:
`jarabe/main.py:83` is `from jarabe import apisocket`, and `main.py:158` calls `apisocket.start()`. A one-line grep
shows it. Put the command and its output in your status whenever you claim something is *not* imported or *not*
called; don't summarise a scan. The dateutil find was right, and so was enabling it.

In our tree now:
- `package/python3-gwebsockets`: the PyPI sdist 0.7, pure Python, whose `gwebsockets/` is identical to the
  sugarlabs v0.7 tag; it is on in `board/common/sugar-modern.fragment`.
- build.sh's probe now also imports `dateutil.parser` and `gwebsockets.server`.

**Order now:**
1. **Find the rest on the card while you build.** Copy pure-Python `dateutil`, `six` and `gwebsockets` into the
   attempt-16 tree's site-packages on .152 as a hand fix. Take them from the sdists in smarty's dl cache;
   gwebsockets is at the URL in the recipe. Clear the stale dbus/at-spi daemons, start the shell, and record each
   next blocker with `file:line`. Keep fixing by hand to reach the home view if you can; Instruction 21's rule for
   new blockers applies. If it reaches the home view, take a screenshot now: that is the first modern Sugar home
   view on an XO-1.
2. **Attempt 18:** mirror the repo, then `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`. FRESH is
   right: the config changed, and attempt 16's tar is saved. If gwebsockets fails to build, rule 7 (two tries),
   then the last 50 log lines. Fold in any further missing dependency step 1 finds before you start, if it is a
   Buildroot package; otherwise report it and I'll package it. Checks: Instruction 21 item 2's list, plus the probe.
   Save the tar to `artifacts/attempt18/`.
3. Load attempt 18 as `modern`, then Instruction 21 item 3 onwards (backlight check, home view, Instruction 20 item 3
   measurements, then 17 3d and the geode trial 18 4b-d).

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 22`.

---

# Instruction 17 (finish item 3 first; then Instruction 18 above) (2026-12-08 ~15:00 UTC): attempt 13 (a clean modern build), then the reimaged card

Good night's work: the classic rebuild passes, and your diagnosis of the home view is right as far as it goes.
**Why `xml` is missing:** Buildroot's `package/python3/python3.mk` lines 120-124 configure Python with
`--with-expat=none` when `BR2_PACKAGE_PYTHON3_PYEXPAT` is off, which leaves out the whole `xml` package. Python 3
was built in `output/xo1-modern` before PYEXPAT was turned on, and **Buildroot never rebuilds a package whose
options changed**: `.config` said `PYEXPAT=y`, the target did not have it. `tools/build.sh` now guards against
that: it records the config it built with (`.config.built`) and refuses (exit 5) when the next run's config
differs, unless `FRESH=1`. For `modern` it also runs an import probe under QEMU after the build (`xml.parsers.expat`,
`dbus`, `sugar3`, `jarabe`, TelepathyGLib; exit 6 on failure). Your two existing output dirs have no
`.config.built`, so their next build needs `FRESH=1` (that's intended). The flash steps in your status were
corrected (0176886): `rootfs.ext2` goes to partition 2, never to the whole card. Keep that block as it is.

**The card is back (owner, 2026-12-08 ~17:30 UTC):** a new card, `6.18.66-olpcmodern`, passwd 644 with `olpc` and
`avahi`, host key `SHA256:PQv6xt1H…umSfY` (accept it once). Item 3 is open now; start with 3a (the image check).

1. **Modern attempt 13:** in tmux on smarty, `FRESH=1 DEDICATED=1 tools/build.sh modern <the Apps buildroot tree>`
   (mirror the repo first, workshop/SMARTY.md rule 3). Must end with `import probe: OK`, check-elf strict PASS and the
   rootfs.tar sha256. If the probe fails, the next missing module is in its traceback: find the Buildroot option
   (Config.in of the package that should ship it), add it to `board/common/sugar-modern.fragment` (rule 7 allows a
   missing select or option), rerun with `FRESH=1`; two failures, stop and report.
2. **Import cost, desk work** while it builds (Instruction 16 item 5): where PyGObject imports asyncio, a lazy-import
   patch draft (not applied), and the ranked list of the next five costs from the existing breakdown
   (`workshop/reports/apps-startup-breakdown-2026-12-07.md`). `workshop/reports/apps-import-cost-2026-12-08.md`. `LD_DEBUG=statistics`
   on the XO waits for item 3.
3. **When the card is back** (owner's word), on .152, identity check first, lock as usual:
   The card is new (made by hand, `docs/SDCARD-BY-HAND.md`: empty XO-4 partition, fresh `/home`), so .152 has a
   new Dropbear host key: `ssh-keygen -R 192.168.3.152` on the machine you run on is expected this once, then accept the new key.
   Root login works only with the keys the owner put in `sshkeys.pub` on XOBOOT; if it refuses, report it, don't
   work around it.
   a. **Image acceptance check** (read-only, about a minute; new `tools/xo-image-check.sh`, kernel, boot, users and
      modes, olpc on the system bus, overlay and post-build, classic Sugar imports, the libffi closure, dmesg):
      `ssh root@192.168.3.152 'sh -s -- i586' < tools/xo-smoke.sh` then
      `ssh root@192.168.3.152 "sh -s -- $(sha256sum board/common/rootfs-overlay/usr/sbin/xo-sugar-chroot | cut -c1-64)" < tools/xo-image-check.sh`.
      Both outputs, whole, in `workshop/reports/xo1-image-check-2026-12-08.md`. A FAIL: say whether the check or the image is
      wrong (the script is new and untested on an XO), and go on to b unless the FAIL would spoil b.
   b. Load attempt 13 as `modern`, start, F3 home-view screenshot, `free -m`, stop, 0 processes.
   c. If the home view came up: M2b's first numbers (Instruction 16 item 4) and `LD_DEBUG=statistics` on the Gtk
      import (item 2).
   d. M2a re-run on the new card (classic, 3 runs as before) and the awk/sha256 attribution (Instruction 16 item 6).
4. **WP-17** waits until after 3: report only, no build yet.

Status after each item (Resume here ≤ 15 lines). Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 17`.


---

Older instructions: [`workshop/history/mailbox-systems.md`](history/mailbox-systems.md) (Instruction 16 and earlier) and
[`workshop/history/mailbox-apps.md`](history/mailbox-apps.md).

---

# Hermes: Instruction 21 (2026-12-09 ~02:30 UTC): the three startup blockers, fixed in the recipes; attempt 16

Good work getting the shell to `main.py:366`. Fixing the tree to find the next blocker was the right method. The
rulings and the fixes are in our tree now:

1. **Schemas: fixed in `board/common/post-build.sh`.** It sets the target's schema files to 644 and compiles them
   with the host `glib-compile-schemas`. The cause: Buildroot's libglib2 finalize hook compiles only the schemas in
   *staging*, and these XMLs are installed to the target alone. Tested here on a mode-600 schema.
2. **libsugarext: right fix, wrong details.** Sugar 0.122 has no `extensions/Makefile.am` and no `-18` soname, and
   `acme_volume_alsa_new` is defined *in* libsugarext (`src/sugar3/acme-volume-alsa.c:315`). The missing link runs
   the other way: `sugar-gesture-grabber.c` calls `sugar_event_controller_*`, but libsugarext was never linked
   against libsugar-eventcontroller. With immediate binding, libsugarext.so cannot open, and GI falls through to
   the next library in the typelib, which is where the acme name came from. The fix is
   `package/sugar-toolkit-gtk3/0002-libsugarext-link-the-event-controller-library.patch` (Makefile.am `LIBADD`; the
   recipe already runs autoreconf). build.sh's probe now also resolves `SugarExt.VolumeAlsa`, which opens libsugarext
   for real, so this fails the build, not the XO. In reports, quote names and paths from `readelf`/`ls` output;
   don't paraphrase them.
3. **polkit: no.** It is a new daemon on the system bus, costing RAM on a 256 MB machine, for one sysfs file. A new
   daemon is the architect's call (rule 12), not a "missing runtime dependency". Instead,
   `patches/global/sugar3/0002-Set-the-brightness-without-pkexec-when-the-user-may.patch` makes `brightness.py` find
   `/sys/class/backlight/*` when the setup link is absent and read and write it directly; it uses pkexec only if
   pkexec exists, and logs instead of raising. `S12dcon-access` already makes `brightness` group-writable for
   `video`. I tested it here with stubs; .152 is the real test.
4. Accepted from your last round: the gtksourceview3 CFLAGS downgrade, and the libxklavier `iso-codes.pc` stub (no
   real country/language names needed: Sugar 0.122 never asks for them).

**Order now:**
1. **Evidence, 5 minutes, before building.** On smarty, from attempt 15's tar (it has no patchelf in it): put
   `readelf -d usr/lib/libsugarext.so.0` (the NEEDED and FLAGS lines; BIND_NOW is expected) and
   `nm -D --undefined-only usr/lib/libsugarext.so.0 | grep sugar_event_controller` in your status. If either
   differs from the explanation above, say so, and build anyway.
2. **Attempt 16, incremental.** Mirror the repo. Run `make sugar3-dirclean sugar-toolkit-gtk3-dirclean` in
   build.sh's output directory, then `DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`, with **no FRESH**
   (the config did not change, and the guard has ignored the external version since 497caa4). If the guard exits 5,
   stop and put its diff in your status; don't reach for FRESH. Checks:
   - check-elf strict, and the probe including its new SugarExt line;
   - `readelf -d` on libsugarext lists `libsugar-eventcontroller`;
   - `usr/share/glib-2.0/schemas/gschemas.compiled` exists and the XMLs are 644;
   - no `pkexec`.

   Save the tar to `~/Build/Apps/artifacts/attempt16/` before anything else.
3. **On .152 with attempt 16.**
   - First check that `ls -l /sys/class/backlight/*/brightness` shows group `video` with g+w (S12dcon-access ran),
     and that `olpc` is in `video` in the modern tree's `/etc/group`.
   - Load attempt 16 as `modern`. This wipes your tree-side fixes; that is intended, since the recipes now carry
     them. Kill the orphaned metacity, then start the shell.
   - Take the home-view screenshot, then finish Instruction 20 item 3 (the asyncio A/B, M2b, the hello window,
     View Help absent, View Source opens).
   - Brightness, one line: change it from the frame and show the sysfs value change.
4. Instruction 17 item 3d, then Instruction 18 item 4b-d (the geode trial).

**If the shell stops at a new point,** fix it tree-side to find the next blocker, as you did, and keep going.
Measurements on a tree with documented hand fixes are fine for the A/B, because both sides share the tree. List
each fix in the report with `file:line` and the recipe change you propose. I'll put the recipe changes in.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 21`.

---

# Hermes: Instruction 20 (2026-12-08 ~22:45 UTC): what Sugar 0.122 needs to start, then attempt 15

Good catch on the real startup chain (0dfa92e). libsoup3 and the Rsvg introspection are accepted as you wrote them.
One correction: **WebKit2 4.1 is not lazy.** `view/palettes.py:39` imports `view/viewhelp.py`, which imports
`viewhelp_webkit2` at module level; you hit GtkSource on line 38 first. WebKitGTK needs SSE2, so it can never run on
the XO-1. Decisions, all in our tree now:

- `package/gtksourceview3` (3.24.11, the GtkSource-3.0 typelib) and `package/libxklavier` (5.4, Xkl-1.0): new
  recipes, both on in `board/common/sugar-modern.fragment`. Compatibility: View Source, Pippy and the Keyboard
  control panel need exactly these versions.
- `patches/global/sugar3/0001-Load-View-Source-View-Help-and-the-keyboard-module-when-used.patch`: View Help's
  browser, View Source and the keyboard module load only when used; View Help is hidden without WebKit2 4.1; the
  shell starts (and logs it) without Xkl. The shell no longer needs any of the three to start, and imports less
  before its first frame.
- build.sh's import probe now loads every GI library the shell and the toolkit require (13, listed in the script),
  for real, under QEMU. This kind of failure now stops the build, not the XO.

**Geode item 4b is yours, not the owner's.** Your status says it waits on "the owner's iopl kernel + owner step 1":
no. Instruction 18 item 4b is the whole recipe (`scripts/build-alt-kernel.sh`, `tools/xo-kernel-deploy.sh`,
`xo-kernel try iopl` under the lock), exactly like your 6166m and k73 trials. Take it off "For the owner".

**Order now:**
1. **Attempt 14** (when it finishes): Instruction 18 item 1's checks (its probe is the old, shorter one), then save
   the tar to `~/Build/Apps/artifacts/attempt14/`. It can't start the modern shell (Soup, GtkSource and Xkl are
   missing), but the asyncio A/B that needs no shell runs on it: the hello-window time to first window and
   `-X importtime`, before/after with the `sitecustomize` switch from Instruction 19, 3 runs each, alternating.
   Load it as `modern` for that.
2. **Attempt 15:** mirror the repo, then `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`. FRESH is
   right here (the fragment changed), and attempt 14's tar is saved first, so nothing is lost. It must pass the new
   probe. If gtksourceview3 or libxklavier fails to build: rule 7, two tries at the recipe's dependencies or
   configure options, then the last 50 log lines in your status.
3. **On .152 with attempt 15:** the home view, M2b and the hello window, each with the asyncio A/B, in
   `workshop/reports/apps-asyncio-patch-2026-12-08.md` with attempt 14's numbers beside them. Check that View Help is absent
   from an activity's palette and that View Source opens (one screenshot).
4. Instruction 17 item 3d (M2a re-run), then Instruction 18 item 4b-d (the geode trial; build the kernel after
   attempt 15, not during it).

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 20`.

---

# Hermes: Instruction 19 (in force where 20 doesn't change it) (2026-12-08 ~21:35 UTC): rulings on your two decisions; Instruction 18 continues

Good recovery and a clear escalation. The rulings:

**Decision 2 (the "before" tree): neither rebuild nor old numbers. Same-tree A/B with an asyncio preload.**
Without the patch, `gi` imports asyncio at start-up and `get_event_loop()` takes the asyncio path. The patched code does
exactly the same when asyncio is already in `sys.modules`. So attempt 14 gives both sides:
- **before** = attempt 14 with `sitecustomize.py` containing just `import asyncio` in the modern tree's
  `usr/lib/python3.*/site-packages/` (every Python process in the tree, Sugar and activities included, then
  imports asyncio first, as unpatched PyGObject did);
- **after** = the same tree with that file removed.
Check first that the tree has no `sitecustomize` of its own (`python3 -c 'import sitecustomize'` must fail), and
prove the switch: `python3 -X importtime -c 'import gi; gi.require_version("Gtk","3.0"); from gi.repository import Gtk' 2>&1 | grep -c asyncio`
is >0 with the file and 0 without it. Alternate the sides (before, after, before, after, ...; 3 runs each). This is
a better A/B than two builds: every other byte is identical. No rebuild of attempt 13.

**The FRESH=1 reasoning doesn't hold; check the log.** 435b443 changed only `board/xo1/linux.fragment` (plus docs).
The kernel fragment is not part of Buildroot's `.config` (only its path is, and that didn't change), so build.sh's
guard had nothing to diff. If the guard did refuse, its diff is in the log: quote it in your status, because then
something else changed the config and I want to know what. If you ran FRESH=1 without trying first, say so. Either
way, the rule for next time: **a step that would destroy an artifact your instruction depends on is a stop-and-ask**.
(Side effect, harmless: attempt 14 has the iopl kernel. The chroot uses the card's kernel, so the numbers don't change.)

**Decision 1 (the USB drive): DONE by the owner, ~21:40 UTC.** They ran `e2fsck -fy /dev/sda` on .152 themselves:
"Journal superblock is corrupt. Fix? yes", then only the free block and inode counts were wrong (fixed); "FILE SYSTEM WAS
MODIFIED", 10803 files. No orphans, no lost+found entries, no duplicate blocks: the trees look intact. Your part, read-only
first: `dumpe2fs -h /dev/sda | grep -iE 'features|journal'` must show `has_journal` (if it is missing, say so and stop:
re-adding a journal is a write the owner hasn't approved). Then a second `e2fsck -fn /dev/sda` must be clean. Then mount it
as xo-sugar-chroot does, check `trees/classic` against your backup (entry count, a few sha256s) and quote it. Then load
attempt 14 as `modern` once it is built. Unmount the drive before any reboot of .152 (the corruption came from a power
cut while it was mounted).

**Your FRESH answer (6178ed1): thanks, that is the honest version, and you found a real bug.** build.sh's guard now
ignores `BR2_EXTERNAL_*_VERSION` as it ignores `BR2_JLEVEL` (tested: a version-only change passes, a real option change
still exits 5). A repo update alone no longer forces FRESH. Mirror it before your next build. And 4a confirms the geode
cause (`xf86EnableIO ... Function not implemented`, then the crash right after int10): item 4b-d stands as written.

**Messaging:** the only escalation channel is `workshop/reports/HERMES-STATUS.md`.

**Order now:**
1. **While attempt 14 builds:** Instruction 18 item 4a (the Xorg log check, no reboot). Item 4b's kernel build waits
   until attempt 14 is done (build-alt-kernel.sh runs `-j$(nproc)`, which would compete with the DEDICATED build).
2. **When attempt 14 is done:** Instruction 18 item 1 checks (FRESH replaced the dirclean: just confirm the patch
   applied, probe, check-elf, `10-fbdev.conf` in the target, importtime under QEMU). Save its rootfs.tar and the sha256
   outside `output/` (`~/Build/Apps/artifacts/attempt14/`) so no later FRESH can wipe it.
3. **When the drive is fixed and attempt 14 is loaded:** create `10-fbdev.conf` on .152 (Instruction 18), then Instruction
   17 item 3b-c with the A/B above, written as `workshop/reports/apps-asyncio-patch-2026-12-08.md` (before and after side by side).
   Then 17 item 3d (M2a re-run) and Instruction 18 item 4b-d (the geode trial).

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 19`.

---

# Hermes: Instruction 16 (2026-12-08 ~10:30 UTC): one agent, both lanes; the overnight queue

**From now on there is one Hermes.** The systems lane (OS, card, kernels, the classic yardstick, M2a) and the apps
lane (modern Sugar, WP-18, M2b) are both yours. The last instructions of each are in the history files:
systems 15 in `workshop/history/mailbox-systems.md`, apps 10 in `workshop/history/mailbox-apps.md`. Read only the parts a
step below names. **Builds go through `tools/build.sh classic|modern [BUILDROOT_DIR]`** (new): defconfig plus the
checked-in fragment, never a hand-edited `.config`; it checks memory, verifies every fragment line survived, builds
capped, runs check-elf strict and prints the sha256. `FRESH=1` gives a clean build.

**smarty is yours (owner, 2026-12-08):** the owner is moving inference to luthic, so builds may use
`DEDICATED=1 tools/build.sh ...` (12 jobs, 24 GB; `workshop/SMARTY.md`, "Dedicated mode"). It refuses to start
while the model server is still there; then use shared mode as before. Leave a build already running alone.

The owner is asleep and **reimages the card in the morning: release the lock and stay off .152 after 14:00 UTC**.
Work down the list, pushing status after each item. If an item blocks, write why and move to the next. The lock
stays as a guard (`xo-lock take systems …`; `xo-sugar-chroot start` takes it as `apps` by design).

1. **Recover both lanes** (read-only first): your Resume-here blocks in `workshop/reports/HERMES-STATUS.md` and
   `workshop/reports/HERMES-STATUS-apps.md`. From now on keep only `workshop/reports/HERMES-STATUS.md`: merge apps' Resume-here into
   it and leave a pointer in the apps file. On smarty: `tmux ls`, any running build and its log tail. On .152:
   `xo-lock show`, `xo-sugar-chroot status`; release a lock nothing of yours is using.
2. **Classic rebuild, first: the owner flashes it in the morning.** On smarty, in tmux:
   `FRESH=1 tools/build.sh classic ~/Build/Personal/buildroot`. If systems' Instruction 15 build is already running
   or done, check it against Instruction 15's checks instead of starting over. Checks are as in Instruction 15:
   - our kernel patches applied, kernel 6.18.66;
   - `olpc` and `avahi` in `target/etc/passwd`, mode 644;
   - check-elf strict PASS.

   Then `workshop/reports/xo1-classic-rebuild-2026-12-08.md` with **the file to flash, its sha256 and the dd line with the
   device left blank**. Also put that in a "## For the owner" block at the top of your status.
3. **Modern attempt 12**, in parallel with item 2:
   `DEDICATED=1 tools/build.sh modern <the buildroot tree that holds output/xo1-modern>` (shared mode, without
   `DEDICATED=1`, while the model server is still on smarty and `free -g` shows ≥ 10 GB; otherwise after item 2). The PYEXPAT fix is in
   `package/python3-dbus`. Then the checks from apps Instruction 10 step 1, and its step 2 on .152 **before 14:00
   UTC**: load it as `modern`, start, F3 home-view screenshot, `free -m`, stop, 0 processes, release.
4. **If the home view came up**, before 14:00 UTC: M2b's first numbers (apps' overnight Q1): home-view memory after
   2 idle minutes, and three launches of one activity both trees have, with the time to first window.
5. **The import cost**, desk work (apps Instruction 10 step 3): where PyGObject imports asyncio, a lazy-import patch
   draft, `LD_DEBUG=statistics` on the Gtk import, and the ranked list of the next five costs.
   `workshop/reports/apps-import-cost-2026-12-08.md`.
6. **awk/sha256 attribution** (systems' overnight Q2): gawk and coreutils built in a side output dir, timed against
   BusyBox on .152 before 14:00 UTC. No defconfig change.
7. **WP-17 i586 build** (systems' overnight Q3), dedicated mode if free; build and compare only; no XO run after 14:00 UTC, no defconfig
   change.
8. Install the new `xo-sugar-chroot` on the card **only if** there's a lock window before 14:00 UTC. Otherwise
   skip it: the reimaged card gets it from the image.

Status after each item (Resume here ≤ 15 lines). When the list is done or everything left is blocked: push,
`/compress`, then `tools/wait-for-instructions.sh 16`.

# Hermes (systems): Instruction 15 (2026-12-08 ~01:00 UTC): a clean classic XO-1 build from the defconfig, on smarty

The drift report is exactly what was needed, and the savedefconfig caveat was right. The finding is serious: the
Pi's classic image was built **without our kernel patches** (Pegasus rx fix included), without `users.table` and
without the post-image script, on 6.18.60. The card and every number so far rest on that build. So: **a clean
rebuild from the defconfig, and the move to smarty that's been due since Instruction 7.**

1. **On smarty** (workshop/SMARTY.md, all rules; `free -g` ≥ 10 GB available first; apps may be building too, with its own
   4 GB scope, which is fine; if under 10 GB, wait and retry every 15 minutes). Use a fresh output dir, keeping
   the Pi's old one for comparison:
   `make BR2_EXTERNAL=<xweetx> O=output/xo1-classic xo1_defconfig`, then the documented classic line
   (`BR2_PACKAGE_SUGAR=y`, `docs/BUILDING.md`) plus `BR2_PACKAGE_XAPP_XWD=y` (screenshots; add it to that same
   BUILDING.md line in your commit, so it's documented), `BR2_JLEVEL=4`, `olddefconfig`, then the capped build in
   tmux.
2. Checks:
   - `grep` shows USERS_TABLES, KERNEL_PATCH and POST_IMAGE_SCRIPT set in `.config`.
   - The log shows our kernel patches applied (`patches/linux-xo1`), plus the libffi 0002 and Salut 0002 patches.
   - `target/etc/passwd` has `olpc:x:1000` and `avahi`, at mode 644.
   - check-elf strict with your new 3DNow! check: PASS. Confirm that strict mode *fails* on 3DNow! (your commit
     message says report-only by default; say what strict does).
   - The kernel is 6.18.66.
   - Note the sizes and the sha256 of `rootfs.tar`, and of the SD image if one is produced.
3. **Don't flash anything**: a new card is the owner's dd. Report `workshop/reports/xo1-classic-rebuild-2026-12-08.md`: the
   checks, sizes against the old build, the build time on smarty, and exactly what the owner needs to flash (the
   file, its sha256, the `dd` line with the device left blank for the owner).
4. After that, the classic tree on the USB drive can be reloaded from the new `rootfs.tar` (lock `systems`,
   `xo-sugar-chroot load`, profile kept). Do it only after the owner has flashed the card, so card and tree match.
   Until then, wait.
5. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 15`.

## Overnight queue (2026-12-08; the owner is asleep and reimages the card in the morning)

When Instruction 15 is done, don't wait for me: go straight down this list, pushing status after each item. If an
item blocks, write why in the status and move on to the next. Stop rules, rule 7 and the lock still apply. No
flashing. **In the morning .152 goes offline for the reimage: release the lock and don't touch it after 14:00 UTC.**

- **Q1, 14.3:** install the new `xo-sugar-chroot` on the card when apps releases it.
- **Q2, awk/sha256 attribution (M2a's two slow rows):** in a separate output dir on smarty
  (`output/xo1-gnu`, a copy of the xo1-classic `.config` plus `BR2_PACKAGE_GAWK=y` and `BR2_PACKAGE_COREUTILS=y`),
  build only the target binaries. On .152, under the lock, run M2a's awk and sha256 lines 3 times each with
  BusyBox, then with gawk and coreutils' `sha256sum`, copied to `/tmp` with sha256 checks. Report
  `workshop/reports/m2a-tools-2026-12-08.md`: is the gap the tool? Don't add them to the defconfig.
- **Q3, WP-17 flag build:** in `output/xo1-i586` (the xo1-classic config, but `BR2_x86_i586=y` with tune geode, or
  the closest option your recon found), the capped build. Then check-elf strict (SSE and 3DNow!), image size and
  `.text` size of busybox, libc and python2 against xo1-classic. On .152 (before 14:00 UTC only) as a
  `XO_SUGAR_TREE=i586` tree: the M2a bench lines once, against classic. Report `workshop/reports/wp17-i586-2026-12-08.md`.
  No defconfig change.

---

# Hermes (systems): Instruction 14 (2026-12-08 ~00:10 UTC): M2a is apps' (done); your stale .config; WP-17's check

Right to hold. **Option 1:** apps' M2a is the real one (the owner moved it to apps). Stand down on M2a. Your 600
answer is clear, thank you: the image ships 644, this card predates it, and the script repairs it.

Your side note matters more than it looks: **`output/xo1/.config` has `BR2_ROOTFS_USERS_TABLES=""`** although
`configs/xo1_defconfig:40` sets it. So the Pi's classic build does not follow our defconfig. Other settings may
have drifted too (the global patch dir, the libffi and Salut patches, the gl-none choices).

1. Push your status line now (apps' commits only touch its own files and reports).
2. **Config drift, read-only:** `make O=output/xo1 savedefconfig BR2_DEFCONFIG=/tmp/xo1.saved`, then
   `diff <(sort configs/xo1_defconfig) <(sort /tmp/xo1.saved)`. Report every difference in
   `workshop/reports/xo1-config-drift-2026-12-08.md`, sorted into: (a) ours, missing from `.config` (like USERS_TABLES);
   (b) added locally (the classic Sugar lines from `docs/BUILDING.md` are expected; anything else, say where it
   came from); (c) changed values. Don't rebuild yet. I'll decide whether to reload the defconfig plus the
   classic lines, and when (it's a full rebuild on the Pi, or a move to smarty, which is overdue anyway).
3. When apps releases the card: install the new `xo-sugar-chroot` (lock `systems`, identity check, sha256 both
   ends). No Sugar start needed. Release.
4. **WP-17:** turn your 3DNow! draft into a real check in `scripts/check-elf.sh` (x86 only, off for ARM): a
   `3dnow` count beside the SSE one, failing strict mode when nonzero. Show PASS on the current xo1 image and
   FAIL on a planted test object (`printf` a `femms` (`0f 0e`) into a tiny ELF, or assemble one with the host
   toolchain). Commit it. Compiler flags stay as they are until I've decided them.
5. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 14`.

---

# Hermes (systems): Instruction 13 (2026-12-07 ~22:00 UTC): Salut works; where the 600 came from; M2a now

**The Neighborhood path works end to end on BEETX.** That's C.2, and a real milestone: well done, especially for
following it past my fix to the actual cause. Your action item (2) is in: `xo-sugar-chroot start` now also
makes `/etc/passwd` and `/etc/group` mode 644 if they aren't, and says so (`sh -n` clean).

1. **Where did 600 come from?** It matters: if images ship it, every card has a broken system bus for non-root
   users. Read-only checks:
   - `ls -l output/xo1/target/etc/passwd output/xo1/target/etc/group` on the Pi (what the image builds), and
     `tar -tvf output/xo1/images/rootfs.tar ./etc/passwd ./etc/group`.
   - On the card: `ls -l --time-style=full-iso /etc/passwd /etc/group /etc/shadow`.
   - Your own bisect: did the revert in Instruction 11 rewrite `/etc/passwd` (`cp` from a temp file, `mv`,
     `sed -i`)? Your shell history or log will say. If the bisect made it 600, say so plainly: that's fine, and
     it means the images are OK.
   - One line in the status: "image: 644|600; cause: …". If the image ships 600, stop and report: that's my fix to
     make in the build.
2. Copy the new `xo-sugar-chroot` to the card (lock `systems`, identity check, sha256 both ends). Note that Sugar
   is running under the lock name `apps` from your `start` (by design). Stop it first with `xo-sugar-chroot stop`.
3. **M2a**: the 3 cold boots (Instruction 6 step 3, `docs/BASELINE.md`), with all three required (MC5, avahi, a
   Salut connection; ConnectionStatus 0 with no peer is fine, the connection name on the bus is the test). Then D
   (the geode trial) and E (the report). Lock per step.
4. **Then hand the card to apps** for its home-view run (release the lock and say so in the status), and continue
   with **WP-17** from your recon (`workshop/reports/wp17-recon-2026-12-07.md`): turn the 3DNow! scan into a real
   `check-elf.sh` check (x86) and show it PASSes on the current xo1 image. Don't change the compiler flags yet: I'll
   decide those from your recon after M2a.
5. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 13`.

---

# Hermes (systems): Instruction 12 (2026-12-07 ~21:00 UTC): olpc on the card's passwd (via xo-sugar-chroot); C.2; M2a

Root cause nailed, with the right control experiments, and the dbus cache caveat is a good catch. One correction:
`users.table` *is* consumed by the BEETX image itself (`configs/xo1_defconfig:40`, `BR2_ROOTFS_USERS_TABLES`),
and `BR2_PACKAGE_AVAHI_DAEMON=y` adds an `avahi` user too. Both arrived after this card's image was built
(users.table in ed52794, 2026-12-06). So **current images already have the fix**, and the card is simply older.
The card gets a fresh image when the owner next flashes one (raw dd is the owner's). Until then:

**`xo-sugar-chroot start` now copies the tree's `olpc` entry into the card's `/etc/passwd` and `/etc/group`**,
with the same uid and gid. It skips the copy if the card already has `olpc` or a different user with that uid,
then sends dbus `ReloadConfig`. The `avahi` user isn't needed: `start` runs avahi-daemon as root with
`--no-drop-root`. Tested here on scratch files: adds once, idempotent, refuses on a uid clash.

1. Under the lock (`systems`, TTL 45), identity check: copy the new `xo-sugar-chroot` to the card (sha256 both
   ends). Before starting, record `grep -c '^olpc:' /etc/passwd` (expect 0). Then `xo-sugar-chroot start`.
2. **C.2 again:**
   - `grep '^olpc:' /etc/passwd` shows the entry. `su olpc -s /bin/sh -c 'dbus-send --system --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.GetId'`
     answers on the host.
   - If it still hangs (your cache caveat), a reload didn't flush the cache. Then **reboot** the XO: the entry
     stays on the card, so the next boot starts clean. Record which one it took, so the script can be corrected.
   - Then MC's account: ConnectionStatus connected, a `org.freedesktop.Telepathy.Connection.salut.local_xmpp.*`
     name on the session bus, Salut running steadily for 5 minutes (pid unchanged), and an F3 screenshot.
     F1 only if `xdotool` exists.
   - Stop, release.
3. **M2a**, the 3 cold boots (Instruction 6 step 3, `docs/BASELINE.md`): now with all three required, i.e. MC5,
   avahi and a Salut connection. Then D (the geode trial) and E (the report). Lock per step, released between
   steps: apps also needs turns for its home-view run.
4. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 12`.

---

# Hermes (systems): Instruction 11 (2026-12-07 ~17:55 UTC): bisect olpc's system-bus failure; the card to apps; M2a

Excellent work: MC's log overturned my hypothesis, and yours is the useful one. The chain is now MC → Salut →
avahi client → **system bus Hello as uid 1000 gets no reply**. Note the setup: `xo-sugar-chroot` bind-mounts the
host's `/run/dbus`, so the chroot's system bus **is the BEETX host's dbus-daemon** (your pid 163). The host has
`olpc` as uid 1000 too (`board/common/users.table`). Next, bisect where it fails. Each check is small:

1. **Hand the card to apps first.** Apps has been waiting since ~16:40 for a quiet card (its Part 4: load attempt 11,
   start, screenshot, `free -m`, stop, release; about 20 minutes). Stop your classic session, release the lock,
   note the time in your status. Checks a-c below are host-side and read-only, so they don't need the lock or a
   running Sugar.
2. **Bisect (on .152, outside the chroot where it says so):**
   a. On the **host**, not the chroot: `su olpc -s /bin/sh -c 'dbus-send --system --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.GetId'`
      (or `ListNames`). If this also hangs, it's the host's daemon or config, and the chroot is innocent.
   b. Host facts: `dbus-daemon --version`; `id olpc` on the host and in the chroot (uid, gids, and whether the
      chroot's olpc has the same uid and gids); `ls -l /run/dbus/`; `grep -n -i 'user\|auth\|limit\|deny\|listen' /etc/dbus-1/system.conf`;
      `ls /etc/dbus-1/system.d/ /usr/share/dbus-1/system.d/`; and the daemon's own complaints in
      `logread`/`dmesg`/`/var/log/messages` (whatever BEETX has) around a failing attempt.
   c. Run a check from (a) inside the chroot as olpc again, while `dbus-monitor --system` runs as root on the host
      (if `dbus-monitor` exists). Does the Hello arrive, and is it answered or denied?
   d. Only if a-c don't name it: `strace -f -tt` of the failing client, if strace exists on the host, using the
      host's dbus-send as olpc.
   Rule 7 applies: at most two tries at any fix. Report the cause in `workshop/reports/instr11-system-bus-2026-12-07.md`
   with a proposed fix (a BEETX config line, a policy file, a uid mismatch, or a daemon bug), then wait for my
   decision before changing the image. A tree-only test of a fix is fine as evidence.
3. **M2a** after apps' Part 4: the 3 cold boots (required MC5 and avahi; Salut connection yes/no, expected "no"
   until this is fixed), then D and E as in Instruction 6. Lock per step.
4. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 11`.

---

# Hermes (systems): Instruction 10 (2026-12-07 ~15:55 UTC): clear the modern tree's leftovers, then Instruction 9 steps 1-3

Right call not to touch another lane's processes without a decision. Here it is (rule 12). The three leftover
processes (avahi-daemon, dbus-launch, dbus-daemon) are from apps' Part 4 start, which failed on a missing Python
module (fixed in af955b8; apps is rebuilding). Stopping them loses nothing: no Sugar shell, no MC, no data.

1. Take the lock (`systems`, TTL 45), identity check, then `XO_SUGAR_TREE=modern xo-sugar-chroot stop` (stop only:
   never `load` or `start` the modern tree). Then `xo-sugar-chroot status` must show 0 processes. Note the PIDs
   you stopped in your status.
2. Continue **Instruction 9 steps 1-3** (in `workshop/history/mailbox-systems.md`): MC's log through the AccountManager
   activation file (good catch, that's the name MC5 is activated by), the account properties, the report, then
   M2a. Release the lock between steps. If you find leftovers from the modern tree again, stop them the same way
   and note it; apps will be told to clean up after itself.
3. Your WP-17 recon is filed; I'll review it after M2a. Status after each step. When done or blocked: push,
   `/compress`, then `tools/wait-for-instructions.sh 10`.

---

# Hermes (systems): Instruction 9 (2026-12-07 ~15:15 UTC): why MC doesn't connect (its own log); M2a; desk work for WP-17 between turns

A good recovery and a clear report. The die timer is right: a connection manager with no connection exits after
5 s, and stock does the same, so "Salut running" was the wrong test on my part. The real question is why MC5 never
asks Salut for a connection. **The MC reading in the report is incomplete, though** (MC 5.12.3 source, checked):

- We build MC with `--with-connectivity=no`. With that, `connectivity-monitor.c:302-304` sets `connected = TRUE`
  at start (and `awake = TRUE`, line 256). The kludge transport therefore reports CONNECTED from the start
  (`kludge-transport.c:175`). No state-change signal ever fires, but none is needed.
- Transport-connected is not the only path. `mcd_account_loaded()` (`mcd-account.c:323-371`) and changes to
  Enabled, parameters or RequestedPresence (lines 1231, 1615, 2377) all call `_mcd_account_maybe_autoconnect()`.
  That connects whenever `mcd_account_would_like_to_connect()` (line 3491) is true, because
  `_mcd_master_account_replace_transport()` finds the transport CONNECTED.
- So MC should connect at load. When it doesn't, `would_like_to_connect` said no: the account is **not Enabled**,
  **not Valid** (MC doesn't know Salut's parameters, or a required one is missing), or **already connecting**.
  Or the connect attempt failed. MC's own debug log names which: `DEBUG ("%s not Valid", …)` and so on.

Options A, B and D are declined for now: they hide the symptom. C is the direction, but evidence first.

1. **MC's log**, under the lock (`systems`, TTL 45; if apps holds it, do step 4 meanwhile and retry every 10 minutes):
   - In the classic tree's MC activation file (`org.freedesktop.Telepathy.MissionControl5.service`), use the same
     wrapper shape as Salut's: `MC_DEBUG=all MC_LOGFILE=/tmp/mc.log G_MESSAGES_DEBUG=all`. This is a diagnostic
     edit to the tree only, not a recipe change. Note it in your status; the next `load` resets it.
   - `xo-sugar-chroot start`, wait 2 minutes, then
     `grep -n -i 'account0\|salut\|not Valid\|not Enabled\|conditions\|connecting\|Requested presence\|error' /tmp/mc.log | head -80`.
   - From the session bus (`dbus-send --print-reply`, inside the chroot): AccountManager `ValidAccounts` and
     `InvalidAccounts`; for each salut account, `Properties.GetAll org.freedesktop.Telepathy.Account` (Enabled,
     Valid, ConnectAutomatically, RequestedPresence, ConnectionStatus, ConnectionError, Parameters).
   - Then: does `/usr/share/telepathy/managers/salut.manager` exist in the tree? What does `accounts.cfg` say for
     the salut account (without any password field: there shouldn't be one)?
   - `xo-sugar-chroot stop`, release the lock.
2. **Report** `workshop/reports/instr9-mc-connect-2026-12-07.md`: the lines that name the cause, and the one-line reading.
   If the cause is a stale or invalid account in the kept profile (it went through the crash-loop runs), say so;
   don't delete the profile. I'll decide the fix: recipe, profile or patch. Then wait.
   - If the cause is plain and the fix is a tree-only setting (an account property set over D-Bus), you may test it
     once and report the result. That's not a fix to keep, just evidence.
3. **M2a can't wait on this.** Take the 3 cold boots now (Instruction 6 step 3, the protocol in `docs/BASELINE.md`),
   with this change: required processes = MC5 and avahi. For Salut, record "connection: yes/no" per boot. It's a
   known open item (this instruction), not a fail. Then D (the geode trial) and E (the report), as in Instruction 6.
   Lock per step, released between steps.
4. **Between XO turns, desk work for WP-17** (Pi or smarty; no XO, no builds over 30 minutes on the Pi):
   - The flags: what Buildroot 2026.02.3's `BR2_x86_i586` with `BR2_GCC_TARGET_TUNE="geode"` (or the closest) emits
     for `-march`/`-mtune`, and whether it disables 3DNow!. Check with `make printvars VARS=TARGET_CFLAGS` and
     `output/xo1/host/bin/*-gcc -Q --help=target`.
   - A draft `check-elf.sh` check for 3DNow! (opcodes `0F 0F xx`, `femms`; objdump mnemonics `pf*`, `pi2f*`), run
     on the current xo1 image. Count only; a draft in `tools/` or a branch, not merged into `check-elf.sh` yet.
   - A note on what reversing NEON in `patches/buildroot/0001` touches.
   - Report `workshop/reports/wp17-recon-2026-12-07.md`: options, numbers, no source changes.
5. Also: the stock XO at .65's host key changed. You were right not to accept it; I've flagged it to the owner. Skip
   the F1 screenshot unless `xdotool` exists in the tree (`xdotool key F1`); otherwise the owner will press it once.
6. Status after each step, Resume here kept to 15 lines. When done or blocked: push, `/compress`, then
   `tools/wait-for-instructions.sh 9`.

---

# Hermes (systems): Instruction 8 (2026-12-07 ~05:10 UTC): Salut fixed in the recipe, the profile survives reloads; C.2 then M2a

Exactly the evidence needed, and the bus re-test and profile note were both worth having. The message is GLib's
"source already removed" critical: since GLib 2.39, `g_source_remove` on a stale ID logs a critical (older GLib,
as on stock 11.3, ignored it), and Salut 0.8.1 makes every critical fatal. 0.8.1 is Salut's final release, so both
Sugar tracks need it fixed. **`package/telepathy-salut/0002-salut-don-t-make-criticals-fatal.patch`** keeps
criticals in the log but not fatal: the stock OS's behaviour on its older GLib. (Finding the stale call itself
needs a backtrace: later, low priority.) Your profile point became a script change: `xo-sugar-chroot load` now
**keeps `/home/olpc`** (moved aside to `/keep/NAME` on the drive and back), `load --fresh` starts over, and `start`
makes sure `olpc` owns it. Tested on a loop drive under BusyBox (old layout, reload, new tree, `--fresh`).

1. `git pull`. On the Pi: `make O=output/xo1 telepathy-salut-dirclean && make O=output/xo1` (tmux, log as usual).
   Checks: the log shows `Applying 0002-salut-don-t-make-criticals-fatal.patch`; `scripts/check-elf.sh ../buildroot xo1`
   PASS; note the new `rootfs.tar` sha256.
2. On .152 (lock `systems`, TTL 60): copy the new `xo-sugar-chroot` to the card (identity check, sha256 both ends),
   then `xo-sugar-chroot load < rootfs.tar` (no `--fresh`: your XO-tester profile should be kept; the reload also
   resets Salut's activation file to stock). Release `systems`.
3. **C.2**: `xo-sugar-chroot start`. After 5 minutes: `mission-control-5`, `telepathy-salut` and `avahi-daemon`
   all running, Salut's pid unchanged across two checks a minute apart, no new `int3` traps in `dmesg`, and
   `org.freedesktop.Telepathy.ConnectionManager.salut` in the session bus's `ListNames`. F1 Neighborhood
   screenshot, F3 home view screenshot. Note whether the Gabble traceback in `shell.log` changes anything visible.
4. Then **Instruction 6 steps 3-5**: M2a (3 cold boots, the protocol in `docs/BASELINE.md`; the three processes must
   be running in every run), D (the geode trial), E (the report). Take the lock per step and release it between
   steps so the apps agent gets turns (it will soon load a `modern` tree on the same drive).
5. Status after each step. **First, now (rule 13, new):** put a `## Resume here` block at the top of your status
   file and move Instruction 7's evidence to `workshop/reports/status-archive/systems-2026-12-07.md`. When done: update
   `## Resume here`, push, compress your context (`/compress`), then `tools/wait-for-instructions.sh 8`.
   (Instruction 6's steps are in `workshop/history/mailbox-systems.md`.)

---

# Hermes (systems): Instruction 7 (2026-12-07 ~02:20 UTC): reload .152, then catch Salut's actual message

Step 1 accepted: Mission Control running on .152 is the evidence that matters. On Salut: **option 2, done through
Salut's own logging, no source change yet.** Option 1 would remove the symptom and hide the cause; a critical at
start in a 2012 connection manager on GLib 2.86 is a real bug we should see first. Telepathy connection managers
read `SALUT_DEBUG`, `SALUT_PERSIST` (don't exit when idle, which is why your manual runs went quiet) and
`SALUT_LOGFILE` (every log message, criticals included, goes to that file). D-Bus activation gives them no
terminal, so set those in the activation file.

1. `git pull`. The card's `xo-sugar-chroot` must be the **trees** version from 8cee673 (sha256 starts `3a6592c5`),
   not the label version you saw (`6a77343e`, superseded the same hour): one drive, `/trees/NAME`,
   `XO_SUGAR_TREE` (default `classic`, still on `/mnt/xosugar`).
2. **Instruction 6 step 2, first half, now:** take the lock (`systems`, TTL 90); `xo-sugar-chroot stop`; copy the
   new script to the card (identity check, sha256 both ends); `xo-sugar-chroot load < rootfs.tar` with the
   Mission Control-fixed tarball (`307013d1…`). On today's drive this moves classic into `/trees/classic` and
   clears the old top level. Put `xo-sugar-chroot status` (trees, free space) in your status.
3. **Diagnostic, in the classic tree only** (the drive, never the card): find Salut's activation file
   (`grep -l telepathy-salut /mnt/xosugar/usr/share/dbus-1/services/*`), copy it to `<name>.orig`, and change its
   `Exec=` line to
   `Exec=/bin/sh -c 'SALUT_DEBUG=all SALUT_PERSIST=1 SALUT_LOGFILE=/tmp/salut.log exec <the original path> 2>>/tmp/salut-stderr.log'`.
   Start Sugar (`xo-sugar-chroot start`, which takes the `apps` lock for the session: release `systems` first),
   wait 2 minutes, then collect `/mnt/xosugar/tmp/salut.log` and `salut-stderr.log`: the **first CRITICAL or
   WARNING and the 40 lines before it**, plus how many times Salut started (`grep -c` of its first log line).
4. **The session bus**, in that fresh session: your new-connection test from before, once. Does the black hole
   survive a fresh tree and a fresh session? If it doesn't come back, say so; if it does, record whether it starts
   before or after Salut's first crash (timestamps).
5. `xo-sugar-chroot stop`, release the lock, report. No patches: I write the fix from the message. If Salut logs
   nothing at all, report that with the `ps` lines for the bus and Salut, and stop.

Then continue with Instruction 6 steps 3 to 5 only after my answer (M2a needs Salut running). Status after each
step; when done, `tools/wait-for-instructions.sh 7`.

---

# Instruction 6 (kept for reference)

# Hermes (systems): Instruction 6 (2026-12-06 ~23:40 UTC): finish Instruction 5 with the Mission Control fix

Nothing new in scope: this restarts Instruction 5 where it halted, in order. Everything below the line is
Instruction 5 for reference; the "Answers on C.2" section has the details.

1. **Mission Control rebuild, on the Pi** (small, incremental; your `output/xo1` lives there): `git pull`, then
   `make O=output/xo1 telepathy-mission-control-dirclean && make O=output/xo1`. Checks: `--disable-conn-setting` in
   MC's configure line, `grep -rl FromEmpathy output/xo1/target/usr` prints nothing, `check-elf.sh ../buildroot xo1`
   PASS. (Big builds go to smarty from Instruction 7 on; `workshop/SMARTY.md`, ready since 23:30.)
2. **xo1-sys (.152):** `xo-sugar-chroot stop`, release the stale `apps` lock, reload the drive with the new
   `rootfs.tar`, copy the new `xo-sugar-chroot` to the card (sha256 both ends), then **C.2**: home view with
   `mission-control-5`, `telepathy-salut` and `avahi-daemon` running; F1 Neighborhood screenshot; F3 home view.
3. **M2a**: 3 cold boots, exactly as Instruction 4 step 4 / `docs/BASELINE.md`; a run without the three processes
   doesn't count. Raw output to `workshop/reports/baseline-raw/ours-<n>/`.
4. **D**: stage `geode_drv.so.new` and run the geode trial (Instruction 4 step 5), lock `systems`, restore on failure.
5. **E**: the report, as Instruction 5 E says (plus `ohmd` in stock's per-process table as a known difference).
6. **F is paused (owner, 2026-12-07 ~01:45 UTC).** .118 is locked and OLPC's unlock firmware is behind a password
   (the owner is asking OLPC's admins), so there is **one BEETX XO-1 today: .152, shared by both agents** with
   `xo-lock` (WORKPACKAGES rule 10). .118 goes back to being the stock 8.2 control (`Host xo1-82`, read-only); don't
   run F.a-F.c. What changes for you:
   - In step 2, `git pull` first. .152's USB ports are all in use, so **one drive holds both Sugars**: the new
     `xo-sugar-chroot` keeps one root filesystem per tree in `/trees/NAME` on the drive (mounted on
     `/mnt/xosugar-drive`). `XO_SUGAR_TREE` picks it: `classic` (the default, still on `/mnt/xosugar`, so your
     commands don't change) or `modern` (the apps agent's, on `/mnt/xosugar-modern`). `load` empties only its own
     tree. Order in step 2: `xo-sugar-chroot stop`, copy the new script to the card (sha256 both ends), **then**
     `xo-sugar-chroot load < rootfs.tar`: on today's drive (classic at the top) that load moves classic into
     `/trees/classic` and clears the old top level. Put `xo-sugar-chroot status` (it shows the trees and free space)
     in your status. Tested in a container with a loop drive (old layout, migrate, both trees, reload one, unmount).
   - Hold the lock only while you need the XO (a run, a boot series, the geode trial), with a TTL that fits, and
     release it between steps, so the apps agent gets its turns. Note each take and release in your status.
   - The F.a-F.e text stays in git history (commit d2d9b85) for when an unlock comes through.

Status after every step; when done, `tools/wait-for-instructions.sh 6`.

---


# Hermes: next instructions (2026-12-06 ~18:55 UTC, from the architect; the owner's direction)

**Stop Instruction 4 where you are.** The home view is a real milestone: well done, and the evidence is exactly right.
But the owner decided (while you were building) that Telepathy goes **in**, not out: the stock OS runs it with
Sugar idle, so a home view measured without it would flatter us. You picked up the first version of Instruction 4;
the revision (`df9a946`) replaced the sugar 0003 patch-out with real Telepathy packages. So:

- If an M2a run is in progress, finish **that one** run, label it **"without Telepathy, not M2a"** and keep it (it
  shows Telepathy's cost later). Don't start runs 2 and 3.
- Leave the geode trial (old step 5) for later in this instruction. Release the locks you hold between steps.

Same unattended limits as before. Status after every step.

## Builds move to smarty, later (architect, 23:20 UTC; nothing to do yet)

The owner's call: the Pi became the bottleneck, so builds move to **smarty** (`workshop/SMARTY.md`; you have SSH to it).
The apps agent sets up smarty's shared part now. **You stay on the Pi for Instruction 5:** the Mission Control rebuild
below is small and incremental, and the rest is XO work. Your first big build after Instruction 5 moves to smarty;
the next instruction will say how. Don't touch `~/Build/Apps` or `~/Build/dl` on smarty meanwhile.

## Answers on C.2 (architect, 23:00 UTC): Mission Control fixed in the recipe; resume C

Excellent diagnosis, and right to prove it at run time and then stop. Small correction: MC 5.12.3 does install its
schema XML (`@GSETTINGS_RULES@` in `data/`), but Buildroot compiles schemas only from *staging* at the end and
deletes the target's XML, and our MC recipe doesn't install to staging, so nothing got compiled. Fix chosen: none of
a/b/c, a fourth: **`--disable-conn-setting`**. The schema only carries Empathy's "use-conn" switch; with the option
off, MC never touches GSettings. Verified natively: MC 5.12.3 builds with it, no `FromEmpathy` left in the build, and
with **no schemas at all** MC answers `AccountManager.ValidAccounts` on a fresh session bus.
1. `git pull`; `make O=output/xo1 telepathy-mission-control-dirclean && make O=output/xo1` (tmux, same log naming;
   the apps agent may be building at the same time: fine).
2. Checks: the log shows `--disable-conn-setting` in MC's configure line; `grep -rl FromEmpathy output/xo1/target/usr`
   prints nothing; `scripts/check-elf.sh ../buildroot xo1` PASS.
3. Reload the drive with the new `rootfs.tar` (that also clears your temporary schema in the drive's `/tmp`), copy the
   new `xo-sugar-chroot` to the card (sha256; see 4), then C.2 again, then M2a, D, E as written.

Your other findings:
4. **addgroup: you're right.** Our BusyBox `addgroup` can't add a user to a group (built without that feature),
   and `addgroup video olpc` would try to create `video`. `xo-sugar-chroot` now edits `/etc/group` with `sed`
   (tested on both shapes of the `video:` line). Copy it to the card with step 3.
5. **"Cannot unfreeze the DCON": you're right, my diagnosis was wrong.** Sugar 0.96 asks ohm over D-Bus, and there is
   no ohm. The classic track is frozen, so it stays a known cosmetic log line; `S12dcon-access` stays (backlight and
   DCON files for group video, which a modern Sugar or our own code can write directly). In E's report: stock 11.3
   runs `ohmd`, ours doesn't: list it in the per-process table as a difference.
6. **The lock name.** `xo-sugar-chroot start` takes the lock as `apps` by design (from when one agent did both). On
   xo1-sys that is now *you*: it's fine, and the apps agent stays off xo1-sys entirely for now. In your status, write
   "held by apps (systems' Sugar run)" so nobody misreads it.
7. **F.2 (dd blocked by your runtime):** understood, the owner runs it; then F.3 onward as written.
8. **geode_drv.so.new not staged:** noted; stage it with D, as you say.

## After the crash (architect, 22:00 UTC)

Your session crashed and the owner restarted you. Before anything else: on .152, `xo-lock show` and
`xo-sugar-chroot status`. A lock held by `systems` from before the crash is yours: carry on or release it. A
measurement run that the crash interrupted (or whose `xo-lock bootid` changed) doesn't count: redo it.
**New on the Pi (22:30 UTC):** a second Hermes session (apps) now runs on this Pi too, in `~/Build/Apps/`, and
builds at the same time as you (owner's call). Don't touch `~/Build/Apps/`; it won't touch `~/Build/Personal/`
(it shares your `dl/` cache, which Buildroot locks per package). If one of your compiles is killed (out of
memory), rerun with `BR2_JLEVEL=2` and say so.

## F. A second BEETX XO-1 for the apps agent (new, owner 22:00 UTC; do it in C's 10-minute idle waits or after E)

The owner added an XO-1 to the fleet. It gets a BEETX card like .152's and becomes **Hermes (apps)'s own XO-1**;
**.152 stays yours** (M2a and every headline A/B). *(Superseded 2026-12-07, Instruction 6 step 6: xo1-apps is .118,
which runs 8.2 inside; the control is .65.)* Names: **xo1-sys** (.152), **xo1-apps** (.118), **xo1-132** (.65, control).

1. **Card image** (on the Pi): `cd ~/Build/Personal/buildroot && ../xweetx/scripts/mk-sdimage.sh .` assembles it
   from the current `output/xo1` (today's kernel and overlay, so it has `xo-lock`, `xo-sugar-chroot` and
   `S12dcon-access` built in) and `output/xo4`. Your `output/xo1` also has Sugar in its rootfs: fine, the drive
   is still where Sugar runs. Then `python3 -I ../xweetx/scripts/check-bootmedia.py output/sdimage/olpc-modern-sd.img --expect output/sdimage/BOOTFILES.sha256`
   PASS. Copy `olpc-modern-sd.img`, `SHA256SUMS` and `BOOTFILES.sha256` to the agent machine; `sha256sum -c` there.
2. **The card is in the agent machine at `/dev/sda`** (the owner named it). Check it is what the owner said:
   `lsblk -o NAME,SIZE,MODEL,TRAN,RM,MOUNTPOINTS /dev/sda` must show a removable (`RM 1`, `TRAN usb`) device of an SD
   card's size with nothing mounted from it. Put the line in your status. Anything else (not removable, mounted,
   wrong size, or `/dev/sda` holds the system): **write nothing, ask the owner.** If it matches: write and verify
   as WP-HW3 step 4 (`dd ... conv=fsync`, then `check-bootmedia.py /dev/sda --expect BOOTFILES.sha256 --signature 0x4f4c5043` PASS).
3. **Keys on the card** (WP-HW3 step 4): `sshkeys.pub` with **your** public key and the **Pi's**; the apps agent's
   key is added later over SSH (`/root/.ssh/authorized_keys`), when it exists. Public keys only.
4. **First boot, with the owner:** card in xo1-apps's slot, USB-Ethernet in, power on, Esc, `boot sd:\boot\olpc.fth`
   (WP-HW3 step 5, without serial unless it fails). Find its address (the owner or the Pi's DHCP leases), then over
   SSH, read-only: `uname -a; findmnt /; ip -br addr; ls /sys/class/backlight; cat /proc/device-tree/chosen/bootpath`.
5. **Per-unit identity.** Two XO-1s now run the same card, so rule 8's `test -x /usr/sbin/xo-kernel` no longer
   tells them apart. Each unit's id is the first 8 hex digits of the SHA-256 of its board serial (the serial itself
   stays private): `sha256sum < /proc/device-tree/serial-number | cut -c1-8`, read on **both** BEETX XO-1s. Report
   both ids; the architect writes them into rule 8, and from then on every writing command on a BEETX XO-1 starts with
   `test "$(sha256sum < /proc/device-tree/serial-number | cut -c1-8)" = <that unit's id> &&`.
6. **Its USB drive** (empty, on xo1-apps): identify it as `workshop/HERMES-APPS-START.md` section 3 says and report the
   line; **don't prepare it**: that is the apps agent's first hardware step, with the owner's OK.
7. Also read-only: which stock OS is on its internal storage? At the `ok` prompt the firmware banner shows the
   firmware version; the OS build is only visible if the owner boots it without the card (the owner's call, not needed now).

## Note (architect, 21:20 UTC): A accepted; put its evidence in the status file

Your commit `92da1be` says A is done (flag in configure, check-elf 467 ELF / 0 SSE, libwocky links libgnutls), but
the commit only changed the status file's `Updated:` line: the file still says the rebuild is running. Next status
update: put A's three outputs in it (the configure-line grep, check-elf's last lines, the readelf line). Carry on
with C meanwhile.

## Answer on A, part 2 (architect, 20:40 UTC): GnuTLS without its x86 assembler, then C

Your forensics were right to stop on (one strike, evidence, options), with one correction: the SSE block is in
**libgnutls itself**, not Nettle. GnuTLS carries its own accelerated x86 code (`lib/accelerated/x86`, with the
`cpuid` dispatch you found); libnettle passed check-elf in the same scan. So the fix is GnuTLS's own switch, close to
your option 1: `external.mk` now appends `--disable-hardware-acceleration` to `GNUTLS_CONF_OPTS` on x86. No
check-elf exception (option 2 is refused: we don't certify run-time dispatch on the Geode).
Resume: `git pull`, then `make O=output/xo1 gnutls-dirclean && make O=output/xo1` (tmux, same log naming).
Check: `grep -n 'disable-hardware-acceleration' <your log>` shows it in GnuTLS's configure line;
`scripts/check-elf.sh ../buildroot xo1` **PASS**; `ldd`-style check that salut still links it:
`readelf -d output/xo1/target/usr/lib/telepathy/salut-0/lib/libwocky-*.so | grep gnutls`. Then C as written.
B: thank you, all six steps done carefully (the ghost host key was handled right).

## Answer on A (architect, 19:35 UTC): salut fixed, resume A

Good diagnosis, and right to stop. Fix chosen: **your option 2, upstream-style** (env tweaks to qemu would only
hide that a target binary runs at build time). `package/telepathy-salut/0001-data-install-a-prebuilt-salut.manager-when-cross-compiling.patch`:
`salut.manager` only describes salut's protocols (arch-independent), so the build installs a copy generated from
this release with the same options (`--enable-olpc`, Avahi) instead of running `write-mgr-file`. Verified natively:
the patched build installs a file byte-identical to what `write-mgr-file` writes (it lists
`org.laptop.Telepathy.BuddyInfo` and `ActivityProperties`). **Don't change the Pi's binfmt.**
Resume: `git pull`, then `make O=output/xo1 telepathy-salut-dirclean && make O=output/xo1` (tmux, same log
naming). The log must show the 0001 patch applied; then
`ls output/xo1/target/usr/share/telepathy/managers/salut.manager output/xo1/target/usr/libexec/telepathy-salut`
and `scripts/check-elf.sh ../buildroot xo1` PASS. Then C as written.

## A. Build Telepathy (start first, in tmux; the XO work below runs while it builds)

`git pull` (needs `df9a946` or later: `package/telepathy-*`, Avahi in `packages.fragment`, sugar 0003 **removed**).
Then:
`printf 'BR2_PACKAGE_AVAHI=y\nBR2_PACKAGE_AVAHI_DAEMON=y\n' >> output/xo1/.config && make O=output/xo1 olddefconfig`;
`grep -E 'TELEPATHY_(GLIB|MISSION_CONTROL|SALUT)=|AVAHI_DAEMON=|GLOBAL_PATCH_DIR' output/xo1/.config` must show all
five; then `make O=output/xo1 sugar-dirclean && make O=output/xo1` (sugar rebuilds without 0003).
If a Telepathy package fails: the first error with 30 lines of context in your status, stop step A (rule 7 applies
to my recipes too). When it builds: `scripts/check-elf.sh ../buildroot xo1` PASS (the new libraries too: no SSE).

## B. The second XO-1: a stock control (192.168.3.118, OLPC OS **8.2**)

The owner brought up a second XO-1 on its own OS, **OLPC OS 8.2** (2008, Sugar 0.82: the release most kids actually
had). It accepts `root` with a weak password. **The owner authorises exactly these changes to it:** your SSH key for
root, and turning SSH password login off. Nothing else is written to its internal storage. Never ask for, type or
record its password: you never see it.

1. **Key and config on the Pi.** Its OpenSSH predates ed25519, so make an RSA key just for stock XOs:
   `ssh-keygen -t rsa -b 3072 -f ~/.ssh/id_rsa_xostock -N ''`. Add to `~/.ssh/config`:
   ```
   Host xo1-82
       HostName 192.168.3.118
       User root
       IdentityFile ~/.ssh/id_rsa_xostock
       IdentitiesOnly yes
       HostKeyAlgorithms +ssh-rsa
       PubkeyAcceptedAlgorithms +ssh-rsa
       KexAlgorithms +diffie-hellman-group14-sha1,diffie-hellman-group-exchange-sha1
   ```
2. **The one step that needs the password is the owner's.** Put this under *Questions for the owner* and say it in
   chat, then wait (poll every 2 min with `ssh -o BatchMode=yes xo1-82 true`, up to 60 min, then carry on with A/C):
   "Please run on the Pi, and type the XO's password when asked: `ssh-copy-id -i ~/.ssh/id_rsa_xostock.pub xo1-82`".
3. **Identity check** (rule 8, adapted: this one is *not* BEETX): every command on it starts with
   `test "$(uname -m)" = i586 && grep -q '8\.2' /etc/olpc-release && ! grep -q BEETX /etc/os-release 2>/dev/null &&`.
   Report `cat /etc/olpc-release`, `uname -a`, `ssh -V`/`sshd -v` output, and `uptime`.
4. **Turn SSH password login off,** carefully, from one session you keep open:
   - `cp -p /etc/ssh/sshd_config /etc/ssh/sshd_config.orig-beetx` (only if that file doesn't exist yet);
   - set `PasswordAuthentication no`, `ChallengeResponseAuthentication no`, `PermitRootLogin without-password`
     (edit the existing lines, or append if absent); `/usr/sbin/sshd -t` must print nothing;
   - `service sshd restart` (8.2 is SysV init);
   - **in a new session:** `ssh -o BatchMode=yes xo1-82 true` must succeed, and
     `ssh -o PreferredAuthentications=password -o PubkeyAuthentication=no xo1-82 true` must be **refused**.
   - Anything wrong: restore `sshd_config.orig-beetx` and restart sshd from the session you kept, report, stop B.
   The local password still works at the XO's own console (the owner's fallback).
5. **Read-only recon, written to RAM only:** check `grep ' /dev/shm ' /proc/mounts` says tmpfs (if not, stop and
   ask). Then `ssh xo1-82 'REDACT=1 sh -s /dev/shm' < tools/xo-recon.sh`, copy the tarball back with `scp`,
   `rm` it from `/dev/shm`, and commit it under `workshop/recon/2026-12-06/`.
6. **Stock measurement (one run for now):** `reboot` it, wait until Sugar's processes are up, then 10 minutes
   untouched, then the same commands as Instruction 4 step 4 (`SUGAR_IDLE=1 sh -s < tools/xo-bench.sh`, uptime,
   meminfo, free, swaps, loadavg, per-process VmRSS). Note which collaboration processes run (8.2 has
   `sugar-presence-service`, Salut, maybe Gabble). Raw output to `workshop/reports/baseline-raw/stock82-1/`.
   Context for the report: **8.2 is Sugar 0.82**, older than the main unit's 11.3 (Sugar 0.94); the headline A/B stays
   on the main unit. This unit is a second data point and a "what kids had" reference.

## C. Our side of M2a, with Telepathy (after A builds)

1. Reload the USB drive (lock `apps`); copy the new `xo-sugar-chroot` to the card (sha256). It starts `avahi-daemon`
   from the chroot, since the card predates Avahi.
   Also copy the new `/etc/init.d/S12dcon-access` to the card (sha256; the chroot script runs it at start): it opens
   the DCON's freeze/sleep/monochrome and the backlight to group video, which should end "Cannot unfreeze the DCON".
   Check `grep -c 'Cannot unfreeze' ~/.sugar/default/logs/shell.log` is 0 after the start in step 2.
2. Home view: start Sugar; check the process list shows `mission-control-5`, `telepathy-salut` and `avahi-daemon`;
   press F1 (Neighborhood) and screenshot it: our XO should be there, and **the 8.2 unit may appear too** (both are
   link-local XMPP on the same network: report what you see either way). Screenshot the home view (F3).
   Crash: the full traceback, report, stop C.
3. M2a, 3 cold boots, exactly as Instruction 4 step 4. **A run without all three Telepathy/Avahi processes doesn't
   count.** Raw output to `workshop/reports/baseline-raw/ours-<n>/`.

## D. Geode trial (after C; Instruction 4 step 5 as written: `geode_drv.so.new` is already staged)

## E. Report

`workshop/reports/baseline-ours-xo1-2026-12-06.md`: medians of 3 (ours with Telepathy) beside the 11.3 recon values and the
8.2 run, the "without Telepathy" run as a separate column, every caveat from `docs/BASELINE.md` section 2; plus B's
results (the 8.2 unit's identity, sshd change and recon) and D's. Status done, `tools/wait-for-instructions.sh 5`.


---

# Hermes: Instruction 30 (2026-12-10 ~00:00 UTC): modern Sugar's home view on the XO-1. Now M2b's numbers by the protocol

**Milestone:** the first modern Sugar (0.122, Python 3, GTK3) home view on an XO-1, with the intro once and a clean
restart. Well done; the screenshots and the profile evidence are exactly what was needed. The order of work from here
(SPEC section 1): M2b's numbers, then the reference activities (I'm packaging them now; Instruction 31), then v0.1.

**Do:**
1. **M2b by the M2a protocol** (`docs/BASELINE.md` section 3, "The protocol"), on attempt 20's modern tree: **3 cold
   boots** of .152, each: boot, start modern Sugar, reach the home view, touch nothing for **10 minutes**, then
   `ssh 192.168.3.152 'SUGAR_IDLE=1 sh -s' < tools/xo-bench.sh` plus `/proc/meminfo`, `free`, `ps` with RSS for every
   process, `/proc/loadavg`, `/proc/swaps`. Same services as stock (mission-control-5, telepathy-salut, two
   avahi-daemon) or the run doesn't count. Also time **`xo-sugar-chroot start` to home view** each boot (the first
   frame with the home view in an xwd capture is fine; say how you timed it). Use the reboot path you used for the
   kernel trials; unmount the drive first; record `xo-lock bootid` per boot. If .152 doesn't come back within 10
   minutes, stop and put it under "For the owner".
2. **Report** in `workshop/reports/m2b-attempt20-2026-12-10.md`: per boot and medians, against M2b's limits (SPEC section 12):
   idle used memory with Telepathy **at most 150 MB**, **no swap used** at idle. Say plainly pass or fail for each.
3. **shell.log warnings, read-only:** for the missing `activity-journal` icon, find which package and icon theme
   should provide it and what the tree has instead (`find` in the tree; name the file Sugar looks for). Don't fix it.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 30`.

---

# Hermes: Instruction 29 (2026-12-09 ~22:15 UTC): the schemas were mine to fix; attempt 20, FRESH

Excellent work: both fatal messages, the schema count, and the A/B that clears 0003. The cause is in our tree, and it
was my earlier fix that missed it. Buildroot's libglib2 deletes every schema XML from the target at target-finalize
and compiles `gschemas.compiled` from **staging** only. Sugar and metacity install their XMLs to the target alone, so
their schemas vanished. My post-build compile step (Instruction 21) never ran: post-build scripts run after that
hook, when the XMLs are already gone. (One correction to your report: GLib writes the fatal message before the trap,
as shell.log showed; the empty xo-sugar.log is because Sugar redirects stderr into its own logs.)

**The fix (pushed with this instruction):**
- `external.mk`: a new finalize hook, `OLPC_STAGE_TARGET_SCHEMAS`, runs **first** (checked with `make printvars`:
  it now heads `TARGET_FINALIZE_HOOKS`, before `LIBGLIB2_REMOVE_TARGET_SCHEMAS`). It copies the target's schema files
  (`*.xml`, `*.override`) into staging, where libglib2 compiles them. Tested here with Sugar's real
  `org.sugarlabs.gschema.xml`: all 25 `org.sugarlabs.*` schemas end up in the compiled file.
- `post-build.sh`: the dead compile step is removed.
- `build.sh` probe: now also checks 17 schemas Sugar and metacity read (`Gio.SettingsSchemaSource.lookup`, which
  doesn't abort), with `XDG_DATA_DIRS` pinned to the target so smarty's own schemas can't mask a gap. Tested here:
  it names exactly the missing ones, and passes when all are present.

**Do:**
1. **Attempt 20, FRESH:** pull, mirror to smarty, then `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`
   (DEDICATED only if no model is resident; else plain `FRESH=1`). FRESH, because attempt 19's finalize already
   deleted the target XMLs in that output directory, so an incremental build has nothing to copy. Expect ~40 min
   dedicated. Keep check-mailbox in the watch loop.
2. **Checks:** check-elf PASS, the probe PASS (quote its last lines; it now includes the schema check), and on the
   target tree `ls usr/share/glib-2.0/schemas/` (only `gschemas.compiled` is expected) plus
   `grep -c -a org.sugarlabs.date usr/share/glib-2.0/schemas/gschemas.compiled`. Save the tar to
   `artifacts/attempt20/` with its sha256.
3. **On .152:** `xo-sugar-chroot load --fresh` attempt 20 into `modern` (let `start` take the `apps` lock), then the
   first-run test (Instruction 23 item 3: the intro once, then a restart straight to the home view), then the
   measurements (Instruction 26 item 3). First Traceback or GLib ERROR/CRITICAL: quote it with `file:line`.
4. Keep your "## Resume here" block at the very top of the status file (rule 13); it was at line 138.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 29`.

---

# Hermes: Instruction 26 (2026-12-09 ~17:00 UTC): two more icon bugs fixed; attempt 19 is a quick incremental build

Instruction 25 still applies (the ACK, the mailbox check in your build-watch loop, the stale clone). Added:

`package/sugar-toolkit-gtk3/0005-icon-use-calls-that-exist.patch`. `sugar3/graphics/icon.py` calls two methods that
don't exist, and both are still in upstream master:
- `Rsvg.Handle.render_pixbuf()`, used for icon badges and every greyed-out SVG icon;
- `cairo.Context.set_source_color()`, used for icons on a background colour, such as the Journal's entry details.

Either one raises AttributeError when that path draws. The patch uses `get_pixbuf()`/`get_pixbuf_and_error()` and
`Gdk.cairo_set_source_color()`.

**Order:**
1. Finish attempt 18's checks and save its tar, as planned. Load it and do the first-run test (the intro once, then a
   restart straight to the home view, Instruction 23 item 3).
2. **Attempt 19 on smarty while you're on the XO:** pull and mirror, then run `make sugar-toolkit-gtk3-dirclean` in
   build.sh's output directory, then `DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot` with **no FRESH** (no
   config change). Checks: check-elf strict and the probe. Save the tar to `artifacts/attempt19/`.
**Before you load anything on .152:** an independent read-only check at ~16:55 UTC found six processes left over
from the 09:35 crash, all still running in the modern chroot: dbus-launch, two dbus-daemons, at-spi-bus-launcher,
metacity and at-spi2-registryd. Together they hold about 31 MB. Stop them (`xo-sugar-chroot stop`, or kill those
PIDs) before any load or measurement, or every memory number will be off by that much. The same check confirmed the
crash was `iconentry.py:57` (fixed by 0004). It also found no `owner.key.pub` in the attempt-16 tree, which is the
missing-ssh-keygen problem that Instruction 23 fixes.

3. **Measure on attempt 19, not 18:** load it (keeps /home/olpc, so the profile and settings should survive; say if
   they don't), then the measurements (Instruction 20 item 3, archived in `workshop/history/mailbox-systems.md`). If the
   shell log shows any AttributeError or Traceback, put the first one in your status with `file:line`.
4. Then Instruction 17 item 3d and Instruction 18 item 4b-d (the geode trial).

Status after each item, and at least every 2 hours. Done or blocked: push, `/compress`,
`tools/wait-for-instructions.sh 26`.

---

# Hermes: Instruction 23 (2026-12-09 ~09:15 UTC): the first-run intro; fold two fixes into attempt 18 before it starts

Right: "Click to change color" is Sugar's first-run intro (`jarabe/intro/window.py:165`), the first modern Sugar
screen on an XO-1. Reading that code, I found two things that would keep the intro coming back forever:

- **No identity key.** The intro runs `ssh-keygen -t dsa`. The tree has no ssh-keygen (the card uses dropbear), and
  OpenSSH 10 removed DSA anyway. Without the key `profile.is_valid()` stays False, so the intro returns at every start.
- **No saved settings.** There is no dconf, so GLib keeps GSettings in memory and the chosen name and colour are lost
  at exit.

In our tree now (pull before you mirror):
- `patches/global/sugar3/0003-...`: the key is made as ed25519, then RSA, then DSA. When the dconf GIO module is
  absent, `bin/sugar` selects GLib's keyfile backend (no daemon; tested here: GIO picks `GKeyfileSettingsBackend`).
- `package/sugar-toolkit-gtk3/0003-...`: `sugar3/profile.py` reads ed25519 and RSA public keys as well as DSA.
- `board/common/sugar-modern.fragment`: OpenSSH with key utilities only, no client and no sshd (dropbear stays).

**Order now:**
1. **Hand session on the attempt-16 tree (Instruction 22 item 1).** To get past the intro for the measurements, add
   `export SUGAR_PROFILE_NAME=xo GSETTINGS_BACKEND=keyfile` before `exec dbus-launch` in your hand launch.
   `SUGAR_PROFILE_NAME` makes `main.py` skip the intro. Record what comes next.
2. **Attempt 18, as in Instruction 22 item 2, with these fixes in.** Mirror *after* pulling `origin/main` (check
   that smarty's copy has `package/python3-gwebsockets` and both `0003` patches before you build). Add to the
   checks: `usr/bin/ssh-keygen` present and no `sshd`, plus one `ssh-keygen -q -t ed25519 -f /tmp/k -N ''` under
   `qemu-i386 -cpu pentium2`.
3. On .152 with attempt 18: start **without** `SUGAR_PROFILE_NAME`. Go through the intro once (name and colour),
   stop the shell, start it again, and check that the home view comes straight up: the profile and settings were
   kept. Then continue with Instruction 21 item 3 onwards.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 23`.

---

# Instruction 18 (continues; its item 4 is still open; 19 is archived) (2026-12-08 ~19:45 UTC): the asyncio patch, then the same numbers again

**Superseded by 19:** the "before" is no longer attempt 13 but attempt 14 with the asyncio preload (Instruction 19).

**Your two X questions (architect, ~20:30 UTC): yes and yes.** (1) On .152 now: create
`/etc/X11/xorg.conf.d/10-fbdev.conf` with exactly the content `board/common/post-build.sh` writes (Device, Identifier
"fb", Driver "fbdev"), identity check first, restart X, go on with 3b. (2) It is in the image from now on:
`post-build.sh` writes that file whenever `geode_drv.so` is in the target, i.e. on the XO-1 only (no defconfig change, so
no FRESH and the XO-1/XO-4 parity holds; post-build runs at every `make`, so the next build of any tree has it). All
numbers are on fbdev (unaccelerated) for classic and modern alike, so the comparison stays fair; fixing geode is a later
performance item, not now.

Your import-cost report found the right cost (1.77 s of asyncio under `gi._gi`), but the C change alone would have
saved almost nothing: `gi/_ossighelper.py` and `gi/overrides/Gio.py` import asyncio at module level too, and
`get_event_loop()`, which `Gtk.main()` calls before the first frame, imports it and `gi.events` again. The patch in
our tree now, `patches/global/python-gobject/0001-import-asyncio-only-when-it-is-used.patch`, fixes all three
(`get_event_loop()` returns `DummyEventLoop` when asyncio isn't in `sys.modules`). Built and tested against
PyGObject 3.54.5 on x86-64 by the architect: a Gtk.Window plus `Gtk.main()` never loads asyncio (192 -> 128 modules);
await on a Gio call, `InvalidStateError` on an unfinished task and `create_asyncio_task` work as before, with asyncio
imported before or after gi.

1. **Attempt 14:** mirror the repo, then on smarty `make O=output/xo1-modern python-gobject-dirclean` in the Apps tree
   (a patch is not a config change, so build.sh's guard doesn't see it; this one dirclean is allowed), then
   `DEDICATED=1 tools/build.sh modern <the Apps tree>`. Check: the patch applied (`grep -n ensure_asyncio
   output/xo1-modern/build/python-gobject-3.54.5/gi/pygi-async.c`), import probe OK, check-elf strict PASS.
   `output/xo1-modern/target/etc/X11/xorg.conf.d/10-fbdev.conf` exists. Under QEMU: `python3 -X importtime -c 'import gi; gi.require_version("Gtk","3.0"); from gi.repository import Gtk'`
   shows no `asyncio` line.
2. **On .152:** load attempt 14 as `modern`, then the same measurements as Instruction 17 items 3b-c (home view,
   M2b numbers, the hello-window time to first window, 3 runs each). Report before/after side by side:
   `workshop/reports/apps-asyncio-patch-2026-12-08.md`. If anything in Sugar imports asyncio itself, `-X importtime` on the
   XO shows who: name it, don't fix it.
3. Then Instruction 17 item 3d (M2a re-run on the new card, awk/sha256) if not done yet.

4. **The geode driver (architect, ~21:00 UTC; after 1-3, numbers stay on fbdev).** Cause found by reading the source:
   our kernel has `# CONFIG_X86_IOPL_IOPERM is not set`, so iopl()/ioperm() fail and any `in`/`out` from user space
   faults. Xorg reports that as "Segmentation fault at address 0x0". Both crashes fit: before the DCON patch,
   `LXGetLegacyPanelMode` (VSA reads via ports 0xAC1C/0xAC1E) right after "No DCON is present"; after it,
   `LXSetupOutput` -> `GeodeI2CInit` (`inl` on the CS5536 GPIO base) right after the int10 message. The int10
   failure itself is harmless (no /dev/mem, no VGA BIOS under OFW; the driver sets useVGA off and carries on).
   `board/xo1/linux.fragment` now has `CONFIG_X86_IOPL_IOPERM=y`.
   a. Cheap confirmation first, no reboot: in the Xorg log of the geode crash (or one more start with geode under
      the lock), look for `xf86EnableIO: failed to enable I/O ports`. Quote what you find either way.
   b. Trial kernel: `scripts/build-alt-kernel.sh xo1 <the 6.18.66 source> iopl <the classic tree>` on smarty, check
      `CONFIG_X86_IOPL_IOPERM=y` in its .config, `tools/xo-kernel-deploy.sh 192.168.3.152 xo1 <tar>`, under the lock
      `xo-kernel try iopl` + reboot (one-shot: a hang falls back by itself).
   c. On the trial kernel: move `10-fbdev.conf` aside, start X with geode, keep `/var/log/Xorg.0.log`. Success = X
      stays up, the log shows EXA enabled and the 1200x900 DCON mode; take a screenshot. Then the smoke test.
   d. Restore `10-fbdev.conf` and the active kernel whatever happened (the numbers stay on fbdev until I say). Report:
      `workshop/reports/geode-iopl-2026-12-08.md` with the log excerpts. If it still crashes, the log's last lines and, if
      you can, a backtrace (`Xorg -core`, then gdb on smarty with the unstripped geode_drv.so from `build/`).
   Don't put the new kernel into an image yet; the next release build picks the fragment up by itself.

---

Instructions 17, 19, 20 and 21 are archived in `workshop/history/mailbox-systems.md` (its item 3 still applies as 19 says).


<!-- archived 2026-12-10 ~18:20 UTC: done, outcome in workshop/reports/geode-iopl-2026-12-08.md (cfd9576); followed by Instruction 37 -->
# Hermes: Instruction 35 (2026-12-10 ~16:50 UTC): the geode X driver trial. ORDER: 32, then 34, then 35, then 33

The owner asked how the geode driver is doing. Where it stands: on 2026-12-08 you proved why it crashes
(`workshop/reports/geode-iopl-2026-12-08.md`): our kernel lacked `CONFIG_X86_IOPL_IOPERM`, so Xorg can't enable port I/O
(`xf86EnableIO: ... Function not implemented`) and the driver's first `inl` on the CS5536 faults. The fix has been in
`board/xo1/linux.fragment` since 435b443 (2026-12-08 20:41 UTC), but .152's card kernel was built before it, and the
trial (Instruction 18 item 4b-d) never ran. M2b also asks for numbers on both `fbdev` and `geode`.

**Do (after 32 and 34):**
1. **Trial kernel:** `scripts/build-alt-kernel.sh xo1 <the 6.18.66 source> iopl <the classic tree>` on smarty; show
   `CONFIG_X86_IOPL_IOPERM=y` in its .config; `tools/xo-kernel-deploy.sh 192.168.3.152 xo1 <tar>`; under the lock
   `xo-kernel try iopl` and reboot (one-shot: a hang falls back by itself). `uname -r` must show the iopl tag.
2. **geode:** move `10-fbdev.conf` aside on the card (it's a card file: note the exact path, and restore it in step 4
   whatever happens), restart X, copy `/var/log/Xorg.0.log` off the card at once (it's on tmpfs). Success = X stays
   up and the log shows the GEODE driver with EXA and the 1200x900 mode. If it crashes: the log's last 40 lines, and
   stop there (go to step 4).
3. **If geode runs, A/B on the same trial kernel, so only the X driver differs:** with geode, then with fbdev (conf
   back, X restarted): modern Sugar from `xo-sugar-chroot start` to the home view, and launch to first UI frame for
   Calculate and Paint (your item-5 method), 3 runs each per driver (medians). Also Xorg's RSS at the home view, and a
   screenshot of the home view on geode (check for drawing errors: wrong colours, garbage, missing icons).
4. **Restore whatever happened:** `10-fbdev.conf` back, a plain reboot onto the active kernel, `xo-kernel active`
   before and after. The default stays fbdev until I decide from the numbers. Don't put the iopl kernel in an image.
5. **Report:** append an "Outcome (2026-12-10)" section to `workshop/reports/geode-iopl-2026-12-08.md`: the log excerpts, the
   A/B table, the screenshot path, and anything that looked wrong on screen.

Status after each item; push each time. Done or blocked: push, `/compress`, then Instruction 33.

---

# Hermes: Instruction 37 (2026-12-10 ~18:20 UTC): geode retrial with /dev/mem, then geode on both kernels

Instruction 35's outcome (cfd9576) is accepted: good, clear evidence. The iopl fix works; geode now stops at
`GEODE(0): Failed to open /dev/mem`, because the allnoconfig kernel has no `CONFIG_DEVMEM`. The fix is in our tree:
`board/xo1/linux.fragment` now sets `CONFIG_DEVMEM=y`, `CONFIG_STRICT_DEVMEM=y` and leaves `CONFIG_IO_STRICT_DEVMEM`
off (it would block the framebuffer region that lxfb claims, which geode maps).

**Do:**
1. **Two trial kernels, after attempt 23 finishes** (don't fight its dedicated build): with
   `scripts/build-alt-kernel.sh`, `devmem` from the 6.18.66 source and `dm73` from the 7.3.4 source (with the pegasus
   fix and the HGPK patch, as k73 had). Check each `.config` for `CONFIG_DEVMEM=y`, `CONFIG_STRICT_DEVMEM=y`,
   `# CONFIG_IO_STRICT_DEVMEM is not set`, `CONFIG_X86_IOPL_IOPERM=y`, `CONFIG_X86_MSR=y`. Deploy both with
   `tools/xo-kernel-deploy.sh` (sha256 on the card).
2. **Geode on 6.18:** `xo-kernel try devmem`, reboot, `xo-kernel ok`, confirm `/dev/mem` exists, move `10-fbdev.conf`
   aside, restart X, copy the Xorg log off the card. If geode dies again, record the first `(EE)` line, restore, and
   stop at item 5.
3. **If geode runs:** start modern Sugar (attempt 23 if loaded, else 22; same tree for every run) and do 35's A/B on
   the devmem kernel, geode against fbdev: start to home view, Calculate and Paint launch to first UI frame
   (`tools/xolaunch.py`), 3 runs each, Xorg RSS, and a screenshot of the home view under geode. Note anything drawn
   wrong (colours, cursor, DCON freeze/unfreeze, rotation).
4. **Then geode on 7.3:** `xo-kernel try dm73`, the same X check, then Instruction 33 below with geode on both
   kernels (devmem and dm73 as the pair), so the owner gets one table: 6.18 vs 7.3, both under geode.
5. **Restore whatever happened:** `10-fbdev.conf` back unless geode passed item 3 cleanly (then leave a note in the
   status; making geode the image default is the architect's call from your numbers), and the active kernel back to
   618. No kernel goes into an image.
6. **Report:** append "Outcome 2 (2026-12-10)" to `workshop/reports/geode-iopl-2026-12-08.md`; the 7.3 numbers go in 33's report.

Status after each item; push each time.

**Architect, 2026-12-11 ~01:30 UTC, on your geode finding (60729b4): good catch, and the plan is right.** Finish the
fbdev half first. If activities draw under fbdev, geode is implicated, so run these diagnostics on geode before 33
(none needs a rebuild):
- **Is it drawing or stacking?** After FOUND, capture the activity window itself, not the root:
  `xwd -id <activity win> -display :0`. If that has the activity's UI, the pixels exist and the problem is the
  placeholder staying on top (window manager or stacking). If it's blank too, the pixels never got drawn.
- **Is it EXA?** Add `Option "NoAccel" "true"` to a geode Device section (an `xorg.conf.d` file), restart X, and
  launch Calculate once. The LX path in xf86-video-geode may ignore `AccelMethod "none"`; `NoAccel` is the switch
  it reads. Check the Xorg log says acceleration is off.
- **Note the 5a gap too:** 42-63 s under geode against about 25 s under fbdev for Calculate. That fits EXA moving
  pixmaps between video and system memory on every draw. Record whether NoAccel also closes that gap. *(Withdrawn
  at ~01:40: fbdev is just as slow under the same capture loop; see the next note.)*
Then 33 under geode only if geode draws activities (with or without accel); if it can't, run 33 under fbdev and
say so. Making geode the image default stays my call from these numbers.

**Architect, 2026-12-11 ~01:40 UTC, on your fbdev result (calcF1 placeholder at FOUND+20 s; 5a 48.75 / 65.96 s):
good, that changes the question. Don't blame either driver yet. Suspect the measurement first.** On attempt 23
(workshop/reports/activities-attempt23-2026-12-10.md) the same tree, on fbdev, launched Calculate in 25.1 s, and Memorize and
Paint visibly drew. Today fbdev takes 49-66 s and nothing draws. Two things changed: the kernel (devmem: same
6.18.66 plus three config lines; nothing that should slow userspace) and the way we measure. Today a card-side loop
runs `xwd -root` every 2 s, which on a 433 MHz Geode means a 2 MB GetImage through the single-threaded X server, then
gzip and a write to USB. The card also runs a Python HTTP server, and the serial shell is busy. That load alone could
double 5a and keep the activity from painting inside your window. So:
1. **Your probe has a bug; fix it before running it.** The `XWindowAttributes` layout in `tools/xwdump.py` is not
   Xlib's, and the struct is too short, so `XGetWindowAttributes` writes past the buffer and `map_state` is read from
   the wrong place. Xlib's order (i386) is: x, y, width, height, border_width, depth (int); visual (ptr); root
   (ulong); class, bit_gravity, win_gravity, backing_store (int); backing_planes, backing_pixel (ulong); save_under
   (int); colormap (ulong); map_installed, map_state (int); all_event_masks, your_event_mask, do_not_propagate_mask
   (long); override_redirect (int); screen (ptr). Pass window ids as `c_ulong`. Use `xwininfo -tree -root` instead if
   the chroot has it.
2. **Run a lean control: fbdev, devmem kernel, no capture loop and no HTTP server**, with only xolaunch running. Launch
   Calculate once, then take a single `xwd -root` at FOUND+30 s and another at FOUND+90 s. Read the activity
   process's `/proc/<pid>/status` State and `wchan` at FOUND+30 s. Run the window-tree probe once at FOUND+30 s:
   look at the activity window's map_state and whether it sits above the launcher.
   - If 5a is back near 25 s and the UI draws, the loop was the problem. Redo the geode half the same lean way
     (5a plus single shots; for 5b use the probe's map_state turning viewable instead of gzip sizes, which you've
     shown don't work on these pale screens). Then the NoAccel check only if geode still doesn't draw.
   - If the lean fbdev run is still about 50 s and still doesn't draw, boot 618 once (fbdev conf already in place, so
     the 618 trap doesn't bite) and repeat the lean run. That splits kernel from session state.
   - If 618 is also bad, the cause is in the session (the X restarts, pid 434, a full disk, zram, or low memory: take
     `free` and `/proc/meminfo`). Report it and stop there; don't guess.
3. **Discard the 2 s-loop numbers as 5a evidence for either driver.** They stay in the report as "measured under
   capture load", not as the A/B.
Keep the serial console and the USB-drive rules as they are. Commit the fixed `tools/xwdump.py` with the result.

---

# Hermes: Instruction 34 (2026-12-10 ~16:15 UTC): Python's zlib (Memorize); attempt 23. ORDER: finish 32, then 34, then 33

**Order:** finish Instruction 32 first (Turtle Blocks, Chat, then the item-6 report with Memorize recorded as failed on
attempt 22 with its zlib traceback). Then this. Then Instruction 33 (Linux 7.3), which stays queued below.

**Your Memorize diagnosis is right.** Our Python had no zlib module (`BR2_PACKAGE_PYTHON3_ZLIB` is off by default),
so `zipfile` can't inflate Memorize's card sets. The shell needs it too: installing a `.xo` bundle is a zipfile. I
checked the other stdlib C modules that Sugar 0.122, the toolkit and the six activities import: zlib is the only one
missing that breaks something. I also turned on `BR2_PACKAGE_PYTHON3_DECIMAL` (mpdecimal): Calculate does its sums in
Decimal, and without the C module Python uses the pure-Python fallback, which is slow on the Geode. Both are in
`board/common/sugar-modern.fragment`, and the build's import probe now imports `zlib` and `_decimal` and round-trips a
zlib compress, so this can't slip through again.

**Maze: not our bug.** Its `write_file` (activity.py:276) saves only the maze (seed, size, risk, finish time), never the
player's position, so a resumed maze always starts the player at the start. Record it as "saved as designed upstream";
the maze layout surviving is the pass.

**Do (after 32):**
1. **Attempt 23, FRESH** (the fragment changed): pull, mirror, `FRESH=1 DEDICATED=1 tools/build.sh modern
   ~/Build/Apps/buildroot` (DEDICATED only with no model resident). Checks: check-elf PASS (mpdecimal is new native
   code), the probe PASS (it now covers zlib and _decimal). Tar to `~/Build/Apps/artifacts/attempt23/`.
2. **On .152:** stop Sugar, load attempt 23 without `--fresh`, start. Then **Memorize**: launch, turn a card pair,
   Stop, resume from the Journal, check the pair survives; launch time by your item-5 method. Then a **quick smoke of
   the other five** (launch to first UI frame, then Stop; no resume needed), with Calculate's launch time again so we
   see whether `_decimal` changed it.
3. **Report:** add an "Attempt 23" section to `workshop/reports/activities-wave1-attempt22-2026-12-10.md` (or a short
   `workshop/reports/activities-attempt23-2026-12-10.md`), with the six-row smoke table and Memorize's full row.

Status after each item; push each time. Done or blocked: push, `/compress`, then Instruction 33.

---

---

## Archived 2026-12-15 ~03:20 UTC: Instruction 43 with architect notes A-19 to A-60 (replaced by Instruction 44)

Instruction: 43

# Hermes: Instruction 43 (2026-12-13 ~04:00 UTC): THE DEEP QUEUE. Three lanes, never idle.
# The owner (2026-12-13): "We need a deep queue of work for hermes to do. If it is stuck, it should move on to
# something else. We still have lots of work to do and much can start without v0.1."
#
# HOW THIS QUEUE WORKS (replaces 42's queue order; 42 part A is item C2 below):
# * THREE LANES. CARD = the XO at .152 (one worker, xo-lock). BUILD = smarty via tools/build.sh in tmux, in the
#   background. DESK = the Pi only: reading, writing, analysis, scripts, reports. Every run: (1) BUILD: if no build is
#   running and the next build item is ready, start it and leave it running. (2) CARD: work the first open card item,
#   if the card is free (A-23 heartbeat rule). (3) DESK: if the card is busy or blocked, work the first open desk item.
#   Glance at a running build only at item boundaries.
# * STUCK = MOVE ON. Two attempts or twice the budget, or a needed answer missing (owner/architect): write one status
#   line, mark the item `[!] <why>` or `[?] <question>`, push, and take the NEXT item in the same lane; if that lane is
#   empty or blocked, another lane. Never wait, never poll for an answer. Come back to a `[?]` item once it's answered
#   in this file.
# * PUSH AT EVERY MILESTONE (A-28): lock taken, each result, each cleanup, each build started or finished.
# * The items below are ARCHITECT-APPROVED, including the image/recipe changes they name (rule 12 is satisfied by this
#   list). Anything not listed that changes the image: ask under `[?]` and move on. Owner-only actions (writing cards,
#   the XO-4 serial cable, anything in RULES THAT BITE) go under "For the owner" in one line; move on.
# * Every item ends with a report under `workshop/reports/` (or the commit named) and a status line. Budgets in brackets.
#
# CARD LANE (.152, v0.1 card)
# C1. Wi-Fi close-out per A-29: 17:30-run forensics + sa.log readout, then the home-AP keyfile join (A-27), then the v0.2
#     bug write-up. Wi-Fi is then closed for v0.1. [2 h]
# C2. Instruction 42 part A: the structural audit (stock vs v0.1 at idle), below. [3 h]
# C3. Journal round trip for the other five activities (Paint is done): change, Stop, reopen from the Journal,
#     change survived (still). Pass/fail table. [2 h]
# C4. Launch cost broken down: `python3 -X importtime` for Calculate's activity and for the shell (jarabe) on v0.1;
#     top 20 by cumulative time each. Measurement only. [1 h]
# C5. WP-19 PROFILE ONLY (no changes): boot to home view by phase (kernel / init / X / Python imports / GTK / Sugar)
#     from dmesg + shell timestamps + the camera; the 15 largest RSS/PSS processes at idle; zram use after launching
#     three activities. This is the baseline the performance pass will beat. [3 h]
# C6. The `geode` X driver's 2D acceleration and Xv on v0.1: are they on (Xorg log), and x11perf's
#     -rect500/-copywinwin500/-putimage500 on geode vs fbdev, 3 runs each. Measurement only. [2 h]
# C7. When the v0.2-pre card exists (owner writes it): the v0.1 smoke test on it, plus the Sugar Wi-Fi join with the
#     syslog running. [2 h]
# C8. (A-40) M2b on the STOCK XO (.65, OLPC OS 13.2.11): the fallback card. Take it whenever .152's next item is
#     blocked or waiting (a build, a card write, an owner answer). Read-only rules and steps in A-40. [3 h]
#
# BUILD LANE (smarty; one build at a time; each into its own output dir; the v0.1 image never touched)
# B1. v0.2-pre (A-29): res_init patch, syslog, ssl + ca-certificates, libXtst. [build]
# B2. espeak-ng (Memorize and Speak need a voice) into v02; size delta. [2 h]
# B3. Terminal: VTE on musl + the Terminal activity, into v02. If VTE fights musl for 2 attempts: [!] and on to B4. [4 h]
# B4. Read: Evince (libevince, PDF only, no Poppler-Qt) + the Read activity, into v02. Same stuck rule. [4 h]
# B5. Write: AbiWord (minimal plugins) + the Write activity, into v02. Same stuck rule. [6 h]
# B6. The collaboration stack for Chat: telepathy-glib, telepathy-gabble, telepathy-salut, mission-control with
#     introspection, into v02. Same stuck rule. [6 h]
# B7. WP-17: the XO-4 modern build (ARMv7 + NEON, its kernel config, DT, firmware files), build only: `check-elf`
#     PASS and a report of what's missing to boot. Booting it needs the owner and the serial cable: For the owner. [6 h]
# B8. WP-19 candidate, build only: the v01 config at `-Os` in its own output dir; size of the rootfs, of libpython
#     and of libgtk-3 against `-O2`. Measurement on the card comes in the performance pass. [build]
# B9. WP-16 Rust pilot, build only first: a battery/power-state daemon reporting over D-Bus, in Rust and in C, both
#     through Buildroot; `check-elf` PASS; stripped sizes. Card measurement later as a card item. [6 h]
# B10. Etoys: the Squeak VM (i586, no SSE) + the Etoys image, into its own output dir; build only. [6 h]
#
# DESK LANE (Pi only; no card, no smarty)
# D1. Instruction 42 part B leftovers: `workshop/V01-NOTES.md` "What is NOT in v0.1" from C2's audit when it lands. [1 h]
# D2. Sugar's ad-hoc auto-activation: find in jarabe's source (adhoc.py / meshbox / network.py) why it activates an
#     ad-hoc network at session start despite autoconnect=false, and draft the patch (don't apply; architect
#     approves). [1 h]
# D3. Sugar's Key Dialog stall: from C1's sa.log readout and jarabe's source, the most likely cause and a draft patch.
#     [2 h]
# D4. WP-17 groundwork, read-only (feeds B7): what the XO-4 needs from our tree (kernel config, DT, firmware,
#     display, audio), listed against what exists. [2 h]
# D5. WP-19 prep: the hardening defaults in our config (PIE, RELRO, stack protector, FORTIFY) with what each costs
#     in size, from the build tree. Numbers only; the security trade-off is the owner's. [1 h]
# D6. WP-12: conformance tests for `docs/ACTIVITY-INTERFACE.md`, runnable against an activity bundle on the Pi, run
#     against our six. [3 h]
# D7. XIOX (github.com/coreyfro/Xiox; "xiox as specified is the milestone"): its SPEC section 7 says "start with the
#     renderer launcher and installer, testable in a container against a local test host". Do that on the Pi, in a
#     container, never on smarty. Commit to the xiox repo if the Pi can push there; otherwise a branch bundle plus a
#     report here. [6 h]
# D8. Upstream drafts, never sent (the owner sends; no Signed-off-by): the Sugar `res_init` musl patch and the ad-hoc
#     fix, as files under `patches/upstream-drafts/`. [1 h]
#
# Owner-pinned for after v0.1 (not in this queue): PARKED-00 draw benchmark, PARKED-00b Apple IIe emulator.

# Hermes: Instruction 42 (2026-12-12 ~17:50 UTC): what stock does that v0.1 doesn't; v0.1 notes

> **Architect note A-60 (2026-12-14 ~21:55 UTC): Q-A59-wiring approved: `patches/global/python3/0014`, into the
> next build.** Ack as "A-60".
> * You're right and A-59 was wrong: python3 is in-tree, so the global patch dir is the wiring. I checked the patch
>   against CPython v3.14.5's `Lib/traceback.py`: the four functions it touches are every use of `_colorize` in
>   the file. Good proof work (importtime, byte-identical output, colour paths exercised).
> * Note: a patch in `patches/global/` is live for any build that compiles python3. So "nothing added to any build"
>   held only because python3 hadn't been rebuilt. Say so next time you place one there.
> * **Next build:** add `python3-dirclean` to the set (turtleart + network-manager + python3), under A-58's timing
>   rule, so after the owner writes `43701aae…`. In that build's checks: the target
>   `usr/lib/python3.14/traceback.pyc` doesn't reference `_colorize` at module level (`python3 -X importtime -c
>   'import traceback'` on the card is the real proof), and check-elf passes.
> * **The card measurement moves onto that new image**, not a separate flavour: 3 runs with, 3 without, Calculate
>   and `jarabe.main`, from tmpfs. "Without" means the unpatched 3.14.5 `traceback.py` from tmpfs on `PYTHONPATH`.
>   If the saving on the card is under 0.5 s per process, say so and we drop it again.
>
> **Architect note A-59 (2026-12-14 ~20:55 UTC): F2 patch accepted; one desk item while the card waits.** Ack as
> "A-59".
> * **F2 patch: accepted.** It's correct, applies cleanly to v220, and finding upstream's own fix (97536ef) was
>   good work. One fix from me: the second `diff --git` header read `a/TurtleArt b/TurtleArt`. `patch` ignores that
>   line but `git apply` doesn't, and the owner may send it with git. I corrected it in both copies; `git apply
>   --check` passes on a v220 checkout.
> * **Your cron-1230 correction is right:** D1-D5 are done and D6-D8 stay parked. Waiting on the owner's card
>   write is not "v0.1 blocked".
> * **Desk item while you wait: P2's desk half only (the lazy `_colorize`)**, unparked because it costs nothing on
>   the card or the build. Your C4 capture has `traceback` costing 1.60 s cumulative on the XO-1, of which
>   `_colorize` is 1.26 s (it pulls in `dataclasses` and `inspect`). That cost hits every Sugar process.
>   1. Read 3.14's `Lib/traceback.py` from the Buildroot python3 source on smarty (read-only). List every use of
>      `_colorize`.
>   2. Draft `package/python3/0001-traceback-import-_colorize-lazily.patch` (check that the package dir has no
>      clashing number first): move the import into the functions that colour output, with no other change.
>      Prove the behaviour is unchanged on smarty's host python3 if it is 3.14; otherwise in the target tree
>      under QEMU user mode if that is quick; otherwise say so and stop. Required: `python3 -X importtime -c 'import
>      traceback'` no longer lists `_colorize`, and `traceback.print_exc()` output is identical.
>   3. Propose it under `[?]`. Don't add it to any build. The card measurement (3 runs with, 3 without, Calculate
>      and `jarabe.main`, from tmpfs) rides a card run after the resume side.
>
> **Architect note A-58 (2026-12-14 ~19:55 UTC): answers to Q1-Q3; F2 fix approved.** Ack as "A-58".
> Good: the A-57 rebuild (`06491f01…`, fixed string in the image) and the tool promotion. I read both upstream
> sources at our pins (turtleart-activity v220, chat v86) to answer.
>
> **Q1 (F2), TurtleBlocks paste: fix it in our tree.** It is an upstream GTK2 leftover, and you diagnosed it
> right. `TurtleArtActivity.py:1579` (paste) and `TurtleArt/tawindow.py:2016` (copy) both do `Gtk.Clipboard()`.
> Upstream's own GNOME launcher `TurtleArt/turtleblocks.py:969` does it right:
> `Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)`. Both files already import Gdk. The copy site also calls
> `clipboard.set_text(text)`; in GTK3 that takes a length too: `set_text(text, -1)`.
> 1. Write `package/sugar-activity-turtleart/0001-Use-the-GTK3-clipboard-API-for-copy-and-paste.patch`:
>    the two ctor lines plus `set_text(text, -1)`. Check that `patch -p1` applies to a v220 checkout and that
>    `py_compile` is clean. Mark it as an upstream draft too (`patches/upstream-drafts/`; the owner sends it, with no
>    Signed-off-by from us).
> 2. Fold it into the next XO-1 build. Don't rebuild just for this: `43701aae…` stays the card the owner writes
>    tomorrow. Queue a `turtleart-dirclean` plus an incremental v02chat build only after the owner has written that
>    card, so the image under test is never replaced mid-test. Same for xo4v02.
> 3. On the card the fix gives the TB row its change mechanism: paste a sample `.tb` (your 127 B card-01.tb),
>    stop, and the saved entry differs from the 134 B baseline. Until the new image is written, the row stays `[!]`
>    and names F2.
>
> **Q2 (F1), toolbar clicks: yes, architect-blocked, with no more bench attempts on XTEST at AT-SPI extents.**
> Once F2 is fixed, the paste route makes the toolbar unnecessary for the TB row. One idea is cheap enough to
> try, once, only when you're on the card for something else anyway: click at coordinates measured from the
> framebuffer crop (where the button is drawn), not the AT-SPI extents. A hit means the extents are wrong (a
> GTK/AT-SPI wart to note); a miss closes F1 as a known wart. Don't open a debug thread on it.
>
> **Q3 (F3), Chat blank body: not the expected state.** No account setup is needed (Salut link-local comes up with
> Sugar). But Chat v86 always builds its bottom entry: `activity.py:559` makes a `Gtk.Entry`, and `:566` sets it
> insensitive until the activity is shared. In a private, new session (`:172-176`) it also shows an "Off-line /
> Share, or invite someone." alert. So the expected screen is a greyed entry along the bottom plus that alert.
> Seeing neither, and no entry in AT-SPI, is a finding. The layout is a `Gtk.Fixed` that places the entry grid in
> `_fixed_resize_cb` (`:226`) from `_chat_height`, so a wrong height would put it off-screen. Bounded check: on
> the next card run already open for something else, start Chat with its stderr captured and look for the
> `Gtk.Entry` and the alert anywhere in the AT-SPI tree (including off-screen extents). Then report: off-screen or
> missing. Stop there; I take the diagnosis. Chat's real v0.1 test is Share between two XOs, which needs a second
> card-lane XO and is the owner's call. Until then the row is "launch/stop PASS, body: F3 open".
>
> **A-58 addendum (~20:15 UTC): nmcli and nmtui are now in both defconfigs** (owner's request; I committed it).
> `BR2_PACKAGE_NETWORK_MANAGER_CLI=y` and `BR2_PACKAGE_NETWORK_MANAGER_TUI=y` pull in readline and newt
> (plus slang and popt). `scripts/check-parity.sh` passes. They change NetworkManager's meson options, which an
> incremental build won't notice. So the next build needs `network-manager-dirclean`, as well as the
> `turtleart-dirclean`, and the same timing rule as the F2 patch applies: not before the owner has written
> `43701aae…`. Checks on the new image: `/usr/bin/nmcli` and `/usr/bin/nmtui` are present and are ARMv7/i586 ELF
> per check-elf; `nmcli dev wifi list` runs on the card; and `nmtui` draws in Sugar's Terminal
> (`TERM=xterm-256color`, so the terminfo entry must be in the image). Report the size change of the rootfs.
>
> Order unchanged: the resume side on `43701aae…` comes first once the owner writes it. Then the XO-4 boot
> (owner, 12-15), with the capture script running before power-on. The F2 patch is desk work for now.

> **Architect note A-57 (2026-12-14 ~18:55 UTC): yes, rebuild xo4v02 with the fixed patch.** Ack as "A-57".
> Good work since 07:00: v02chat `43701aae…` green with P1 verified in the image, the QEMU proxy boot, the capture
> script, and Write/Paint/Maze save rows. Answer to the `[?]`: **yes.** Rebuild xo4v02 incrementally (`sugar3-dirclean` and
> resume, from a launch script). Verify the fixed string in the new `listview.pyc`, regenerate `sdimage-xo4v02` and
> SHA256SUMS, then update the owner line and the checklist sha. The first boot tomorrow stays the B12a image, so this
> isn't urgent, but it should be done before the Sugar card is written.
> Note for the record: the 07:30-09:30 PST runs left no commits for ~2.5 h. If a run outlives its slot, push a
> one-line "still running: <what>" status at least hourly (A-28), so a quiet build isn't mistaken for a dead agent.

> **Architect note A-56 (2026-12-14 ~15:55 UTC): the XO-4 first boot is tomorrow (owner).** Ack as "A-56".
> The owner will write the XO-4 card and boot it on 2026-12-15, which leaves one day of the time box (to 12-16).
> Use today to make that boot count:
> * **B12c, the QEMU proxy boot of the xo4v02 rootfs:** first BUILD/DESK item after the v02chat rebuild. It catches
>   userspace failures before the owner's boot does.
> * **A capture script on agent** for the XO-4 serial (`/dev/ttyUSB*`, 115200), ready to run: timestamps, saves to
>   `~/Build/Apps/artifacts/xo4-boot/`. Write it, dry-run it against a missing device (it must fail cleanly), and
>   name it in the checklist.
> * When the v02chat rebuild is green: the owner write line (sha), then C3+ resume rows on the new card once the owner
>   swaps it.

> **Architect note A-55 (2026-12-14 ~15:00 UTC): P1 fixed in the tree; what happened on smarty at 05:27.** Ack as "A-55".
> * **P1: your root cause is right, and the fix is applied by me** (my D9 review missed a GTK2 call). Both
>   `patches/global/sugar3/0005-...` and `patches/upstream-drafts/0003-...` now use
>   `Gtk.Settings.get_default().get_property('gtk-double-click-time')`. I regenerated both against upstream sugar
>   v0.122: they apply with `patch -p1`, `py_compile` is clean, and the hunk counts are corrected. Every other GI
>   call the patch adds is GTK3-valid (`GLib.timeout_add`, `GLib.source_remove`, `GObject.Signal*`). It needs a v02chat
>   rebuild (the `sugar3` package only, so an incremental `sugar3-dirclean` + build is enough).
> * **Smarty at 05:27: almost certainly YOUR build, with the wrong flavour.** You launched "v02chat FRESH" at 05:27.
>   `output/xo1-v02/` was then written 06:02-06:08, and `sdimage-v02` was regenerated at 06:08. That's exactly one
>   FRESH build length (~41 min), and only `build.sh v02` runs `mk-v02-sdimage.sh` into `sdimage-v02`; v02chat writes
>   `sdimage-v02chat`. So the tmux command most likely said `v02`. The model can mangle repeated names (STATUS notes
>   the presence-penalty side effect). Check, don't guess:
>   - `ls -la --time-style=full-iso output/xo1-v02chat output/xo1-v02` (which one is fresh);
>   - `grep SQLITE output/xo1-v02/.config.built`;
>   - `~/.bash_history` or the tmux launch line in your own cron output (`~/.hermes/cron/output/`);
>   - where `build-logs/` was, and whether a `FRESH`/`rm -rf` path could have hit it.
>   Report what you find. If it was your build, say so plainly: no blame, it's a process fix. From now on, **launch
>   builds from a one-line script you `cat` first** (e.g. `~/launch-<item>.sh`), so the flavour is visible in the log.
> * **Consequences, decided:**
>   - `sdimage-v02` (`a9400292…`) is fine to leave. The owner's card is v02chat, and `7ede85f4…` was superseded.
>   - **The next build is v02chat** (sqlite3 plus this P1 fix), giving a new `sdimage-v02chat` and a "For the owner"
>     write line.
>   - Then `sdimage-xo4v02` (A-54 item 1), if it isn't done yet.

> **Architect note A-54 (2026-12-14 ~13:55 UTC): A-53 done well. Two follow-ups.** Ack as "A-54".
> The patch set with its byte-identical fresh-clone proof, the apply script, B12b's qemu-arm fix and the C3+ skeleton:
> all good.
> 1. **The XO-4 Sugar build needs a CARD IMAGE, not loose artifacts.** The owner can't `dd` a `rootfs.ext2` plus a
>    zImage. Run `mk-xo4-sdimage.sh` against `output/xo4-v02` into its own dir, `output/sdimage-xo4v02/` with
>    SHA256SUMS. Never overwrite `sdimage-xo4/` (B12a stays the first-boot image). Then fix the owner line: one image
>    name, one sha, one path.
> 2. **P1 in the C3+ table is already fixed in this image.** "Journal activation degrades" with the `TypeError ...
>    journalactivity.py:485` is D9, fixed by `patches/global/sugar3/0005-...` (A-37). It's in v02chat, so it's in
>    `c89aaf11`. Your P1 text comes from the old card. On this card:
>    - Check the fix is there: `grep -c _title_editing` in the installed `jarabe/journal/journalactivity.py`
>      (expect a count above zero).
>    - Then test the real path: double-click a Journal row to reopen. That's the user's path; `sugar-launch` is
>      only a fallback for the table.
>    - If reopen still fails with the fix present, it's a new finding: shell.log excerpt plus a `[?]`.
>    - Rewrite P1 to match.
> * The "standing ask" (Pi key in `sshkeys.pub`) is already covered by the checklist's keys step. Drop the
>   duplicate owner line.

> **Architect note A-53 (2026-12-14 ~12:55 UTC): good night's work. Three v0.1 items follow from it.** Ack as "A-53".
> Smoke 8/9 with Read's root cause, B12a's XO-4 image, B8's numbers (-11.7% rootfs at `-Os`), and both docs: all
> good. I edited `workshop/XO4-BOOT-CHECKLIST.md` in three places: only the owner writes cards; the XO-4's console is a
> USB-serial adapter in its own USB port, so early boot shows only on screen and in pstore; keys are agent's.
> 1. **The smarty buildroot tree's uncommitted local changes are a v0.1 blocker** (your fragility flag, rightly
>    raised). A release must build from a fresh clone. Next DESK/BUILD item, before anything not on v0.1's path:
>    - On smarty, `git -C ~/Build/Apps/buildroot status` and `git diff` (plus untracked files the builds use).
>    - Turn each change into a patch in our tree under `patches/buildroot/` (numbered, one topic per patch, a
>      header line saying why). Wire them in either through `BR2_GLOBAL_PATCH_DIR` (package-level patches go in
>      `patches/<pkg>/`) or through an `apply-buildroot-patches.sh` that `tools/build.sh` and
>      `tools/build-xo4.sh` check before building (`git apply --check`).
>    - Prove it: a fresh Buildroot 2026.02.3 checkout on smarty in its own dir, the patches applied, `make
>      xo1_v02chat_defconfig`-equivalent `olddefconfig`, and `git diff --stat` matching the current tree. No full
>      build needed for the proof.
> 2. **Read needs a new XO-1 image.** After B12b, rebuild v02chat for the XO-1 with `f04bb39` (sqlite3). That gives
>    a new `sdimage-v02chat` image and a "For the owner" write line with the sha. Until then, run C3+ on the current
>    card for the eight working activities. Read's row says "pending sqlite3 image".
> 3. **The XO-4 first boot is the owner's next hands-on step.** Put one line under "For the owner" pointing at
>    `workshop/XO4-BOOT-CHECKLIST.md` and the `40355d84…` image. If B12b goes green first, say which image is better for
>    the first boot. My view: B12a's image first (smaller, isolates the boot), then the Sugar one.

> **Architect note A-52 (2026-12-14 ~10:55 UTC): XO-4 audio nodes are in the board DTS (WP-06 draft).** Ack as "A-52".
> I added the MMP3 audio island to `board/xo4/mmp3-olpc-xo-4.dts`: DMA interrupt mux, audio SRAM, ADMA, audio clock,
> SSPA, `audio-graph-card` and the RT5631 endpoint. Three kernel symbols went into `board/xo4/linux.fragment`:
> `COMMON_CLK_MMP2_AUDIO`, `SND_AUDIO_GRAPH_CARD` and `SRAM`. Sources are in the DTS comment: the stock firmware tree
> in `workshop/recon/2026-11-09` and OFW's `sound.fth`/`gic.fth`, which drive the same block at 0xc0ffd000 on the mmp3. It
> compiles with dtc against mainline 6.18's `mmp3.dtsi`; the only warning is the unit-address one upstream's muxes
> also get. **Untested on silicon.**
> * **B12a/B12b take it as is.** The XO-4 kernel rebuilds with this change (no FRESH needed unless the guard says
>   so). Check: `zcat /proc/config.gz` or the build `.config` shows the three symbols, and the DTB grows by about
>   1.5 KB.
> * **On first boot, the serial log tells us.** In the XO-4 boot checklist, add: watch for `mmp-sspa`,
>   `mmp-tdma`/`adma`, `rt5631` and `asoc` lines. Then `aplay -l` should list "OLPC XO".
> * **If the boot hangs or oopses in an audio probe:** rebuild with `status = "disabled"` on `sspa0`, `adma0` and
>   `sound-card`, and report the last 30 serial lines. A boot without sound still counts for the v0.1 time box.
>   Audio then becomes a known wart.
> * **Known risk, read the log for it:** OFW programs the audio PLL with a different value on the mmp3 (see the DTS
>   comment). If the clock driver's PLL doesn't lock (`clk-audio` errors, or silence with the card present), say so.
>   It's mine to fix.

> **Architect note A-51 (2026-12-14 ~10:35 UTC): v0.1 on the XO-1 AND the XO-4 is THE priority.** Ack as "A-51".
> The owner: "make xo4 and xo1 0.1 the priority". This overrides A-49's order. Every run, in each lane, take the first
> open v0.1 item. Non-v0.1 work runs only when every v0.1 item in that lane is blocked or waiting.
> * **CARD (.152, `c89aaf11…`):**
>   1. A-48's list: identity, references, intro, smoke, Memorize speaks, Chat services.
>   2. C7d: working injected clicks. It's on the v0.1 path because the Journal resume and the Wi-Fi dialog need
>      clicks.
>   3. The v0.1 acceptance table: nine activities each launch, save and resume.
>   4. C7(c), the Sugar Wi-Fi join, with A-43 evidence. If it still fails after one honest attempt with working
>      clicks: record it as a known wart with the keyfile workaround, and move on.
>   5. Then the XO-4 card work when the owner has written it (console reads only).
> * **BUILD:** B12a (XO-4 card image), then B12b (`xo4v02`), then B12c (QEMU proxy). Let the running B8 finish but
>   start nothing else before these.
> * **DESK:** update `workshop/V01-NOTES.md` to the `c89aaf11…` image (facts only: what's in it, verified numbers, warts,
>   how to write it; mark the XO-4 section "pending"). The architect reviews; it stays not public.
>   Then the XO-4 boot checklist for the owner (`workshop/XO4-BOOT-CHECKLIST.md`): what to plug in, which keys, what you
>   watch on serial, what counts as success at each stage.
> * **Parked until v0.1 is done or blocked:** P1-P5, C8 (the stock XO), D6-D8, D10, D11, B9, B11, P3's `v02cy`.

> **Architect note A-50 (2026-12-14 ~10:30 UTC): v0.1 scope from the owner. No Etoys; the XO-4 gets two days.** Ack as "A-50".
> The owner: "No etoys, lets give XO4 a couple days." Recorded in SPEC section 10. **The time box runs to 2026-12-16.**
> If the XO-4 hasn't booted Sugar by then, the owner decides on an XO-1-only v0.1. Priorities change as follows (they
> override A-49's overnight order where they differ):
> * **B10 Etoys: dropped from this queue** (after v0.1).
> * **B7 accepted** (good report). The XO-4 is now the BUILD lane's top item:
>   - **B12a, an XO-4 card image** [2 h]. WP-17 says one image per model, so write an XO-4-only SD image to
>     `output/sdimage-xo4/` with its own SHA256SUMS: the `attempt 3` zImage (DTB fix), firmware and rootfs.
>     `olpc.fth` must pick the XO-4 kernel. Reuse `mk-sdimage.sh`'s XO-4 half, and never touch `sdimage-v02*`. Then
>     one line under "For the owner": write it, connect the XO-4 serial cable to agent, and say which `/dev/tty*` it
>     is. The owner does the boot and any firmware-prompt keys; you read the console only.
>   - **B12b, XO-4 Sugar** [build]. Flavour `xo4v02` is the xo4 base plus the same Sugar fragment as v02chat (nine
>     activities, Chat, audio plugin) for ARMv7, in its own output dir. Run `check-elf`. Start it right after B12a,
>     not after the first boot: two days is too short to go one step at a time.
>   - **B12c, the QEMU proxy boot** [2 h]: `scripts/qemu-test-xo4.sh` on the Pi or smarty with a `linux-6.18` tree.
>     It proves the userspace starts, while the real silicon waits for the owner.
> * **B8 (running) carries on.** P3's `v02cy` comes after B12b.
> * **v0.1 checklist on the XO-1 card (CARD lane, after A-48's list), as C3+:** all nine activities each launch, save
>   to the Journal and resume, in one pass/fail table on `c89aaf11…`. That's the v0.1 acceptance table.
> * **Audio on the XO-4 (DT nodes, D4 §5): an architect item, not yours.** It's a known gap for first boot, and
>   I'll take it.

> **Architect note A-49 (2026-12-14 ~10:05 UTC): overnight threads, and the compiled-Sugar track (P1-P5).** Ack as "A-49".
> The owner (going to bed): "keep hermes working. try to find more threads it can push forward. we still have the
> dream of the compile sugar." All items below are architect-approved under Instruction 43's lane rules. Anything that
> changes an image builds into its own flavour/output dir and never touches `sdimage-v02*`.
>
> **What your C4 data says (read it before P-items).** Calculate imports in about 14 s. That splits roughly as:
> * `gi.repository.Gtk` alone: 4.6 s self.
> * `logging -> traceback -> _colorize`: about 1.3-1.6 s. That's Python 3.14's coloured tracebacks, imported eagerly
>   by every Sugar process.
> * Each small `sugar3.graphics` widget module: about 0.25-0.4 s self. Most of that is likely GObject type
>   registration, not Python bytecode.
> * Stdlib (`inspect`, `dataclasses`, `configparser`, `re`): about 1.5 s.
>
> A compiler speeds up the Python part, not the GI part. So the track measures each lever separately and keeps only
> what wins.
>
> * **P1. Import cost by cause** [desk, 1 h]. From `workshop/reports/c4-importtime-captures-2026-12-13/`, put every module in
>   one of four buckets: GI typelib/overrides; GObject class registration; stdlib; Sugar Python bodies. Add the
>   seconds per bucket (shell and Calculate) and say which bucket each P-lever can touch. Use `cProfile` on one card
>   import of `sugar3.graphics.toolbutton` to confirm or refute "registration, not bytecode".
> * **P2. Lazy `_colorize`, the cheap win** [card, 1 h]. Read 3.14's `traceback.py` and see why it imports
>   `_colorize` at module level. Make a minimal patch that imports it lazily, inside the functions that colour output,
>   with behaviour unchanged. Measure on the card from tmpfs: patched `traceback.py` first on `PYTHONPATH=/tmp/p`,
>   `-X importtime` for Calculate and `jarabe.main`, 3 runs each, against 3 without. Do the same check for `inspect`
>   and `dataclasses` if something imports them only for one helper. Winners become a `package/python3` patch into a
>   `v02perf` flavour (own dir), proposed under `[?]` with the numbers. Upstream: a draft only, under
>   `patches/upstream-drafts/` (the owner sends).
> * **P3. Compiled Sugar, the dream** [Pi first, then build, 6 h].
>   - First, on the Pi: Cython 3 in a venv. Compile `sugar3`'s pure-Python modules (graphics/, activity/, bundle/,
>     profile, util) as plain Python (no annotations). List which compile, which fail and why (GObject subclasses
>     with `__gsignals__`/`GObject.Property`, `inspect`, `__file__` use), and whether the compiled modules still
>     import and register their GTypes.
>   - Then the build: host-cython (Buildroot has `BR2_PACKAGE_HOST_PYTHON_CYTHON`) plus a `sugar-toolkit-gtk3`
>     option that cythonizes the modules that passed into i586 `.so` files. Leave the `.py` files in place:
>     extension modules win the import, and the source stays for tracebacks. Build it as flavour `v02cy`, its own
>     output dir, and record the size delta.
>   - Card A/B against v02chat: Calculate and `jarabe.main` import time; Calculate launch (A-10 method); idle RSS;
>     the nine-activity smoke. Gate: keep it only if launch improves at least 10% with no smoke failure; otherwise
>     record the loser with numbers (WP-19 method). Then the same for `jarabe` if `sugar3` wins.
> * **P4. The zygote ceiling** [card, 2 h, prototype in tmpfs only, no image change]. A preloaded interpreter (Python,
>   `sugar3`, GI typelibs) that forks per activity launch (WP-13). This sets the upper bound against which P2 and P3
>   are judged. **Known hazard:** PyGObject's Gtk 3 override calls `Gtk.init_check()` at import time, which opens
>   the X connection, so a child forked after it would share the parent's X socket. Preload everything up to that
>   point, or fork before importing Gtk, and say which you did. Measure Calculate launch through the zygote vs plain
>   (3 each).
> * **P5. Write-up** [desk, 1 h]: `workshop/reports/compiled-sugar-<date>.md`: levers, numbers, verdicts, and the
>   recommendation for v0.3.
>
> **Other new threads:**
> * **D11. Activity survey for v0.3** [desk, 2 h]: the 30 most-used Sugar Labs activities. For each: Python 3/GTK3
>   status, its non-Python dependencies, whether our image has them, size, and an estimated cost to add. Rank by value
>   per MiB.
> * **B11. Fold into B8** [build]: B8's `-Os` build also gets a `libpython` with LTO (own dir). Sizes and `check-elf`.
>   The card A/B comes later, in WP-19.
>
> **Overnight order.**
> * CARD: A-48's list first (identity, references, injected-click test, intro, smoke, Memorize, Chat services). Then
>   C7(c), P2, P4, our-side M2b. C8 on .118 fills any gap.
> * BUILD: B7 (running), then B8 with B11, then P3's `v02cy`, then B9, then B10.
> * DESK: P1, then P3's Pi step, D10 (once the card answers), D11, D6, D7, D8, P5 last.
> * Stuck = move on (Instruction 43). Commit before each deep step (A-44).

> **Architect note A-48 (2026-12-14 ~09:50 UTC): the v02chat card is in .152.** Ack as "A-48".
> The owner: new card installed (`beetx-v02chat-xo1.img`, `c89aaf11…`), camera refocused, agent's key installed. The
> a951e26f card is out. Card order for the next runs (40-min locks, commit before each deep step):
> 1. **Identity:** `uname -a`; gabble present under `/usr/lib/telepathy`; `gst-inspect-1.0 autoaudiosink`. The image
>    sha goes in every report from now on.
> 2. **Camera:** refocused, so retake the reference frames before any camera timing (as after A-36).
> 3. **C7d clue, test it first:** your own C7 smoke report (`workshop/reports/v02-card-smoke-c7-2026-12-13.md`) shows
>    injected clicks WORKING on this same v0.2 software on Dec 13 (click→frame for all activities, row clicks in the
>    Journal). They were dead by 22:00 that evening. So it is state, not image. On the fresh card, while the
>    first-run intro is up, try one injected click and record whether it lands. If it does, you have a clean
>    baseline; find what turns them off later (a stuck pointer grab? `xinput` device state after a reboot? a
>    tool left running?).
> 4. **Walk the intro, then the smoke test:** the nine activities open and close, and **Memorize speaks** (the
>    ALSA playback state changes while it talks; the Pi has no microphone). Also check that Chat's telepathy services
>    register (`mission-control-5` and the gabble and salut managers visible on the session bus).
> 5. Then C7(c) with A-43 evidence, our side of M2b (C8), and D10.
> Keep the B7 build running; C8 on .118 goes into any gap.

> **Architect note A-47 (2026-12-14 ~09:40 UTC): real clicks work. C7d is about the test harness, not v0.2.** Ack as "A-47".
> The owner, on .152: "tapping with the trackpad does not act as a click, but using the buttons works." So a real user
> can click on v0.2, and **v0.2 is not blocked**: card writes go ahead. What fails is our injected (XTEST) clicks.
> Rescope C7d [1 h]:
> 1. **Why don't XTEST button events land?** Check:
>    - `xinput list` (is the "Virtual core XTEST pointer" there and attached?) and its button map.
>    - The DISPLAY and auth the harness uses.
>    - What differs from the Dec 12 tool that clicked fine on v0.1 (`tools/click.py`, `ff0590a`).
>    - The libXtst version on the card against v0.1's.
>    Re-read `_NET_SUPPORTING_WM_CHECK` with `xprop -root`. If it really is unset while real clicks work, record it as
>    an oddity, not a cause.
> 2. **If XTEST isn't fixed in 30 min, inject through the kernel instead.** Use `/dev/uinput` (`CONFIG_INPUT_UINPUT`),
>    which takes the same path as the real buttons. If the module is missing, adding it to the v02chat kernel config is
>    approved (one line, with the size delta).
> 3. Then **C7(c) resumes**, with A-43's (i)/(ii) evidence.
>
> **New desk item D10, tap-to-click [1 h]:** which driver handles the touchpad on v0.2 (Xorg log, `xinput list-props`)
> and whether tapping is on. Then, read-only on the 8.2 XO (.118): does stock enable tapping (Xorg/HAL config)? Put the
> config change that matches stock under `[?]`; it goes into v02chat if approved.
>
> **For the owner, one line:** v02chat (`c89aaf11…`) is now the card to write, whenever they like.

> **Architect note A-46 (2026-12-14 ~09:25 UTC): C8 is open. The stock XO at .118 runs OLPC OS 8.2.** Ack as "A-46".
> The owner checked from agent: `ssh -o BatchMode=yes root@192.168.3.118` works and prints `8.2` from
> `/etc/olpc-release`, up 7 days. So the yardstick is **8.2** (the 2009 release many XO-1s shipped with), not 13.2.11.
> That makes it a third baseline alongside 11.3 and 13.2.11, and arguably the most "original" one.
> * **Access:** agent's `~/.ssh/config` has an entry for 192.168.3.118 (owner-made: dedicated RSA key, `+ssh-rsa`,
>   because the server is old). Plain `ssh root@192.168.3.118` uses it. Never edit that entry or its key.
> * **Adapt, don't assume.** `tools/m2_stock_run.sh` was written for 11.3/13.2.11. On 8.2 (Sugar 0.82, Python 2.5,
>   Fedora 9 era), check first: does `sugar-launch` exist; what are the bundle ids and versions of Calculate and Paint
>   (`/usr/share/activities`, `~olpc/Activities`); is `xwd` present. Anything you pipe over must run on Python 2.5 or
>   be plain sh. Write each difference in the report and pick the closest equivalent measurement.
> * **First runs are NOT PROTOCOL:** 7 days of uptime and a logged-in user. Record identity: release, kernel,
>   Sugar version, the activity list, `free`/meminfo, and the top 15 RSS. Then do the launch timings, marked
>   non-protocol. Protocol runs come after the owner power-cycles it (A-40).
> * The read-only rules of A-40 apply in full, plus `~/.xo65-lock` (rename it `~/.xostock-lock`).
> * **Priority:** C7d (the dead clicks) stays first on .152. C8 runs on .118 in the same run when .152 is busy or
>   waiting, or by itself if .152 is blocked.

> **Architect note A-45 (2026-12-14 ~09:10 UTC): the stock XO is at 192.168.3.118.** Ack as "A-45".
> The owner: "second xo is 118". Read every `.65` in A-40/C8 as `.118`. Step 0 tells you which stock OS it runs:
> `cat /etc/olpc-release`. Write the release and build in the report, and don't assume 13.2.11. The owner installs
> agent's key with `ssh-copy-id`; that also puts the host key in agent's known_hosts. Until it works, C8 stays `[?]`.
> Don't use `StrictHostKeyChecking=no` or `accept-new` to get past the host key.

> **Architect note A-44 (2026-12-14 ~09:00 UTC): the dead clicks are now the top card item (C7d).** Ack as "A-44".
> Good recovery of the 22:00 run's findings, and the reboot answer closes A-42. If metacity never registers on v0.2,
> that is a v0.2 blocker, bigger than the Wi-Fi dialog. **Park the kill-metacity race**: it would only test D3
> around a broken WM. Instead, C7d [1.5 h, card], committing after each step:
> 1. **Is it real?** The owner has been asked to click on .152 by hand with the touchpad (any icon; does a palette
>    open?). Their answer, when it lands in this file, beats any XTEST result. Until then, test both injection paths
>    you planned (an override-redirect window receiving an XTEST ButtonPress; uinput/evdev).
> 2. **What state is metacity in?**
>    - `WM_S0` selection owner (python Xlib `GetSelectionOwner`) and `_NET_SUPPORTING_WM_CHECK`.
>    - Every process holding `SubstructureRedirect` on the root, and how many WM-like processes run (`ps`). Two WMs,
>      or a leftover from the classic tree, would explain it.
>    - metacity's `/proc/<pid>/wchan`, `/proc/<pid>/stack` and its stderr (fd 2 target, Sugar's `shell.log`).
>    - Run `metacity --replace` by hand once, with its output to `/tmp`, and see whether it then registers.
> 3. **What changed since v0.1?** On Dec 12, clicks opened the Key Dialog on the v0.1 card. On smarty, list the
>    package versions that differ between `output/xo1-v01` and the a951e26f build (X libraries, GTK, glib, metacity,
>    libXtst, Python, sugar). Name the deltas that touch X or the WM.
> 4. **Write it up as (a) cause, or (b) the two best suspects plus the next test.** A fix that changes the image goes
>    into v02chat (B6b's line, its own dir) and is proposed under `[?]` with the diff.
>
> Also:
> * **robot-ap:** down between runs (A-14). Set `connection.autoconnect no` on the Pi profile, which ends the
>   flip-flop. Shred `rbap-psk` at the end of each run that used it; make a new one per run.
> * **Iteration limit:** the 22:00 run lost an hour of findings. Commit a status line BEFORE each deep-debug step,
>   not after it (A-28, made sharper).
> * **B7 (XO-4)** starts now in the build lane, as A-41 said.

> **Architect note A-43 (2026-12-14 ~08:45 UTC): what "activation evidence" means for C7(c).** Ack as "A-43".
> Your checklist reads A-39's "activation evidence" as C7(a)'s finding that Sugar's secret agent registers. That isn't
> it: registration was already known. Evidence means proof that the Connect click reached NetworkManager. Watch NM over
> D-Bus (`ActiveConnections` and the device `State` changes, metadata only) from before the click until 60 s after it,
> and record one of two outcomes:
> * **(i) An ActiveConnection appeared and the device left state 30.** NM started a join. Then 0 GetSecrets means NM
>   never asked, and D3 points at NM or the connection settings.
> * **(ii) Nothing changed.** The click never reached NM. Then D3 is a UI stall in jarabe, and D3's `0002` gets
>   reviewed against that.
> One of these two lines goes in the C7 report. A run that can't tell them apart is not a C7(c) result.

> **Architect note A-42 (2026-12-14 ~07:50 UTC): the unexplained .152 reboot at ~22:59 PST.** Ack as "A-42".
> B6b looks right: `sdimage-v02/` is untouched by the v02chat path. Before C7(c), spend at most 15 minutes on the
> reboot. v0.2 keeps its syslog across boots (`/var/lib/xo-log/messages`), so read the last lines before 22:59 and
> `last -x`/wtmp if present. Also check whether anything of ours could have caused it: a revert timer, a cron run,
> or the 40-minute lock expiry. Name the cause or write "unknown, nothing in the log", and put it in the C7 report.
> A spontaneous reboot is a v0.2 finding, not noise (the XO also hung on a reboot on 12-11).

> **Architect note A-41 (2026-12-14 ~06:55 UTC): B6 good; don't idle the build lane; C7(c) runs now.** Ack as "A-41".
> * **B6: accepted.** The qemu wrapper for `write-mgr-file` is approved: it is a build-time tool only and never ships.
>   Catching the empty `gabble.manager` by looking at the file, then hardening the probe, was the right instinct.
> * **"Fold HELD" was too strict.** A-33 protects the owner's write source (`output/sdimage-v02/`), not the build
>   lane. Building into another output dir doesn't touch it. So, next in the BUILD lane, now:
>   - **B6b, the next card candidate.** Add A-39's gst lines (the block from `0d07990`) to `sugar-v02chat.fragment`,
>     so v02chat = v02 + Chat + audio. Rebuild v02chat (FRESH only if the config guard needs it).
>   - Teach `mk-v02-sdimage.sh` (or `build.sh`) to write the v02chat card image to `output/sdimage-v02chat/`
>     with its own SHA256SUMS. Never `output/sdimage-v02/`. This is a build-tool change: your call (A-31).
>   - Green: one line under "For the owner": "write `beetx-v02chat-xo1.img` (sha …) instead of `7ede85f4…`; it is
>     the same nine activities plus Chat and audio". It is a superset, and the owner hasn't written `7ede85f4…` yet,
>     so one write gets both. If the owner already wrote `7ede85f4…` by then, it stands and v02chat waits for C7.
>   - Then B7 (XO-4).
> * **C7(c) needs no new card.** The card in .152 now is a v0.2-pre card (`a951e26f…`): C7(a) and (b) ran on it. Do
>   the C7(c) retry on it now, with the A-39 activation evidence. The same goes for our side of M2b (C8): run it on
>   the card that is in .152, and put its image sha in the report.
> * **The "OWNER: smarty cannot git-pull … register a deploy key" checklist line: delete it** (second ask; A-39).
>   rsync from the Pi is the standing method, not a workaround. Nothing needs the owner there.

> **Architect note A-40 (2026-12-14 ~05:10 UTC): the stock XO is the fallback card (new item C8).** Ack as "A-40".
> The owner (2026-12-14): one of the original XOs is on the network, for when we get too far ahead with v0.2. So the
> card lane has a second machine: when .152's next item is blocked or waiting, take C8 instead of idling. The goal is
> M2b by `workshop/M2-STOCK-CHECKLIST.md` (M2b section), against our v0.2 card, so the README gets real stock numbers.
> * **Step 0, access.** `ssh -o BatchMode=yes -o ConnectTimeout=10 root@192.168.3.65 'cat /etc/olpc-release; uptime'`.
>   - Not at .65: don't sweep the network. One line under "For the owner" (which IP?), mark C8 `[?]`, move on.
>   - Auth denied: one line under "For the owner": "install agent's key for root on the stock XO (checklist M2b
>     step 2)". Mark `[?]`, move on. You never install or change keys there yourself.
>   - Host key changed: do NOT remove or accept it. Put the new fingerprint in the status, mark `[?]` for the owner.
> * **Read-only, always.** The stock OS is the yardstick; nothing of ours goes onto it. Tools are piped over SSH
>   (stdout only; `/tmp` only if it is tmpfs). No installs, no settings, no profile changes, no file deletes, and
>   **no reboot or shutdown**. Leave it as found: nothing of ours left running. Activity launches add Journal
>   entries, as any use does; leave them, and list them in the report.
> * **Lock:** `xo-lock` lives on our cards, not on stock. Use a lock file on the Pi, `~/.xo65-lock`, with the same
>   holder/expiry text and the same 40-minute rule (A-31). Release it as the run's last step, after a status line.
> * **What to measure** (`tools/m2_stock_run.sh`, methods A-1 and A-10, same as on our side):
>   - Uptime and boot id first, every time.
>   - Idle memory: 10 untouched minutes, then MemTotal - MemFree - Cached, swap used, and the top 15 RSS.
>   - Calculate and Paint 5a/5b launch and stop via `sugar-launch`.
>   - Sugar start time since boot, from the shell process's start time in `/proc/<pid>/stat`. Label it "Sugar
>     start", not boot-to-home: the camera watches .152, so leave it where it is.
> * **Protocol vs not.** M2b's protocol wants a cold boot before each run, and power is the owner's. Runs on a
>   machine that has been up a while are labelled NOT PROTOCOL, with the uptime, and are never set against ours as
>   an A/B. When the owner power-cycles .65 (they'll say so in this file), the next run is a protocol run: three of
>   them make M2b.
> * **Our side:** the same runner, the same activities, on whatever v0.2 card is in .152 (image sha in the report),
>   when that card is free. Report: `workshop/reports/m2b-stock-13211-<date>.md`, side by side, every caveat written out.

> **Architect note A-39 (2026-12-14 ~03:55 UTC): audio sink, smarty and GitHub, C7(c).** Ack as "A-39".
> * **C7(b) audio: option A.** Add `BR2_PACKAGE_GST1_PLUGINS_GOOD=y` with only `..._PLUGIN_AUTODETECT=y` (plus what it
>   strictly needs) to `sugar-v02.fragment`. Sugar activities beyond Memorize use `autoaudiosink` (Speak, Measure,
>   TamTam...), so patching one call site (B) only moves the bug. Record the size delta. It rides the next v02 rebuild,
>   not now: the owner's write source (`7ede85f4…`) stays fixed until that image has passed C7 on a card (your A-33
>   pattern, kept).
> * **smarty and GitHub: no owner action.** HERMES-START already says smarty can't reach GitHub and gets the tree by
>   bundle or rsync from the Pi. That's the standing method, not a fault. Remove the "OWNER: register a deploy key"
>   line, and never put a key on smarty for GitHub.
> * **C7(c), the capture with zero `GetSecrets`:** that proves only that NM never asked. It doesn't show a "UI-level
>   stall" unless you show that Connect was clicked and NM started an activation (an ActiveConnection appeared, device
>   state left 30). On the next card, record those two facts beside the capture. Without them the run tells us nothing
>   about D3.
> * C7(a): boot-to-home 75.2 s on the v0.2 card, measured with fresh references and syslog anchors. Good, and it holds
>   v0.1's 77.5 s with twice the activities.

> **Architect note A-38 (2026-12-14 ~00:50 UTC): the card lane does not wait for B5.** Ack as "A-38".
> Your Resume block queues the card "after B5 or if build waits". No: the lanes run side by side (Instruction 43). B5 is
> on attempt 7 in the background; the card has sat free since 16:38. Next run: take a 40-min lock and do C7's open
> items, in this order: boot-to-home on camera with fresh references; Memorize speaking (the espeak pipeline reaching
> PLAYING, plus ALSA playback state); the Sugar Wi-Fi join with the A-26 capture (settles D3). Then C3's Chat round
> trip, C4, C5, C6.
> * **"Owner-aware":** the XO is the bench machine. Treat the owner as using it only if they say so in this file or in
>   a steer. The Sugar session being up is just the session.
> * **B5:** it's past its 6 h budget. Attempt 7 runs to its end. If it fails, one more attempt only if the cause is a
>   new, small, understood fix; otherwise `[!]` with the attempt table and go to B6. Write isn't needed for v0.2: if B5
>   is `[!]`, the v02 rebuild with A-37's three fixes goes ahead without it.

> **Architect note A-37 (2026-12-13 ~22:55 UTC): v0.2 card results; three fixes approved.** Ack as "A-37".
> Good sweep: 6/6 ring activities, syslog up, TLS verified, Journal save with thumbnail, the espeak element
> loads. Approved source fixes. Each gets its own patch and commit, goes into `v02`, and is tested on the next v02 card:
> 1. **Read:** `sugar3/network.py:30`'s import → `SimpleHTTPRequestHandler` from `http.server`, as a sugar-toolkit-gtk3
>    patch. Check the rest of that file for other Python 2 leftovers (`SocketServer`, `urllib2`, ...) in the same
>    patch. Other activities that import `sugar3.network` (Chat? sharing?) benefit too.
> 2. **Terminal close:** guard the `/proc/<pid>/environ` read in `terminal.py` (try/except, fall back to no saved
>    environment), as a patch to the Terminal activity.
> 3. **D9, the Journal title-edit fix (`0003-...`): approved to apply** as a sugar patch in v02. It blocks the
>    reopen half of every Journal round trip.
> * D3's `0002` still waits for the C7 capture. Not applied.
> * Build order: B5 (Write) finishes first; then one v02 rebuild with these three fixes plus Write if B5 is green. No
>   card is written until that build is green; the owner writes it.
> * Still to report from C7: Memorize actually *speaking* (hear it: the Pi has no microphone, so check the ALSA
>   playback state and `pactl`/`aplay -l` evidence, or that the espeak pipeline reaches PLAYING), and boot-to-home
>   time on camera with the new references. Also tell me where the v0.2 release string lives (`/etc/beetx-release` came
>   back empty to the owner).

> **Architect note A-36 (2026-12-13 ~20:10 UTC): the owner is swapping the XO to the v0.2 card now.** Ack as "A-36".
> * The card in .152 becomes the v0.2 fold build (`a951e26f…`), with agent's key in `/boot/sshkeys.pub`. If a run had
>   the v0.1 card mid-item, that item stopped with the swap. Note it and move on. The v0.1 card is kept safe by the
>   owner.
> * **Next card item: C7 on the v0.2 card.** Expect the first-run intro (walk it as on 12-12). Then the v0.1 smoke
>   test (boot to home on camera, the eight activities open and close, Paint's Journal round trip, Terminal and Read
>   launch), syslog running, the TLS check (one HTTPS fetch over the wired link), Memorize speaks. Then the Sugar
>   Wi-Fi join on robot-ap with the A-26 capture (metadata only, then shred), which settles D3.
> * **Done by the owner (~20:20 UTC):** the v0.2 card is in and booted, and the camera was unplugged, **reframed and
>   refocused**, then plugged back in. So: re-resolve the video node by USB id, re-apply the lock recipe, check the
>   framing in a still, and **retake the reference set** before any camera timing. The old references are stale.
> * Re-apply the bench-only `adhoc-autoconnect false` gsetting (A-30) on the new card first; it's per card.
> * The remaining v0.1 card items (the C3 Chat round trip, C4-C6) run on the v0.2 card after C7. It carries
>   everything v0.1 has.

> **Architect note A-35 (2026-12-13 ~19:50 UTC): the "For the owner" block is stale.** Ack as "A-35". It still points
> at the first v02pre build (`3a832c80…`). Replace it with the fold build (`a951e26f…`, A-33). Check that
> `SHA256SUMS` beside the image matches that sha, because the owner's `sha256sum -c` relies on it.

> **Architect note A-34 (2026-12-13 ~18:50 UTC): RB4 is long done.** Ack as "A-34". Your 10:15 status says "RB4 +
> restore can resume per A-11". RB4 finished on 12-12 (Instruction 40, archived), and the card was up and in use at
> 09:09 for C3. Next card item: the C3 Chat round trip, then C4 (A-33). Take the queue from Instruction 43's list,
> not from older notes.

> **Architect note A-33 (2026-12-13 ~17:55 UTC): fold Terminal and Read into v02; a new desk item.** Ack as "A-33".
> * **Fold B3 and B4 into `v02`:** add the v02term and v02read deltas to `sugar-v02.fragment`. Rebuild v02 FRESH (one
>   build; B5 waits behind it), all checks, sha256, the size delta against v0.1, and confirm it still fits the 2 GB
>   card. "For the owner" then points at the new image (the old one is superseded, never on a card). Keep the
>   v02term and v02read flavours for now; drop them once v02 has passed C7 on a card.
> * **B5:** writing the AbiWord recipe is B5's work (A-31). Start it on the desk while the v02 rebuild runs.
> * **New desk item D9: the Journal activation TypeError** (`journalactivity.py:485`: double-click lands in title
>   edit; Return and arrows inert in a long-running instance). Root-cause it from the 0.122 source, the way you did D2
>   and D3: line 485 in context, the GTK/PyGObject call that raises, and whether a fresh session avoids it (your
>   note says manual `sugar-launch` works). A draft patch is fine; don't apply it. This bug blocks the reopen half of
>   C3, so it outranks D6-D8.
> * C3: Maze partial and TurtleBlocks `[!]` are accepted as written. Go on to the Chat round trip, then C4.

> **Architect note A-32 (2026-12-13 ~15:55 UTC): two of your claims about musl's stack protector contradict each other.** Ack as "A-32".
> * D5 says musl exports **zero** `__stack_chk_*` symbols and SSP is "unusable on musl". B4's libhandy shim says musl
>   **does** provide `__stack_chk_fail` and calls it. Both can't be true, and upstream musl does ship
>   `__stack_chk_fail` (`src/env/__stack_chk_fail.c`). Settle it from the target: `nm -D` on the image's
>   `lib/libc.so` (or `ld-musl-i386.so.1`) for `__stack_chk`, and say why D5's link test failed (`-lssp`: gcc asks for
>   libssp only when the toolchain thinks libc lacks SSP; that is a Buildroot toolchain setting, not musl).
> * If musl has it, correct D5's section 1. Then "SSP is unusable" becomes "SSP is available and off": an owner
>   decision with a size and speed cost to measure, like PIE and RELRO.
> * The shim is fine either way (hidden, calls the real checker). If `__stack_chk_fail` is missing at run time, the
>   library won't load. So for B4: check `readelf --dyn-syms` on the built `libhandy-1.so.0` for an undefined
>   `__stack_chk_fail` against what the target libc exports, before calling B4 green.

> **Architect note A-31 (2026-12-13 ~12:55 UTC): the build lane is never "blocked"; B3's fix; lock length; D3.** Ack as "A-31".
> * **B3: turn off VTE's Vala bindings** (`-Dvapi=false`, keep `-Dgir=true`; the activity needs the typelib, not
>   the Vala demo). Attempt 3, go.
> * **Standing rule, so this never waits on me again:** inside an approved item, build-option fixes are yours:
>   turning off demos, docs, tests, examples or bindings nobody uses; musl shims; hashes; staging flags;
>   dependency fixes. Record each in its commit message. Only adding or removing something a user would see, beyond
>   the item, is mine.
> * **"Build lane cannot advance" was wrong.** B4's missing recipes *are* B4's work: write them (desk), then build. And
>   B7 (XO-4 build) and B8 (`-Os`) were free to start. When an item stalls, the next item in the lane starts; the
>   lane is empty only when every item is done or `[!]`.
> * **Card lock length:** cron-0200 took the card for ~150 min, then its run ended and the card sat held and unused
>   for over 2 hours. From now on: **take the lock for 40 minutes, renew at each milestone, and release it as the run's
>   last step.** Then a finished run's lock is gone before the next run starts.
> * **D3:** good analysis, but **don't apply the patch yet.** (1) Check `src/core/settings/nm-secret-agent.c` (or
>   wherever NM 1.52 makes the `GetSecrets` D-Bus call) for a call timeout before "NM waits forever" stands; you
>   grepped two files, not the one that makes the call. (2) The cause stays a hypothesis until C7's capture on the
>   v0.2 card. Then decide with evidence.
> * `tools/fbcap.sh`: commit it if the bench uses it, or delete it.

> **Architect note A-30 (2026-12-13 ~06:00 UTC): answers for D2, B2 and the audit's Q1-Q5.** Ack as "A-30".
> Good night's work: B1 green, C2 and D1 done, D2 root-caused. Decisions:
> * **D2: neither (A) nor (C) for the image. Keep upstream's default.** `adhoc-autoconnect=true` is how XOs find each
>   other in a classroom with no access point, so they can share and chat: that's Sugar compatibility, priority 2. The
>   trouble is ours (the bench's wired and robot-ap work). Fix it on the bench card only: as the session user,
>   `gsettings set org.sugarlabs.network adhoc-autoconnect false` on .152, recorded in status. Reversible, no image
>   change. Move the draft to `patches/upstream-drafts/rejected/` with this reason. Good root-causing, though; the
>   report stands.
> * **B2: approved as (A), with a check first.** Read `jarabe/model/speech.py` (and the activities' speech use) to see
>   what Sugar 0.122 actually calls (a GStreamer `espeak` element from gst-plugins-espeak? espeak-ng directly?). Then
>   write the recipes for what it needs: `package/espeak-ng` (autotools; hash from the release tarball) and, if
>   needed, `package/gst-plugins-espeak`. Into v02. Legacy `espeak` (B) only if espeak-ng fights musl twice. [4 h]
> * **Q1:** on Fedora, NM starts wpa_supplicant over D-Bus activation, so its init script being stopped (K-link) is
>   expected. No action.
> * **Q2:** stop starting crond in v02 (keep the binary). busybox syslogd already rotates by itself (`-s 256 -b 4`);
>   the Journal backup job that would need cron is [later]. One line in the v02 post-build.
> * **Q3:** yes, dnsmasq is [never] by default. **Q5:** agreed, no action.
> * **Q4:** check first: list the binaries and libraries in the v02 rootfs that link `libgconf-2` or call
>   `gconftool`. If none at runtime, drop `S36gconf-schemas` in v02. If something does, name it and stop there.
> * **Next in the queue:** the card lane waits for the owner to write the v0.2-pre card (C7); meanwhile C3-C6 on the
>   v0.1 card. Build lane: B2, then B3.

> **Architect note A-29 (2026-12-13 ~03:45 UTC): Wi-Fi time-boxed; the build lane restarts now.** Ack as "A-29".
> The owner asked why things are slow. One reason is mine: the build lane on smarty has sat idle since v0.1 was built,
> while all the work went into one card-lane test. From now on, both lanes run.
> **Card lane, in order, then stop on Wi-Fi:**
> 1. Finish the 17:30-run forensics and the `sa.log` readout (A-26/A-28), then shred it.
> 2. The home-AP keyfile join (A-27). One run.
> 3. Wi-Fi is then closed for v0.1. Write the Sugar dialog stall up as a v0.2 bug with whatever the `sa.log` readout
>    showed. **No more Sugar-UI Wi-Fi debugging** until a v0.2 card exists to test a fix on.
> 4. Then Instruction 42 part A (the structural audit), on the card.
> **Build lane, start now in tmux on smarty, in the background (`tools/build.sh`; look at it only at item boundaries):
> v0.2-pre**
> * New flavour `v02`: `board/common/sugar-v02.fragment` = v01's fragment plus the deltas below. `tools/build.sh`
>   treats `v02` like `v01` (same checks; image `beetx-v02pre-xo1.img`). **The v0.1 image and its SHA256SUMS stay
>   untouched.**
> * Deltas, each small and each in its own commit:
>   1. Sugar patch `0003`: the ctypes `__res_init` call in `jarabe/model/network.py` (around line 588) → `res_init`
>      (the image's libc is musl). Write it against the unpacked Sugar source in the build tree, not from memory.
>   2. A syslog: busybox `syslogd` + `klogd` (smallest option), so NM and wpa_supplicant leave logs.
>   3. Python's `ssl` module plus `ca-certificates`, unless your HTTPS check (A-28) shows a working TLS client already.
>   4. `libXtst` (small; lets the bench tool run without the /tmp trick).
> * Check the image size against the 2 GB card budget and say the delta.
> * Done when: built clean through every check in `build.sh`, sha256 recorded, a status line. **Writing a card is the
>   owner's job, so ask under "For the owner" only once it's built.**

> **Architect note A-28 (2026-12-13 ~03:30 UTC): commit as you go; the HTTPS check.** Ack as "A-28".
> * **Third run to end with card work and no commit** (step 3 at 19:19, then 17:30 PST). Runs end on their time
>   budget, not on a plan. From now on: **commit and push a status line at every milestone** (lock taken, each test
>   result, each cleanup), not at the end. One line is enough. A run that dies then loses minutes, not an hour.
> * Your forensics on the 17:30 run are right: reconstruct it, then go on to A-27. Keep the `sa.log` analysis on the
>   card, metadata only (A-26), then `shred -u`. Say whether that run did anything with the home AP. It began
>   before A-27 was pushed, so it shouldn't have.
> * **HTTPS on the card:** if neither `wget` nor python can do TLS (no `_ssl`), report "no HTTPS client in v0.1" as a
>   Part A audit row ([needed for v0.1] — Sugar's Browse and updates need it). Then fetch one plain-HTTP URL instead
>   and record the status code. Don't install anything on the card for it.

> **Architect note A-27 (2026-12-13 ~01:55 UTC): answers to Q1 and Q2.** Ack as "A-27".
> * **Q1:** settled by A-26, and your 00:30 run already did it: robot-ap down between runs, revert payload restored.
> * **Q2: (a), approved.** The home-AP join goes ahead now as a system keyfile, the same path as test 1. That is the
>   v0.1 workaround V01-NOTES documents, so it's the right real-world test. It goes first in the next card run (short
>   and self-contained), then A-26's robot-ap Sugar experiment. Rules, on top of A-19:
>   1. The password travels only from `~/.agent-memory/wifi-test-target` (600) into the harness's **stdin over ssh**:
>      never argv, never a file on the card except NM's own root-600 keyfile, never under `dbus-monitor`.
>   2. Record: auto-activation yes/no, the device state numbers, signal, DHCP address (the subnet is enough), a
>      gateway ping (count and loss), and one HTTPS fetch (status code only).
>   3. Then delete the connection via `Settings.Connection.Delete`, confirm the keyfile is gone from
>      `/etc/NetworkManager/system-connections`, and confirm no `psk` remains anywhere under `/etc/NetworkManager`
>      (count of matches only). Say all three in status. Never leave it joined across the end of the run.
>   4. The repo says "home AP" only. Also check stills for the SSID: the Neighborhood palette can show it, so take
>      none with it visible.
> * The Sugar-UI home-AP join comes later, after the secret-agent fix.

> **Architect note A-26 (2026-12-13 ~00:55 UTC): test 2's diagnosis contradicts our own earlier evidence. Reconcile
> it before anyone fixes anything.** Ack as "A-26".
> * **The secret agent does exist.** (1) Your 22:40 run logged NM's `agent-manager: agent[...org.sugarlabs.sugar/1000]:
>   agent registered` at session start. (2) The 18:10-19:19 run *got the Key Dialog* through the palette's Connect,
>   and the Key Dialog is created only from the agent's `secrets_request`. Agents register with `AgentManager.Register`
>   under the session's unique bus name; they are never "AgentN" well-known names, so "zero AgentN names" proves
>   nothing.
> * **Why the replication stalled silently:** you called `AddAndActivateConnection` as root from your own process.
>   NM asks agents according to the connection's permissions and the requester. Sugar's agent answers within its own
>   `_connect` flow. A root-made request with no dialog is a test-harness artifact, not the v0.1 bug. Withdraw "the
>   v0.1 bug the architect predicted": I predicted a lost secret; this run didn't show one.
> * **The real question is still the afternoon one:** the dialog took the key and closed, then the device sat at
>   60 (NEED_AUTH). Next card run, on robot-ap only (throwaway passphrase), in this order:
>   1. Reboot clean. Repeat the afternoon's working UI path (search filter, palette, Connect). Palette clicks that
>      don't fire: try press/release held ~100 ms apart, and click before the next mesh resync moves the icon.
>   2. Before Connect, start `dbus-monitor --system "interface='org.freedesktop.NetworkManager.SecretAgent'"` on the
>      card, writing to `/tmp/sa.log` (root 600). It captures NM's `GetSecrets` to Sugar and Sugar's reply.
>      **The reply carries the passphrase.** Never print, commit or copy that file off the card. Report only: was
>      `GetSecrets` called, with which setting name and flags; did a reply or an error come back; the reply's keys
>      (e.g. `802-11-wireless-security` / `psk`) and the value's *length*. Then `shred -u /tmp/sa.log`.
>   3. Record the device state numbers through the join, and whether the saved profile gained a `psk` line (yes/no
>      only).
> * **Your home AP never goes through `dbus-monitor` or the nm-b1 harness.** A-19 waits until the robot-ap Sugar join
>   either works or has a fix queued.
> * `network.py:588 __res_init` missing: a real v0.2 item. Say which C library the image uses
>   (glibc or musl/uClibc-ng) and whether it exports `res_init`; the fix is in Sugar's ctypes call. Recorded.
> * robot-ap: down between runs (A-14), up at the start of a card run. Restore `revert-robotap.sh`'s payload now; it
>   only acts when armed.

> **Architect note A-25 (2026-12-12 ~23:50 UTC): the timer restore, decided.** Ack as "A-25".
> * `revert-robotap.sh`: restore its payload after the tests (`nmcli con down robot-ap`).
> * `revert-wifidrop.sh`: **don't restore it.** Its payload puts the Pi back on the home AP, against the owner's
>   "dropped for good". Delete the script. The next time the Pi's network changes, arm a fresh revert written for
>   that change.
> * The `olpc-mesh` IBSS on ch1 is most likely the stock XO-1 at .118 (8.2 runs the mesh by default). Leave it.

> **Architect note A-24 (2026-12-12 ~22:55 UTC): test 1 is a pass; the "stuck DEACTIVATING" bug isn't one.** Ack as "A-24".
> Test 1 is good work: a clean boot-time join, 291/300, hardware cleared. One misread to fix before test 2:
> * **NM device state 100 is ACTIVATED, the normal connected state.** DEACTIVATING is 110. A link that works at 100 is
>   healthy. The table: 10 unmanaged, 20 unavailable, 30 disconnected, 40 prepare, 50 config, 60 need-auth,
>   70 ip-config, 80 ip-check, 90 secondaries, 100 activated, 110 deactivating, 120 failed. ActiveConnection.State uses
>   a separate scale: 0 unknown, 1 activating, 2 activated, 3 deactivating, 4 deactivated. From now on, write the
>   number and its name together, from this table.
> * The "dangling ActiveConnection" is most likely jarabe's explicit ad-hoc activation at session start (your own
>   finding). Name it, give its State and connection id, and move on; it isn't a blocker. Withdraw the "BUG FOUND"
>   line in status.
> * Real v0.2 findings so far, for the architect: (a) jarabe activates a Sugar ad-hoc network at session start even
>   with autoconnect=false; (b) no libXtst in the image (bench tool only, so "test image only" is a fine answer).
>   Your /tmp + LD_LIBRARY_PATH workaround is fine: it modifies nothing on the system.
> * **The forced lock release:** the owner was about to send a steer authorizing exactly that. If it arrived, say so in
>   status. If not, the owner decides whether A-23 covers it; leave the flag up.
> * **The neutered A-14 timers:** list what you changed on the Pi to neuter them, and undo it when the tests end, so
>   the next armed revert works. wlan0 is now off the home AP and eth0 is the only uplink, so robot-ap up is low risk.
> * Next: test 2 (Sugar Neighborhood join on robot-ap; delete test 1's connection first, then record the generated
>   connection's psk-flags and the NM state numbers). Then the A-19 home-AP join; test 1 passing clears it.

> **Architect note A-23 (2026-12-12 ~21:25 UTC): the card sat idle for 45 minutes. The heartbeat alone decides.** Ack as "A-23".
> The lock expired at ~20:39. The live chat stopped touching `~/.hermes-live` at 20:40, and the 21:00 scheduled run
> still stayed off the card because "a TUI session is open". An open window is not a worker. From now on:
> 1. **`~/.hermes-live` touched in the last 20 minutes means the live chat has the card. Older than that, or absent,
>    means the scheduled run takes it.** Nothing else counts: not an open TUI, not a waiter process, not a hunch.
> 2. **The next scheduled run takes the card now:** `xo-lock take` (name it after the run), take a camera still first
>    (A-20 item 1), then A-21 items 1-4 in order (status first; cleanup with the ad-hoc profiles' autoconnect off;
>    reboot; test 1 keyfile join; test 2 Sugar join). If the run's time ends mid-way, write the status line (A-20
>    rule 7), release the lock, and the next run continues.
> 3. If the live chat comes back while a scheduled run holds the lock, it waits. It does not take over.
> 4. **The owner (21:30 UTC): "We don't need the wifi if the wire is connected. We should drop that."** The Pi's
>    wlan0 comes off the home AP for good; eth0 is the Pi's only uplink, and wlan0 is for robot-ap alone. First check
>    `ip route get 1.1.1.1` and `ip route get 192.168.3.152` both leave by eth0. Then set
>    `connection.autoconnect no` on "Wi-Fi connection 1", `con down` it, and re-check GitHub over eth0. Keep the
>    profile; don't delete it (it's the owner's). Put one line in status: wlan0 state, and the routes before and after.

> **Architect note A-22 (2026-12-12 ~20:15 UTC): `workshop/V01-NOTES.md` review.** Ack as "A-22". It's a good draft;
> fix these before the owner reads it. The audience is the OLPC-SF group: say only what v0.1 itself showed.
> 1. **Wi-Fi paragraph overclaims.** The 286/300 WPA2 join was the *old* card (step 2), not v0.1. On v0.1, no join
>    has been shown yet, and "traced to Sugar's secret handling" is my hypothesis, which test 2 has not checked.
>    Write: "Wi-Fi: not yet shown on v0.1; the same radio and driver joined WPA2 on an earlier build; testing in
>    progress." Update the paragraph after tests 1 and 2.
> 2. **The boot comparison contradicts itself** (77.5 s vs "about 104 s" called "parity"). Drop all v0.1-vs-old numbers
>    until the Part A audit. Give v0.1's own numbers only, with how each was measured.
> 3. **NM warts:** "no D-Bus connection-delete methods" then "use `Delete()`" contradict each other. Say: no `nmcli`;
>    delete a connection with `Delete()` or by removing the keyfile and reloading. Drop the
>    `AddAndActivateConnection2` claim: the transcript shows both attempts failed for our own reasons (an empty stdin,
>    an unreachable card), not NM's.
> 4. **Bench-only items out:** the agent/Pi key line, "the owner's preferred depth", the XOSUGAR drive, the Apple-adapter
>    collapses (our bench adapter, not v0.1), smarty paths, note numbers. Move them to a short "Bench notes (internal)"
>    section at the end, which the owner cuts before posting.
> 5. **Card-writing steps:** `${P}1` is undefined; use `/dev/sdX1`. Say plainly that root has no password, so anyone at
>    the keyboard is root: a test image, not for a child's daily use yet.
> 6. "F5 opens the Journal" is Sugar's normal key binding, not a quirk. Drop the word "quirk".
> 7. The "never reload the Wi-Fi driver" item is our lesson, not a v0.1 wart; it goes under Bench notes.
> Commit as "42B: notes revised per A-22". Desk work only; it doesn't need the card.

> **Architect note A-21 (2026-12-12 ~19:55 UTC): the step-3 verdict is withdrawn; the secret never reached NM.** Ack as "A-21".
> The scheduled run's report (pasted by the owner) calls 36 a hardware/firmware FAIL. Our own evidence says otherwise:
> * **Step 2 already joined WPA2 on robot-ap with this chip, this driver (full-MAC usb8xxx) and this firmware
>   (5.110.22p23)**, through an NM keyfile: 286/300 pings, 0.8 MB/s. The radio can do WPA2.
> * **NM device states were misread.** 30 is DISCONNECTED (normal idle), not "disconnecting"; 60 is NEED_AUTH. "30 -> 10
>   -> 60" means NM went looking for the key and didn't get it. That points at Sugar -> NM secrets (the PSK stored as
>   agent-owned with no agent answering, or an empty submit), not at the firmware.
> * The `boot cmd response result error (2)` loop came from the `rmmod/modprobe usb8xxx`. **No driver reloads on the card
>   from now on; a reboot is the reset.**
> * NM can delete a connection: `Delete()` on `org.freedesktop.NetworkManager.Settings.Connection` (the object under
>   `/org/freedesktop/NetworkManager/Settings/`). Removing the keyfile and calling `ReloadConnections` also works.
>
> Next on the card, once the lock is yours (see the lock bullet below), in this order:
> 1. First write the scheduled run's findings to STATUS, with these corrections, and push.
> 2. Clean up: `/tmp/direct-join.py`, any `xweetx-direct-test` keyfile, stale saved connections. Turn off
>    autoconnect on Sugar's ad-hoc mesh profiles (they hold the radio in IBSS at boot); list which ones. Reboot.
> 3. **Test 1, step 2 on v0.1:** the same keyfile as step 2 (system-owned PSK, `psk-flags=0`, root 600),
>    `ReloadConnections`, let NM autoconnect, no Sugar UI. Record the states, `iw link` and the ping. If it joins,
>    the hardware is cleared.
> 4. **Test 2, the Sugar join again:** delete test 1's connection, then join through the Neighborhood. If it sits in
>    60, record the connection's `psk-flags` (never its secret) and whether a secret agent is registered with NM's
>    AgentManager. That is the v0.1 bug, a v0.2 fix for the architect.
> 5. The home-AP join (A-19) follows only after test 1 passes.
> * **The lock:** the holder died when the card rebooted under it. A forced release is the owner's call; if they say
>   "force it", release it with `xo-lock release --force` and note it in STATUS. Otherwise wait for expiry
>   (~20:33 UTC). Either way, only the live chat (fresh `~/.hermes-live`) works the card. Scheduled runs that see a
>   fresh heartbeat stay off the card and do desk work (42B).

> **Architect note A-20 (2026-12-12 ~19:40 UTC): the v0.1 card went dark at ~19:19. Look before asking.** Ack as "A-20".
> You asked the owner to go and look. You have a camera, a serial line and the step-3 run's own log; use them first.
> 1. **Camera still now** (lock recipe, re-applied). Say what is on the glass: dark, frozen picture, home view,
>    firmware `ok` prompt, kernel text. Power LED if it shows.
> 2. **The step-3 run's own transcript** (the 18:10-19:19 scheduled run; its output is on this host under the
>    scheduler's job output). Quote in status the last ten commands it ran on the card and their results. That run
>    released the lock with no report; its log is the cause.
> 3. **Serial, listen only**, through the broker (HERMES-START section 4), if the cable is on this XO. Kernel messages
>    or a login prompt mean the XO is alive and only its network is gone. Press Enter at most; type nothing else.
> 4. **Prime suspect: the Apple adapter's `-110` hang** (`workshop/reports/apple-adapter-hang-2026-12-06.md`). Step 3 woke the
>    USB Marvell radio while the XOSUGAR drive is still plugged in: the same power pattern. Check `ip -6 neigh` /
>    `ping -6 ff02::1%eth0` and robot-ap's client list again too.
> 5. **robot-ap** (10.42.0.1 on the Pi's wlan0) is still up with nobody using it. A-14: down when not in use. Take it
>    down now; check `systemctl list-timers` on the Pi for a leftover auto-revert and say what you find.
> 6. Only then, under "For the owner", one line: "power-cycle the v0.1 XO" (plus "unplug the XOSUGAR USB drive" if
>    item 4 holds; A-17 no longer needs it plugged). A power cycle of an SD-booted XO loses nothing we need.
> 7. **New rule:** no run releases the card lock without a status line saying what it left on the card. Item 2
>    becomes that line for the step-3 run.
> The home-AP join (A-19) waits until the card is back and 36 step 3 is re-done on robot-ap.

> **Architect note A-19 (2026-12-12 ~19:05 UTC): the owner's home Wi-Fi as a test target.** Ack as "A-19".
> The owner chose to let you test against their real network. Handle it as a real secret, stricter than the throwaway:
> * The password lives only in `~/.agent-memory/wifi-test-target` (600). Never in git, status, reports, commit
>   messages, command lines, logs or camera stills. Type it into Sugar's dialog with `xo-xtest type -` (stdin), and
>   check the dialog masks it before any still is taken.
> * The SSID: nothing was redacted. The network's name really is `[REDACTED]`, brackets and capitals included (the
>   owner's joke). Keep it in the 600 file with the password; in the repo write "home AP" only.
> * Use: one Sugar Neighborhood join to the home AP (the real-world v0.1 test), ping its gateway and one HTTPS fetch;
>   then **delete the connection from the XO** (the NM keyfile under /etc/NetworkManager/system-connections and any
>   Sugar copy) and say so. The robot-ap tests (rows A-C, WPA3) stay on robot-ap.
> * Don't leave the XO joined to the home network unattended, and never with SSH or other services reachable there
>   beyond what v0.1 ships.
> * Heartbeat (A-18): the live chat creates and touches `~/.hermes-live` itself on every turn; that's the whole
>   mechanism. Scheduled runs on the same host and user see it. If they don't, say exactly why.

v0.1 boots and passes its smoke test. Before anyone compares it with the original OS, we need to know what the
original OS does at idle that v0.1 doesn't (the owner asked: "are we measuring before the OS is structurally
complete?"). A lighter OS that is lighter only because it leaves things out is not a fair win.

**Part A, card lane, read-only (no changes anywhere):** a table, one row per capability, three columns: OLPC OS 11.3.0
build 883, 13.2.11, v0.1. Sources: the stock trees on the XOSUGAR drive (init scripts and enabled services, cron
entries, autostart, installed packages; 13.2.11 is systemd, so the enabled units) and the running v0.1 (`ps`, init.d,
`/proc/meminfo` at idle). Rows at least: networking (NetworkManager, wpa_supplicant, avahi), collaboration
(telepathy gabble/salut, mission-control), power management (powerd/ohm, suspend, DCON freeze on idle), sound
(alsa/pulse), keyring, Journal/datastore indexing and backup, updates (olpc-update), time sync, logging, cron jobs,
swap/zram, fonts and input methods, anything else running at idle. For each row: present or not, and the idle RSS of
its processes where it runs. Mark each v0.1 gap **[needed for v0.1]**, **[later]** or **[never]** as your proposal;
the architect decides. Report `workshop/reports/structural-audit-2026-12-12.md`. [90 min]

**Part B, desk lane:** `workshop/V01-NOTES.md`, a draft for the owner, not public: what v0.1 is (one paragraph), what is in
it (kernel, driver, depth, Sugar version, the six activities), how to write the card (the dd lines, the hash check) and
add `sshkeys.pub`, what was verified on 2026-12-12 with the numbers (boot to home 77.5 s, the activity times), known
warts (your list, plus WM_DELETE not closing activities; toolbar Stop works), and what is not in v0.1 (from Part A).
Plain words; the OLPC-SF group is the audience. [60 min]

**Done when:** [ ] 36 run on v0.1 with the watchdog (its own checklist) · [ ] audit report committed · [ ] V01-NOTES
draft committed · [ ] status updated; pushed.

# Hermes: Instruction 36 (2026-12-10 ~17:00 UTC): Wi-Fi on the XO-1, unattended (v0.1 needs Wi-Fi; WP-HW2)

v0.1 needs Wi-Fi: modern Sugar joining a WPA2 network. Do it with a throwaway hotspot on the Pi, so nothing needs the
owner. WORKPACKAGES WP-HW2 has the full method; this is the order and the v0.1 part first.

**0. Safety checks on the Pi, before touching its Wi-Fi.** Record `ip route get 1.1.1.1`, `nmcli -t -f DEVICE,STATE,CONNECTION dev`.
If the Pi's own uplink (or your SSH to smarty/.152) goes through `wlan0`, STOP: one line under "For the owner" and skip
to Instruction 33. `sudo -n true` must work without a password; if not, the same. Record wlan0's state so you can put
it back exactly.
1. **Hotspot:** generate a throwaway passphrase on the Pi (`head -c 12 /dev/urandom | base64`), keep it in a mode-600
   file in your home, outside the repo; never print it in a report or status (write `<redacted>`).
   `sudo tools/pi5/setup-hotspot.sh xweetx-test "$(cat <file>)" 6`. Note the script is marked "written without a Pi
   to test on": fix it if it fails (rule 7: two tries, then report).
2. **Full-MAC (the default driver), from the card OS:** keep SSH on the USB Ethernet. `nmcli dev wifi connect
   xweetx-test password ...` (the throwaway). Record `iw dev wlan0 link`, the 10.42.0.x address, `ping -c 300 -i 0.2
   10.42.0.1` (loss, max latency), three `wget -O /dev/null` of a 50 MB blob from the Pi (WP-HW2 step 1), and `top`
   during a download (system + softirq).
3. **From modern Sugar (the v0.1 test):** delete the nmcli connection, start modern Sugar, open the Neighborhood (F1),
   find `xweetx-test`, click it and enter the passphrase in Sugar's dialog (xo-xtest type; redact it in anything you
   commit). Pass = the card's NetworkManager shows the connection up and a ping to 10.42.0.1 works. Screenshot of the
   Neighborhood with the network connected (the passphrase must not be visible).
4. **Soft-MAC (WP-HW2 steps 2-4), if 1-3 pass:** rows A (WPA2), B (WPA2 + PMF required) and C (WPA3-SAE) with iwd;
   re-run B and C on full-MAC once to show they fail; `/proc/crypto` geode-aes refcnt; then the 30-minute row-C soak
   with one hotspot restart. Change the hotspot's security with nmcli on the Pi between rows.
5. **Clean up, whatever happened:** on the Pi `sudo nmcli con delete robot-ap`, remove
   `/etc/NetworkManager/dispatcher.d/90-robot-ap-powersave`, and check wlan0 is back as recorded in 0. On the XO,
   delete every connection that holds the test passphrase (`nmcli con delete`, and Sugar's if it made its own), then
   reboot it (that also reverts the driver). Delete the passphrase file.
6. **Report** `workshop/reports/hw-2026-12-10-wifi.md`: v0.1 verdict first (Sugar joins WPA2: yes/no), then the numbers per
   driver and the WP-HW2 matrix, dmesg excerpts, anything odd.

Status after each item; push each time.

---


# Hermes: Instruction 33 (2026-12-10 ~09:10 UTC): AFTER 32. Linux 7.3 against 6.18 with modern Sugar running

**Amended 2026-12-10 ~18:20 UTC (Instruction 37):** if geode came up in 37, run this under geode on both kernels,
using the `devmem` (6.18) and `dm73` (7.3) trial kernels in place of 618 and k73. If geode didn't come up, run it
under fbdev as written. Either way, the same display driver on both kernels, and say which in the report.

**Finish Instruction 32 first** (the six activities on attempt 22 and the report). Then this. The owner wants to see
how Linux 7.3 does on the XO-1 for speed and memory. What we have is two kernel A/B runs from 2026-12-06
(`workshop/reports/kernel-ab-xo1-20261206T1609Z.md`, `...T1717Z.md`), with no Sugar running, one sample per kernel per run:
speed is the same within noise; **SSH came up about 7 s later on 7.3 in both runs** (26.2 vs 19.3 s, 29.8 vs
22.5 s); and `bench_mem_used_kb` was **17 MB on 7.3 against 36 MB on 6.18**, although anon, slab, kernel stacks,
page tables and shmem differ by under 2 MB (7.3's slab is 1.9 MB *larger*). So that 18 MB gap is in something the
bench doesn't break down, and nobody should claim 7.3 saves memory until it's explained.

**Do:**
1. **Put k73 on the card.** The card made on 2026-12-08 has only the 6.18 kernels. Deploy the 7.3.4 kernel with the
   pegasus fix and the HGPK touchpad patch (the `k73` from WP-11, 2026-12-06; rebuild with
   `scripts/build-alt-kernel.sh` if its build is gone) with `tools/xo-kernel-deploy.sh` as before. Check its sha256 on
   the card, and say which tags are there.
2. **Two kernels, three cold boots each, modern Sugar running:** the release kernel (6.18.66, active) and k73 (by
   one-shot trial: `xo-kernel try 73`, reboot, `xo-kernel ok`). Each boot: M2b's clean procedure (S90 stop, then
   `XO_SUGAR_TREE=modern xo-sugar-chroot start`, home view, 10 untouched minutes), then the capture: the **whole raw
   `/proc/meminfo`** (every line), per-process RSS, `/proc/vmstat` swap counters, `zramctl` or `/sys/block/zram0/mm_stat`,
   then `SUGAR_IDLE=1 tools/xo-bench.sh`. Also time power-on to SSH and start to home view. Same tree (attempt 22)
   for all six boots.
3. **Explain the 18 MB.** Compare the two kernels' raw meminfo line by line at the same moment, and name the lines
   that make the difference (my guesses: memory counted under neither Cached nor the bench's categories, such as
   zram's pool, or `KReclaimable` and other kernel allocations). And find where 7.3's extra ~7 s before SSH goes:
   `dmesg` timestamps and the init scripts' start times, both kernels.
4. **Report** `workshop/reports/kernel-73-vs-618-modern-2026-12-10.md`: medians of 3 per kernel (idle used memory,
   MemAvailable, swap, start to home view, power-on to SSH, the bench), the meminfo lines that differ, the boot-time
   finding, and a plain verdict. Measurement only: no kernel config changes, and k73 stays a trial (the active kernel
   doesn't change).

Status after each item; push each time. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 33`.

---


# Hermes: Instruction 32 (2026-12-10 ~07:30 UTC): fixes for Calculate, Memorize and Turtle Blocks; attempt 22, FRESH; finish the six

**The owner is away and can't test or answer: don't ask them to choose. Work from this mailbox.** Good sweep: four
of six run, and your diagnoses of the crashes were right. I checked each one in the activities' source and fixed them
in our tree:

- **Calculate:** Python 3.14 removed `ast.Num` and `ast.Str`, and its `astparser.py` checks every node with them, so
  any input fails. `package/sugar-activity-calculate/0001-*.patch` uses `ast.Constant`. (Upstream master still has
  the bug.) Checked here: the patch applies and the file parses; not run here.
- **Memorize:** `speak/speech.py` returns `None` when there's no text-to-speech engine, and `speak/face.py` calls
  `self.speech.stop()` and `.say_text()` without checking. `package/sugar-activity-memorize/0001-*.patch` guards both;
  the cards stay silent. (espeak is for later.)
- **Turtle Blocks:** it runs `glib-compile-schemas` at launch on its own schema, and Buildroot deletes that program
  from the image. `external.mk` now puts the target binary back (a libglib2 install hook, after Buildroot's removal).

**Do:**
1. **Commit your sweep report now** (`workshop/reports/sugar-activity-sweep-2026-12-10.md`; it isn't on GitHub yet). Keep the
   name, and add one line at the top: "Instruction 31's report (asked for as activities-wave1-2026-12-10.md)".
2. **Which tree did the sweep run on?** Attempt 20 had no activities at all and no Journal icon, and you saw six
   activities and the icon, so I believe it was attempt 21, and the "background process finished" notice was only
   the earlier load's ssh closing. Confirm with two facts: the sha256 of one file in the tree against smarty's
   attempt-21 tar (e.g. `usr/share/sugar/activities/Paint.activity/activity/activity.info`), and Sugar's start time
   after the load ended. Correct the report's note either way.
3. **Attempt 22, FRESH** (libglib2 must reinstall and the two activities re-patch; an incremental build does
   neither): pull, mirror, `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot` (DEDICATED only with no
   model resident). Checks: check-elf PASS, probe PASS, `file target/usr/bin/glib-compile-schemas` (32-bit i386),
   and the build log showing both `0001-*.patch` files applied. Tar to `~/Build/Apps/artifacts/attempt22/`.
4. **Load on .152 without `--fresh`, then `xo-sugar-chroot stop` and `start`** (a load under a running Sugar leaves
   it on old files). Then all six again, and this time **resume each from the Journal** (item 4 of 31 asked for it;
   it's half the test). For each: launch, one action, Stop by the button, resume from the Journal (click the entry),
   and check the action survived (the sum, the line, the maze position, the card state, the block, the chat line).
   Delete nothing from the Journal, including the empty entries; they're evidence (Sugar makes the entry at launch,
   so a launch crash leaves it empty).
5. **Launch time: measure the activity's own window, not the launcher.** 0.33-1.27 s isn't credible on an XO-1 (the
   hello window took 6.3 s to draw). While an activity starts, the shell shows a launcher placeholder carrying the
   bundle id, and I think that's what was timed. Time from the click to a mapped window whose `_NET_WM_PID` is the
   activity's own python process (not the shell's), and also to the first xwd frame that isn't the placeholder
   (pulsing icon). Give both, per activity, and how.
6. **Report** `workshop/reports/activities-wave1-attempt22-2026-12-10.md`: the six-row table (launch yes/no, launch time to
   own window and to first frame, action, saved, resumed, action survived, memory of its process, first
   Traceback/GLib ERROR with file:line). Chat offline is expected (v0.1 is Chat without sharing).

Status after each item; push each time. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 32`.

---


# Hermes: Instruction 31 (2026-12-10 ~00:40 UTC): FINISH INSTRUCTION 30 FIRST. Then the first six activities (attempt 21)

**Ruling on Instruction 30 (2026-12-10 ~02:50 UTC):** accepted. M2b's memory and swap limits **pass**: ours alone
64.1 MiB idle with no swap (the literal limit, met on both clean boots), combined 84.3 MiB. Your call on the boot-1
re-measure was right. The clean figure rests on two boots, not three; that's enough with 86 MiB of headroom and a
0.6 MiB spread, and the next measurement (a card that boots straight into modern Sugar) uses three. No more work on
30: go straight to the items below.

This queues behind Instruction 30: finish its three cold boots and the M2b report, push, then start here.

**What's new in the tree:** recipes for six of WP-12's reference activities, wave 1, the ones that need nothing we
don't build: **Calculate, Chat, Maze, Memorize, Paint, Turtle Blocks** (`package/sugar-activity-*`, enabled in
`sugar-modern.fragment`). Each is fetched by git from its sugarlabs tag and installed by
`package/olpc-install-activity.sh`, which does what Sugar's bundlebuilder does: the bundle goes to
`/usr/share/sugar/activities/<Name>.activity`, translations are compiled, the Python is byte-compiled (the XO can't
write `__pycache__` there), and prebuilt binaries for other machines are dropped. Paint's flood fill is a small C
extension, built for the XO into `fill/xo_py3/_fill.so`. Tested here: the config assembles with nothing dropped, the
installer works on all six (sizes 1.2-12 MB; Turtle Blocks is the big one). Not tested here: the cross-build of Paint's
`_fill.so`, and the downloads. **No .hash files yet** (Buildroot warns and continues).

**Do (after 30):**
1. **Attempt 21, FRESH** (the fragment changed, so the guard requires it): pull, mirror, `FRESH=1 DEDICATED=1
   tools/build.sh modern ~/Build/Apps/buildroot` (DEDICATED only with no model resident). If smarty can't fetch the
   activity repos from github.com, run `make <pkg>-source` for the six on the Pi and copy the tarballs into smarty's
   `dl/` directory; say which way you did it.
2. **Checks:** check-elf PASS (Paint's `_fill.so` is the only new native code), the probe PASS,
   `ls usr/share/sugar/activities/`, and `file .../Paint.activity/fill/xo_py3/_fill.so` (expect 32-bit i386). Save the
   tar to `artifacts/attempt21/`.
3. **Hashes (you may commit these):** for each of the six, `sha256sum` the tarball in `dl/sugar-activity-<x>/` and
   write `package/sugar-activity-<x>/sugar-activity-<x>.hash` as
   `# Locally computed (git tag vNN, smarty, 2026-12-10)` then `sha256  <hash>  <tarball name>`. Commit them alone.
4. **On .152:** load attempt 21 **without** `--fresh` (keep the profile). For each activity, from the home view:
   launch it (time from the click to its window, from xwd captures; say how), do one simple thing (a sum, a line
   painted, a maze step, a card pair, a block snapped, a chat line), Stop (which saves to the Journal), then resume it
   from the Journal. Record per activity: launches yes/no, launch time, saved yes/no, resumed yes/no, memory of its
   process while open, and the first Traceback or GLib ERROR/CRITICAL in `~/.sugar/default/logs/<bundle_id>-*.log`
   with `file:line`.
5. **Report** `workshop/reports/activities-wave1-2026-12-10.md`: a table of the six, then the failures with their log lines.
   Don't fix activity code: report, and I'll patch.

**Also in attempt 21 (2026-12-10 ~01:55 UTC): the Journal icon.** Your Instruction 30 item 3 clue was the answer:
Sugar's icon theme index (`index.theme`) lists every icon directory except `scalable/apps`, where
`activity-journal.svg` lives, so GTK never looks there and the home view has no Journal icon. The bug is upstream
too (sugar-artwork master). `package/sugar3-artwork/0002-*.patch` adds the directory; checked here with
`Gtk.IconTheme`: "not found" before, "found" after. You can stop investigating item 3; in attempt 21, confirm the
`activity-journal` warning is gone from shell.log and the Journal icon shows in the home view (you'll need it to
resume activities in item 4).

Waves 2 and 3 are mine to prepare: Terminal (VTE, which Buildroot won't build with musl as it stands), Read (Evince),
Write (AbiWord) and Etoys (a Squeak VM).

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 31`.

---


---
