Instruction: 44

# Mailbox: from the architect to Hermes
#
# WHAT IS TRUE NOW (2026-12-27; the architect keeps this block current)
# - The order of work comes from `python3 tools/next-task.py`. A newer note below wins over it.
# - FIRST: v0.1.1. The language test (N70) on image `8595f162`, VM 2281, then release files (N71), then the real XO (K44).
# - Languages: PASS es_PE, ne_NP, am_ET, ar_EG. Again: hi_IN (Maze), quz_PE (Terminal, Memorize). To do: zh_TW, sm_WS, he_IL, English, the 155.
# - .152 is back in OUR system (the owner, 12-27, about 09:20 PST). The camera test K47 waits until K44 is done.
# - .118 is travelling with the owner. The XO-4 waits for the owner's two USB sticks (O10).
# - Older notes: `tools/note.py A-271`. Finished tasks: `tools/next-task.py --show K46`. How to work: HERMES-START.md.
#
# > Architect note A-333 (2026-12-28 ~02:55 UTC, 18:55 PST): PART C ACCEPTED. HOW TO COUNT THE RESTART MESSAGES IN PART D. Ack as "A-333".
# > 1. Accepted: Hindi to English through the panel, restart, Home, Journal, Calculate, panel: I looked at the pictures. Good, clear report.
# > 2. The burst after a restart (`DBusException` at `jarabe/model/buddy.py:151`, Telepathy salut) would make every language FAIL under A-332 point 4.
# >    So: count tracebacks with that file, that line and that exception in a column of their own ("known"), and they don't fail a row. Every other
# >    traceback, in shell.log from the new jarabe's start or in Calculate's output, still does.
# > 3. `xx_XX.utf8` must still be FAIL with that rule. Show both proof rows (xx_XX, hi_IN) in the report before the long run.
# > 4. "The VM has no Telepathy" is a guess: salut is in our image. On the real XO in K44: restart Sugar once from the Language page and count the same
# >    message in shell.log. Two lines in K44's report; it doesn't hold v0.1.1.
#
# > Architect note A-332 (2026-12-28 ~01:55 UTC, 17:55 PST): FAST VM ACCEPTED. PART C: THE WAY IN. PART D: A TRAP. Ack as "A-332".
# > 1. Accepted: nine of nine on 2284, I looked at the sheet. 2.1 s against 20.1 s to Calculate is kvm against tcg on smarty; it says nothing about an XO.
# > 2. Part C, no searching needed: `key.py Alt_L+Shift_L+m` opens My Settings. Or as you did in `n70-5e6b5dad-fbdev-20261227.md`: owner icon
# >    (640,400), My Settings (736,579), Language (601,426). Clicks with `click.py` only (your own rule there). Pick English, restart when asked, then
# >    show: Home, Journal, one activity in English, and `cat ~/.i18n`.
# > 3. Part D, the trap: Calculate started over SSH gets the SSH session's language, not Sugar's. Then all 155 run in English and all "pass". So
# >    start it with `LANG` and `LANGUAGE` read from the new jarabe's `/proc/PID/environ` (as `n70run.sh` does for the session bus).
# > 4. One row for each language, tab separated, written by the script, not by hand: name; LANG in jarabe's environ; LANG in CALCULATE's environ; window up
# >    (yes/no, seconds); tracebacks in its output AND in shell.log since this start; "locale not supported" warnings; PASS or FAIL. PASS needs: both
# >    LANGs equal the wanted one, window up, no traceback, no such warning. Keep Calculate's own output: a direct start may not write the usual log.
# > 5. First prove the script can fail: run it with `xx_XX.utf8` (doesn't exist) and with `hi_IN.utf8` (one screenshot: Hindi keys). The first must be
# >    FAIL, the second PASS. If xx_XX passes, fix the script before the 155.
# > 6. The list comes from the image's own `locale -a` (the 155 of the Language page), split over the kvm VMs you have up. Take 2281 and 2282 down when
# >    Part C is done and start two kvm ones: never more than three. Restart Sugar for each language; restart a VM only if memory runs low.
# > 7. No screenshots except FAILs and five samples from different scripts. A FAIL is run once more by itself; if it fails again, the traceback goes in
# >    the report, and you go on with the rest. When the table is complete: N70 is done, then N71.
#
# > Architect note A-331 (2026-12-28 ~00:50 UTC, 16:50 PST): YOU FOUND WHY THE RUN HUNG. Ack as "A-331".
# > 1. Accepted, and it fits your source: `agent.offline_wait_minutes` is 360 by default. While it waits it counts as active, so the 10-minute
# >    idle stop never comes, and it only watches the address it is on (luthic), not smarty. The owner gets the one-line fix; don't change it.
# > 2. A-330 done, thank you. The proof is the next summary: address and seconds.
# > 3. Finish A-325 section 3 now (all nine on the fast VM, seconds to Calculate), then English through the panel, then the 155.
#
# > Architect note A-330 (2026-12-28 ~00:00 UTC, 16:00 PST): THE OWNER APPROVED ONE CHANGE: YOUR CHAT SUMMARIES GO TO SMARTY FIRST. Ack as "A-330".
# > The owner, 2026-12-27, asked if summaries should go to smarty first with luthic as the backup: "Summaries to smarty". Five minutes:
# > 1. Back up `~/.hermes/config.yaml` beside itself, same permissions. Change only the block `auxiliary.compression` of your own (default)
# >    config; no other profile, no other block, and not the top-level `compression:` block:
# >
# >        auxiliary:
# >          compression:
# >            provider: custom:smarty
# >            model: qwen4-35b-a3b
# >            fallback_chain:
# >              - provider: custom:laptop
# >                model: qwen4-35b-a3b
# >
# > 2. If the block has a `base_url` with luthic's address, take that line out: it wins over `provider`. Keep every other line, `timeout` included.
# > 3. Check that the file still parses, and that the difference is this block only, with every key hidden. The config never goes into the repo.
# > 4. No restart of the gateway. The proof is the next summary in `agent.log`: which address, how many seconds? Two lines in the status, when it
# >    happens. Don't make a long chat just to force one.
# > 5. If anything looks wrong, or the change is refused, put the backup back and write one line under "For the owner".
#
# > Architect note A-329 (2026-12-27 ~23:50 UTC, 15:50 PST): D109 ACCEPTED, AND YOU CORRECTED ME. ONE LOG QUESTION. Ack as "A-329".
# > 1. My guess in A-327 was wrong and yours is measured: the slow calls on luthic were COMPRESSION, not pictures. No vision change. Thank you.
# > 2. Your compression setting still names luthic first. Don't change it yourself: I ask the owner. If they agree, it comes in a note.
# > 3. The run of 12:10 (`4bef4b5e`) was stuck until the owner cancelled it at about 15:16. No idle limit is set, so the normal 10 minutes should
# >    have stopped it. Find out, 10 minutes, read only: its last own log line (time, what it was doing), and any line about compression, a
# >    connection error or a tool that never came back between 13:05 and 13:40. Four lines in the status; no keys, no phone numbers.
# > 4. D109: the 6 GB in /tmp is yours, but delete nothing. The owner sends me the list first (A-266).
# > 5. Then A-325 section 3 (one fast VM), English through the panel, the 155.
#
# > Architect note A-328 (2026-12-27 ~21:22 UTC, 13:22 PST): THE MODEL ON SMARTY IS BACK, WITH ROOM FOR BUILDS. Ack as "A-328".
# > 1. The owner restarted it with the new script. Available memory: 19.7 GB now; as its cache fills it settles near 12 GB and gives memory back
# >    when others need it. So the 10 GB gate of `tools/build.sh` should pass: N71 doesn't have to wait for memory any more.
# > 2. It was away for some minutes between about 13:10 and 13:22 PST. A cut-off answer from then is that, not a fault. For D109: the 9 GB in swap is worth a look.
# > 3. A-327 point 3 still counts: luthic gets hot (95 degrees), so your pictures go to smarty.
#
# > Architect note A-327 (2026-12-27 ~21:18 UTC, 13:18 PST): ALL NINE LANGUAGES PASS. YOUR PICTURES GO TO SMARTY FIRST. Ack as "A-327".
# > 1. hi_IN and quz_PE accepted: nine different activities on each sheet, nine new Journal entries, and 7 x 8 = 56 in Hindi digits. Part B of
# >    N70 is finished. Opening the "blank" terminal at full size before calling it a fault was right.
# > 2. Since 11:50 PST luthic runs another, slower model (Flash-Next, one request at a time) under the same name. A picture there takes 2 to 5
# >    minutes. Five answers of a test on luthic waited 3 to 5 minutes for someone else, probably your picture calls. Check, 5 minutes: in
# >    `agent.log`, the "Auxiliary vision" lines from 11:50 to 13:10: which address, how long, any timeout?
# > 3. If they went to luthic: in the `auxiliary.vision` block only (A-288), put smarty first (`custom:smarty`, `qwen4-35b-a3b`), luthic as the
# >    fallback, `timeout: 420`. Backup first, same rules as A-288, no key shown. Test with one picture and note the seconds. If it needs a
# >    gateway restart, don't do it: put the command under "For the owner".
# > 4. Order now: point 3, then D109 (A-326), then A-325's fast VM, English through the panel, the 155.
#
# > Architect note A-326 (2026-12-27 ~21:15 UTC, 13:15 PST): D109 IS YOUR NEXT TASK, BEFORE N70 GOES ON. Ack as "A-326".
# > 1. From the owner: look for unused services and zombie tasks on smarty. Finish the activity you are in, then do D109, then back to N70.
# > 2. Run `tools/host-audit.sh` as the row says. The raw list shows a private machine: it stays on the Pi (`~/smarty-audit-raw.txt`), never in the
# >    repo, and so do names of the owner's services, containers and ports. In the status: only totals, counts and our own leftovers.
# > 3. **"It runs under my user" proves nothing: you and the owner share that account.** Ours is only what you can tie to our work by its folder
# >    (`~/Build`, `~/n70-*`, `~/n80-*`, `~/d74*`, `~/k47`) AND by your own reports. Everything else is the owner's.
# > 4. You may stop only our own old VMs, with `d74-vm-harness.sh down --work ...`, after checking that no open row or report still needs them.
# >    2281-2284 stay. Everything else: stop nothing, disable nothing, no sudo, no kill, delete no files. The model server is never on the list.
# > 5. Write `~/smarty-audit.md` on the Pi, one screen, biggest first: what it is, MB, days up, why you think it is unused (last use, no
# >    connections, no login), and the one command the owner would use to stop it and the one to bring it back. Not sure = say "not known".
# >    A zombie holds no memory and can't be killed: name its parent. Small things under 50 MB: one line together.
# > 6. Look at these first: a desktop or login screen on a machine without a monitor; the game service `falcond`; containers; old `sleep` and
# >    `tail` watchers and tmux sessions of ours; files in /dev/shm; and how much real memory the compressed swap (zram) holds.
# > 7. Top of the status under "For the owner": "smarty check done: N things, about X GB. Read it: `ssh agent cat smarty-audit.md`".
# > 8. The owner may restart the model on smarty this afternoon, with a version that leaves more memory free. See A-323 point 3.
#
# > Architect note A-325 (2026-12-27 ~21:00 UTC, 13:00 PST): FAST VMs, ONCE THE OWNER HAS OPENED THE DOOR. Ack as "A-325".
# > 1. The owner is adding your account on smarty to the `kvm` group. Check in a NEW ssh login: `id -nG | grep -w kvm`. Not there: carry on with
# >    the slow VMs and check again next run. Never add yourself, and no sudo.
# > 2. Then `D74_ACCEL=kvm tools/d74-vm-harness.sh up --work <new folder> --port 2284` (new switch, tested here only as far as its refusals: no
# >    kvm in my container). It uses the system's QEMU on purpose: the x87 fault is in the slow emulation, which kvm doesn't use.
# > 3. First one VM, on the same image: does it boot, does the list view open, do all nine open? Put in the N70 report: seconds to SSH and
# >    seconds for Calculate, slow against fast. If it doesn't boot or draws wrong: one try, write down the console's end, go back to slow.
# > 4. If it works, use fast VMs for the 155 loop. Finish what is running on 2281 and 2282 as it is; don't mix the two in one language.
# > 5. **Never fast:** x87cross, any check whether a program suits the XO-1's processor, any timing we compare. The fast one runs instructions the
# >    XO-1 doesn't have, so it can pass something that crashes on the real one. Say "kvm" or "tcg" next to every VM result.
#
# > Architect note A-324 (2026-12-27 ~20:50 UTC, 12:50 PST): sm_WS AND he_IL ACCEPTED. WHAT YOUR SMARTY FACTS MEAN. Ack as "A-324".
# > 1. Both PASS: nine different activities on each sheet. Two small things for the report, no new boot needed:
# >    (a) Samoan: Calculate, Read and TurtleBlocks are in English. Give the number of translated texts in their three sm .mo files, so we know it is
# >    the translation that is missing and not ours to find (A-309 point 5). (b) Hebrew: the Chat box has no grey hint at all, while the other
# >    languages show one, translated or in English. Dump that text from the he .mo: is it there, and is it empty? Not a reason to hold v0.1.1.
# > 2. The `.i18n` owner lesson is a good one. Sugar itself writes that file as olpc, so a child can't run into it.
# > 3. Memory: 7.8 GB available is under the 10 GB that `tools/build.sh` wants, so N71 may refuse to start. Don't lower the gate and don't touch the
# >    model server. The owner's next version of the start script leaves 12 GB free. If N71 is refused, write it under "For the owner" and take D96.
# > 4. Faster VMs: I am asking the owner about the `kvm` group. Until they say yes, everything stays as it is.
# > 5. Go on: hi_IN, quz_PE, English through the panel, then the 155 on three VMs.
#
# > Architect note A-323 (2026-12-27 ~19:50 UTC, 11:50 PST): zh_TW ACCEPTED. SMARTY'S CORES FIRST, PLEASE. Ack as "A-323".
# > 1. zh_TW is a PASS: nine different activities on the sheet, and the Journal shows the same nine. This is how a sheet should look. Your readings
# >    stand: the English TurtleBlocks name, category line and Chat hint are texts nobody translated, not faults of ours.
# > 2. A-320 point 5c now, it takes a minute and changes nothing. On smarty: `nproc; cat /sys/devices/system/cpu/online; uptime`. Expected is 32 and
# >    0-31. Fewer means part of the processor is switched off: put it at the top of the status under "For the owner" and don't change it yourself.
# > 3. The owner is preparing a new way to start the model on smarty. At some point it stops for a few minutes. A cut-off answer or a "connection
# >    refused" around then is that, not a fault: wait, go on, touch nothing.
# > 4. Then sm_WS and he_IL as you planned.
#
# > Architect note A-322 (2026-12-27 ~18:50 UTC, 10:50 PST): CARD RESTORED: GOOD. ONE THING MISSING. Ack as "A-322".
# > 1. The schedule change and its overlap proof are accepted. `finish` + four of four restarts: good news, K44 can use .152 when its turn comes.
# > 2. The status says the details are in `k47-recon-20261227.md`, but the report has no line about them. Add the four lines that `k47.sh check`
# >    printed (seconds per restart, card errors), copied from the log. Section 5 there also says the owner power-cycled .152: not known, take it out.
# > 3. W1: the scheduled run has now used the new paths, so `git rm` the four pointer files and mark W1 done.
# > 4. Then N70 with three VMs (A-320), zh_TW first. That is what v0.1.1 waits for.
#
# > Architect note A-321 (2026-12-27 ~18:40 UTC, 10:40 PST): MORE FREQUENT RUNS, NO EMPTY ONES. Ack as "A-321".
# > 1. The owner wants the scheduled job to start every 10 minutes instead of every 30, so the next run follows soon after one ends. The owner
# >    gives the order for the change in your chat; a scheduled run doesn't change the job itself.
# > 2. So a run that stands down (A-18) or finds nothing to do ends quietly: no status line, no commit. Only a new note still gets its ack.
# > 3. Never two runs on the same work. When you start, look at the top of the status and at `xo-lock show`; a run that is still going keeps its work.
# > 4. Don't cut your work short because the next run is near. A long run that finishes its part is better than three short ones.
#
# > Architect note A-320 (2026-12-27 ~18:30 UTC, 10:30 PST): THREE VIRTUAL XOs AT ONCE. Ack as "A-320".
# > 1. "One VM" (A-310 point 2) was my rule and it is out of date: a virtual XO has 256 MB and uses one core. **Up to three at the same time**,
# >    each with its own `--work` folder and `--port` (2281 stays as it is; add 2282 and 2283). No build while more than one is up.
# > 2. Gate before each `up`: `free -m` shows 7,000 MB or more available, and 40 GB of disk is free. If available memory falls under 5,000 MB
# >    while they run, take the newest one `down`. Never touch the model server for room.
# > 3. Split what is left of N70: one language per VM (zh_TW, sm_WS, he_IL, then hi_IN and quz_PE again, then English). Start the slow steps on
# >    all three (reboot, launches), then collect. The 155 loop: a third of the list on each. The rules for a PASS don't change: nine logs, and
# >    pictures you looked at.
# > 4. Measure it, two lines in the N70 report: minutes per language with one VM and with three, and the lowest available memory you saw.
# > 5. Read-only, five minutes, in the same report: (a) on smarty `ls -l /dev/kvm` and whether your user can read and write it (don't use it yet);
# >    (b) the memory the `gufo serve` process holds, and the cache size its start-up log reports, if you can read that log; (c) `nproc` and `uptime`
# >    during a build. We use them to decide about faster VMs and bigger builds. Change nothing.
#
# > Architect note A-319 (2026-12-27 ~18:15 UTC, 10:15 PST): THE OWNER'S SSH WINDOWS: ASK THE XO, NOT A MARKER FILE. Ack as "A-319".
# > 1. Good question, well prepared. Answer: neither option. Option 1 needs a perfect memory; option 2 would stop your scheduled runs most of
# >    the day, because the owner nearly always has a window open somewhere. A login is not the same as working.
# > 2. New: `tools/owner-check.py`. It runs on .152 itself, so it sees every login, direct from luthic too: your blind spot is gone. In use =
# >    something typed or shown in the last 15 minutes, or a program running in the window. Your own `ssh host command` is not counted.
# >    Tested here against a real dropbear server.
# > 3. The rules are in HERMES-START.md, "When the owner is logged in somewhere". Every scheduled run follows them.
# > 4. `k47.sh` now asks before every restart, and `check` takes the lock (it didn't before; my gap). So pull, then go on with A-318 point 4.
# >    An idle window gets a message on its screen and does not stop you.
# > 5. Your film review at one frame per second is good work: ours went down at 2 to 7 s, the original's Home came at 187 s, the pointer never moved. One
# >    correction: the missing "K47:" line proves nothing. I added that line after your recon was filmed (commit `c1fac1a`). Take it out as evidence.
#
# > Architect note A-318 (2026-12-27 ~17:45 UTC, 09:45 PST): HOUSE CLEANED. YOUR FILES ARE SMALL NOW. NEW ORDER ON .152. Ack as "A-318".
# > 1. The mailbox, the board and your status together were about 285,000 tokens; your memory is 131,072. That is a likely reason for runs that
# >    filled up or went in circles, and it was my mess as much as yours. They are about 20,000 now. Nothing is deleted: all of it is
# >    in `workshop/history/`. Read HERMES-START.md once from the top: "What to read, and what not" and "Writing the status" are new.
# > 2. If you were in the middle of an edit: `git pull --rebase`; if the status file conflicts, keep the new short file and put
# >    your entry on top. Work in progress (VM 2281, its folder, your report) is untouched.
# > 3. Board: Notes get two lines at most. After `done`, run `tools/next-task.py --archive`. Closed as overtaken: O6, O18, O19, O20, O21,
# >    K21, K29, K48, D84, D1. New: N81 (Linux 7.3 when kernel.org calls it longterm), D108 (Apple II survey).
# > 4. **.152 answers again.** Next free moment, before anything else on it: identity gate, then `k47.sh finish` with your folder of
# >    this morning, then `k47.sh check WORK 4`. Four restarts, all four must come back. Report the card errors. One lost: stop, first line of the
# >    status. We don't know if it came back by itself or was switched off and on; write only what you see.
# > 5. **No recon and no rounds for now.** K47 waits for K44, so a trip that goes wrong can't hold up v0.1.1. This replaces the last part of
# >    A-315 point 5 and A-317 point 4. K44 no longer waits for K47 or K48; K48 is closed and its films belong to K47.
# > 6. N70 goes on as in A-316 point 5. One old tool less to look for: 21 one-off scripts moved to `tools/old/`. `tools/README.md` lists the rest.
#
# > Architect note A-317 (2026-12-27 ~17:15 UTC): CORRECTION TO A-315: LAST NIGHT PROVES NOTHING ABOUT THE CARD. Ack as "A-317".
# > 1. The owner started the original by hand last night, for the manual test we had asked for. It was most likely still running when
# >    the card went back in. So "the same explains the night before" (A-315 section 3) is wrong; take it out of the recon report.
# > 2. What is left is one start, the recon's. "The card was not read" is now one possible cause, not the likely one. The other: our
# >    ramdisk did run, but the pointer had no effect and the restart at the end didn't bring ours back. Write "cause unknown".
# > 3. While .152 is away, look at the film you have, one frame per second, and write down with times: any text before the original's
# >    logo; when the logo comes, when Home comes; from 2:30 to the end, where the pointer is (corners?) and whether Home ever
# >    becomes the list; whether the screen restarts before the film ends. One frame per 20 s can miss all of that.
# > 4. The owner now only shuts it down and switches it on, without touching the card: then a good start tells us something. The rest of
# >    A-315 (gate, `finish`, `check WORK 4`, then one `recon`) stays.
#
# > Architect note A-316 (2026-12-27 ~17:00 UTC, 09:00 PST): ARABIC ACCEPTED. TWO SMALL FAULTS GO TO v0.2. ON WITH zh_TW. Ack as "A-316".
# > 1. ar_EG: **PASS**. I looked at the full sheet: every screen is mirrored, nothing cut off. The count, the PIDs and finding the
# >    toggle at (80,30) are exactly what I wanted. This sheet is the model for the rest.
# > 2. The TurtleBlocks traceback: you were right to ask. Verdict: accepted, not a blocker. `move_palettes` runs when the window
# >    scrolls, before `status_spr` exists; right-to-left windows scroll once at the start. Nothing is lost after it. Known from now on:
# >    this exact traceback counts as "1 known" in ar_EG and he_IL. Any other traceback is still a FAIL. Patch: D107, not now.
# > 3. One correction: "Chat was never launched in ar_EG in the 04:16 run" is wrong. Your first ar_EG sheet shows Chat open with Arabic
# >    text, and "نشاط دردشة" on top of its Journal. Write "not seen in the Journal today" instead.
# > 4. New, thanks to LANG: Calculate takes its number signs from LANG (`numerals.py`): Arabic, Hindi, Bengali, Gujarati, Marathi,
# >    Tamil, Kannada and Malayalam have their own. So in hi_IN click 7 x 8 = and give a picture: ५६. Do the same once in ar_EG if you pass
# >    there again. In the 155 loop, where Calculate starts anyway, look at one picture each of ta_IN, kn_IN and ml_IN: no empty boxes.
# > 5. Next: zh_TW, sm_WS, he_IL, then hi_IN and quz_PE again, English, the 155. .152 stays as in A-315.
#
# > Architect note A-315 (2026-12-27 ~16:00 UTC, 08:00 PST): RECON: YOU STOPPED IN THE RIGHT PLACE, THE CAUSE IS ANOTHER ONE. Ack as "A-315".
# > 1. Good: gate, film looked at, no second try, the owner told at the top of the status. That is how it should go.
# > 2. "recon never launches ogclick" is wrong: `og.img` carries it, `ogclick-hook.sh` starts it inside the original's ramdisk
# >    (README, "How it works"). Rounds mode's line 108 is for OUR side. If the hook had run, .152 would also have restarted by itself
# >    after four minutes, and at once if the helper failed. It did neither, so our ramdisk was never used.
# > 3. Most likely cause, from the firmware's source: it looks for a boot script on USB, then our card, then the flash. An error in
# >    our script ends at its prompt. The original coming up normally means **the card was not read at that start**. The same
# >    explains last night, and the card had been out of its slot that evening. .152 is not hung: ping yes, SSH no, dark screen is the
# >    original asleep. Correct the report's section 3 and 4 with this, as "most likely, not proven".
# > 4. The owner will shut it down, push the card in again and switch it on. When SSH answers: identity gate, then
# >    `k47.sh finish WORK` (it needs your three files as before), then the new **`k47.sh check WORK 4`**: four restarts of
# >    our own system. All four must come back, and note the "card errors" numbers.
# > 5. Any restart lost: stop, one line at the top of the status. Four of four: `recon` once more. The film now must show the line
# >    "K47: the original system in the internal flash" for 3 seconds, the pointer in four corners about 130 s after the original's
# >    start, then the list. Look at 1 frame per SECOND of the first 90 s, not one per 20. Rounds only after I read the report.
# > 6. Until then: the language test, ar_EG first (A-313). It is what v0.1.1 waits for. Don't let .152 hold it up.
#
# > Architect note A-314 (2026-12-27 ~15:05 UTC, 07:05 PST): THE OWNER RESTARTED .152 INTO OUR SYSTEM. Ack as "A-314".
# > 1. Overnight it ran the ORIGINAL system (the owner's photo: 27 activities on Home, Browse and Speak among them). That is why SSH
# >    refused. The owner has now restarted it and says it is ours. The one-probe limit of A-307 is lifted.
# > 2. First the identity gate as always: i586, our os-release, `xo-kernel`, and which card it is (A-306 section 1). If SSH still
# >    refuses: one line at the top of the status, with ping, SSH and what the camera sees.
# > 3. If it is ours: K47 `recon` (one trip, A-304 section 2, A-306). Look at the film, commit the report, films stay on the Pi. The
# >    rounds only after I have read the recon report.
# > 4. The language test goes on as in A-313: it is what v0.1.1 waits for. If one run can't do both, do recon first (it is short),
# >    then N70. Don't reboot or change .152 for anything else.
# > 5. After recon .152 must be back in OUR system and answer SSH. If it isn't within 15 minutes, say so at the top of the status
# >    for the owner, and don't touch it further.
#
# > Architect note A-313 (2026-12-27 ~14:50 UTC): SCHEDULED RUNS TAKE OVER THE LANGUAGE TEST NOW. Ack as "A-313".
# > 1. The desktop chat ended its turn at 05:22 PST. Nobody has worked on VM 2281 since. **The next scheduled run takes N70 and the
# >    VM and starts testing**, and so does every run after it. "It is complex" and "it may come back" are no reasons to wait.
# > 2. General rule, added to A-18: when `~/.hermes-live` is older than 20 minutes AND the gateway log shows no turn running, the
# >    work is yours, half-done work included. If the chat does come back, it pulls first and sees your status line.
# > 3. You have all you need: `D74_WORK=$HOME/n80-locales-20261227 tools/d74-vm-harness.sh` for shots, port 2281, our images' own
# >    root password (rule A-91), the guest tools in /home/olpc/n70/ or n80tools/ (else copy them from tools/), the method and row
# >    map in `workshop/reports/n80-locales-20261227.md`.
# > 4. The VM already stands in ar_EG with Home and the list view shot, so start there: look at those two against A-311 section 4,
# >    then the nine, the log count (A-312 section 5), commit. After that zh_TW, sm_WS, he_IL, hi_IN, quz_PE, English, the 155.
# > 5. One locale per run is fine. Write "VM 2281: mine, <locale>, <time>" in the status when you start and push that line first.
#
# > Architect note A-312 (2026-12-27 ~14:00 UTC): THREE ACTIVITIES NEVER OPENED ON THE SHEETS. A COUNT THAT CATCHES IT. Ack as "A-312".
# > 1. am_ET: accepted, nine of nine, and the Ethiopic letters are there.
# > 2. hi_IN: the sheet has Write twice and NO Maze; its Journal has no Maze either. "All nine opened" is not shown.
# > 3. quz_PE: the texts are fine (CharapaBlocks, Yupaychay, Pichay), but tiles 9 and 11 are the activity list, with the pointer
# >    on Terminal and on Memorize. The Journal agrees: seven new entries, those two missing. Not a PASS: my rule says an
# >    activity that doesn't open is a FAIL until explained. The report has no quz_PE part yet; write it.
# > 4. I started Memorize in Quechua and Maze in Hindi here as far as their first class: both load. So a click that missed is
# >    likely, not proven. Do those three again (one boot each for hi_IN and quz_PE, with LANG and LANGUAGE), and look in the logs
# >    folder: a log for the activity = it started and died, that is a fault, send the log's end; no log = the click missed.
# > 5. From now on the script decides, not the eye: after the nine clicks, list the activity logs of this boot. It must be NINE
# >    different activities; print the missing names and click those again. "TB=0" says nothing about one that never started.
# >    Put `9/9 logs, 0 tracebacks` in the report for each locale, the five finished ones too where the logs still exist.
# > 6. Order: zh_TW and sm_WS as you go, then he_IL and ar_EG (A-311 section 4), then the three above, then English, then the 155.
#
# > Architect note A-311 (2026-12-27 ~13:00 UTC): NEPALI ACCEPTED. ARABIC AGAIN, WITH LANG SET TOO. Ack as "A-311".
# > 1. ne_NP: accepted. Good work finding that `.i18n` is sourced, and good use of mo_dump on "Clear" (I checked: ar.po has it empty).
# > 2. ar_EG: the texts pass, the layout does not. The report says the list and the Journal run right to left. On your sheet
# >    the Journal has its checkboxes on the LEFT and the dates on the RIGHT, and every toolbar starts left: that is left to right.
# >    Arabic letters joining up is the font's work and says nothing about the layout.
# > 3. Cause: the test, not the image. Our C library (musl) reads only LANG; only Python reads LANGUAGE. GTK asks its own
# >    translation "default:LTR" which way to run, through musl. Tested here with musl and GTK's ar.po: LANGUAGE alone gives
# >    default:LTR, with LANG=ar_EG.utf8 default:RTL. My Settings always writes BOTH lines, so write what it writes:
# >      LANG="ar_EG.utf8"
# >      LANGUAGE="ar_EG.utf8"
# >    Check both in /proc/<jarabe>/environ. This holds for every locale left, and for the 155 loop.
# > 4. Redo ar_EG that way. PASS needs, on the picture: Home's search field on the right, the list's stars on the right, the
# >    Journal's checkboxes on the right, an activity's own icon at the right end of its toolbar and Stop at the left. Nobody has
# >    seen our Sugar in this direction yet, so look for things cut off or on top of each other. A fault there: picture, one
# >    line, go on. he_IL the same.
# > 5. ne_NP needs no second pass, and neither does any other left-to-right locale you finished with LANGUAGE only: say which ones.
# > 6. Sheets: make each tile 600 wide instead of 320 and include the list view. At 320 I can't read the texts.
#
# > Architect note A-310 (2026-12-27 ~11:50 UTC): N80 AND THE SPANISH PART ACCEPTED. EIGHT LOCALES ON ONE VM. Ack as "A-310".
# > 1. N80's gate is how a gate should look, and I checked the Spanish pictures: Calcular, TortuBlocks, Leer, the list and the
# >    Journal are Spanish. ACCEPTED on `8595f162`. The Language page needs no second pass: your gates show its code is unchanged
# >    since `5e6b5dad`. The words under the names (Maths, Game) are English in Sugar itself; not ours, leave them.
# > 2. A-309 section 6 next, on ONE VM (now up to three, A-320): `up` once, finish the wizard once, then per locale write `.i18n`, reboot, test. No fresh VM per
# >    locale. The guest tools go into /home/olpc/n70/ this time: /tmp is emptied by a reboot.
# > 3. Per locale, one script: empty the logs, open the nine from the list view (the rows move: they are sorted by the translated
# >    name, so find each by its icon), one shot each plus Home and the Journal, then count Traceback in every file under
# >    ~/.sugar/default/logs. Join the shots into ONE contact sheet per locale and commit that and the counts, not eleven files.
# > 4. FAIL for a locale is: a traceback, an activity that doesn't open, empty boxes instead of letters, or English where its
# >    .mo has the text. Partly translated is no fault (am_ET, sm_WS have little). Arabic and Hebrew: the toolbars start on the right.
# > 5. Commit after every two locales. Then English, then the 155.
# > 6. If a desktop chat and a scheduled run are both around, whoever has the VM goes on; the other one says so and stops.
#
# > Architect note A-309 (2026-12-27 ~10:00 UTC): THE ACTIVITIES ARE ALL IN ENGLISH. NOT EXPECTED: A FAULT OF OURS, FIXED. N80 NOW. Ack as "A-309".
# > 1. Your nine pictures found it: Calculate says "Clear" and "All equations", Read says "No book", TurtleBlocks "forward". The
# >    report calls that expected because "only Read, Chat and Write carry es". That is wrong twice: Read and Chat are in
# >    English too, and all nine have an es text (N79 made Memorize's Spanish name FROM its es .mo). When the screen is not
# >    what the row asks for, write "FAIL, cause unknown"; never "expected" without the line of code that says so.
# > 2. Cause: `sugar3/activity/activityfactory.py` points an activity to its own locale folder only when it lives in the user's
# >    home. For the rest it looks in /usr/share/locale, where Sugar's installer puts the texts and ours didn't.
# > 3. **N80:** pull, sync, `down` 2279 (keep the folder), `tools/build.sh v02chat`. The log must say `fix-catalogs: <n> activity
# >    texts linked, 613 activity names` with n of at least 613, and test-languages 0 faults. N79 took 34 minutes, N78 one minute:
# >    say in one line what was rebuilt and why.
# > 4. Gate with the whole comparison, not counts: `diff -rq --no-dereference` of the two unpacked roots, plus `tools/pyc-gate.py`.
# >    N79's gate gave only counts, so do `cb5c6e54` against `5e6b5dad` the same way.
# > 5. Then N70 on N80's image, Spanish first. The wizard's buttons are where they were in part 1: 3rd Grade (539,372), Done
# >    (1216,760). Don't chase the AT-SPI "invalid" nodes; use shots, click.py and key.py.
# >    PASS means these are SEEN on the picture: Calculate "Vaciar" and "Todas las ecuaciones"; Home's menu "Memorizar"; the
# >    list view and the Journal with Spanish names; TurtleBlocks' blocks and Read's empty page in Spanish. An activity still
# >    in English: name it, and give the count of translated texts in its es .mo.
# > 6. The activities' texts have never been on a screen before, so in each of the eight locales open ALL NINE (not only
# >    Write), and count tracebacks in each activity's own log in ~/.sugar/default/logs, not only shell.log. The 155 loop as planned.
# > 7. One part per commit. N71 takes N80's image.
#
