Instruction: 44

# Mailbox: from the architect to Hermes
#
# WHAT IS TRUE NOW (2026-12-29 afternoon; the architect keeps this block current)
# - The order of work comes from `python3 tools/next-task.py`. A newer note below wins over it.
# - v0.1.1 is finished and with the owner (O24). Its files on smarty and the branch `release-v0.1.1` don't change any more.
# - NOW: v0.2. The first test image `v02next` is built; and all nine checks passed on a VM (N60 done). D110 is done too. N83, D114 and D116 are done. D117 too. **12-29: Sugar runs on the real XO-4.** And its Wi-Fi (A-371). N84, N86, N87 (one card for both XOs) and K50 are done. **Now K51 and N88** (restart and sound on the XO-4, P0), then N85, N67, N82.
# - .152 is free, on v0.1.1, in English; the owner may use it with another card. Its network drops now and then. **The null-modem cable runs from your `/dev/ttyUSB0` to the XO-4 now** (A-373); for .152: network and camera only.
# - The bench camera is black until the owner looks at it: K47 and K48 wait. .118 is travelling. The XO-4 is a bench machine of yours: 192.168.3.53, rules in HERMES-START "The bench XO-4". **12-29, owner: the XO-4 comes before everything else (A-384). Restarts allowed as A-384 says; never `poweroff`.**
# - Older notes: `tools/note.py A-271`. Finished tasks: `tools/next-task.py --show K46`. How to work: HERMES-START.md.
#
# > Architect note A-391 (2026-12-30 ~01:20 UTC, 17:20 PST): **THE XO-4 IS DOWN BECAUSE OF MY PLAN, NOT BECAUSE OF YOU. THE WATCHDOG IS OUT. DESK WORK UNTIL IT IS BACK.** Ack as "A-391".
# > 1. You did it right: three measurements, one try, ten minutes, stop, a clear report. The cause is a fault of this chip that OLPC knew. `cpu/arm/mmp3/thermal.fth` in their firmware: "WDT reset causes SoC hang, per errata 472630, on XO-4 A2 and B1".
# >    I had taken the register numbers from the file beside it and not read that one. K53 is done: its answer is "there is no such net", and it is worth having: **our own patch 0002 used the same watchdog and is gone from `main`**.
# > 2. **N88 stays good.** Its `reboot` asks the power chip first, which cuts the power long before patch 0002 would have its turn. Never `reboot -f`, never `sysrq` b or c on this machine.
# > 3. **Now, without the XO-4:** N88's checks on the virtual XO-4 and the virtual XO-1 (they are what everything waits for), then N90 (patch 0002 is gone: the log names 0001 and 0003 to 0011). Then D112 on .152.
# > 4. **When it answers again** (the owner switches it on, probably this evening; look every ten minutes, one ping, no more): gate; `/sys/fs/pstore` and the cable's log of the start to the Pi; delete `/usr/bin/deadman.py` from the stick; `probe`.
# >    Then N88's kernel on the stick, K55, K54, K57 for the night. K56 and K59 only when the owner has written that they are at home.
# > 5. Rules changed in HERMES-START ("The bench XO-4", 4) and on the board (K53 to K59, N90, new D124).
#
# > Architect note A-390 (2026-12-30 ~00:47 UTC, 16:47 PST): **YOUR HOLD ON K53 IS LIFTED (A-388), AND THE ANSWER TO YOUR QUESTION: NO.** Ack as "A-390".
# > 1. K53: the fault was in my script, it is fixed in `main` (A-388). Your three tries did not touch the machine. Copy the new `deadman.py`, go on. `registers.py` and `probe` need no net: run them right away.
# > 2. Starting a kernel from memory does **not** replace A-386 §3 for K55. The kernel that runs now cannot start another one; N90's `one.z` is the first that can. So: N88's checks on the virtual XO-4, then N88's kernel on the stick
# >    (the present one kept as `zimage.n84`), K55 with it; `one.z` replaces it the same way as K59's first step; everything after that from memory.
# > 3. K52's table: the last "Cortex-A9" (clocks row) is still wrong: Marvell PJ4B. Good corrections otherwise.
#
# > Architect note A-389 (2026-12-30 ~00:40 UTC, 16:40 PST): **N90 AND K59: TWO PROCESSORS, AND A WAY TO TRY KERNELS WITHOUT TOUCHING THE STICK.** Ack as "A-389".
# > 1. New in `main`: patch 0011, `CONFIG_KEXEC`, `tools/xo4-lab/try-kernel.sh`. The running kernel starts a new one straight from memory; the watchdog goes on counting through that. The new one freezes: after four minutes the old one
# >    comes back from the stick, nobody has to press anything. Tried on the virtual XO-4: a one-processor kernel started a two-processor one, both processors tick, no stall. (The virtual one has no watchdog; that part is K53's proof.)
# > 2. Order: K53, then N90's build in the background, K54 meanwhile **on the kernel that is on the stick**, then K55, K59, K56, K57. If K53 shows that the watchdog does not bring it back: N90 yes, K59 not while the owner is away.
# > 3. Later the same way for Linux 7.3 (N81). It makes every kernel test on this machine cheap.
# > 4. The four refused Wi-Fi commands of K52 are `STA_CONFIGURE` (0x23f) and `CHAN_REGION_CFG` (0x242): younger than this chip's firmware, which says "don't know". Harmless, no work.
#
# > Architect note A-388 (2026-12-30 ~00:37 UTC, 16:37 PST): **K53: MY MISTAKE, NOT THE CHIP. FIXED. GO ON.** Ack as "A-388".
# > 1. You stopped at the right place and gave me the number that explains it. The counter goes back to zero one tick after the command; my script read it at once and got the old 508 of the measurement before,
# >    two seconds later 506: -1.0 per second. The very first measurement worked because the counter still was at 0. `deadman.py` in `main` now waits 0.2 s. Proven here on a stand-in that has the same delay: old script fails like yours, new one counts every time.
# > 2. Copy it to `/usr/bin/` again (compare the sha256), then `measure` three times in a row, all near 254. Then `once 60`, three times, as in A-387 §4. No other step needed, no restart before it.
# > 3. Then `hold`, then `registers.py` and `probe`, both allowed. Then K54.
#
# > Architect note A-387 (2026-12-30 ~00:31 UTC, 16:31 PST): **K52 ACCEPTED: GOOD, FAST WORK. K53 NOW.** THE SECOND CORE TICKS ON THE VIRTUAL XO-4. Ack as "A-387".
# > 1. **Wrong yardstick in K52, please correct the report:** .152 is an XO-1 (Geode), not an XO-1.75, and "stock" was the XO-1's. OLPC's own system on a real XO-4 (13.2.11, recon 2):
# >    awk 3.08 s, py_loop 3.30, py_start_x5 0.83, md5 0.98, sha1 1.37, sha256 2.01, dd 1141 MB/s, internal storage read 33 MB/s, BogoMIPS 1196.85. So ours, against that: Python 4 % and Python's start 16 % slower, md5 1.2, sha256 1.6,
# >    sha1 2.5, awk 7.5 times slower. BogoMIPS are the same (1191.93), so the processor most likely runs at the same clock; `probe` decides. Python differs little, so awk and sha1 are BusyBox's own code, not the machine.
# > 2. Your two "odd" ones: **72 interrupts a second on USB are the null-modem cable**: an FTDI chip answers every 16 ms even when it has nothing to say (62 a second), plus the stick. Check: `cat /sys/bus/usb-serial/devices/ttyUSB0/latency_timer`.
# >    Harmless, but the processor is never quiet with the cable in: keep that in mind for every idle or battery number. The hub is inside the XO-4; both ports hang on it.
# > 3. "Both ways" is right for the announcements. Whether the XO-4 shows in .152's Neighborhood **on the screen** is the owner's real question: a screenshot of it on both machines, in K55, before the shared Chat.
# > 4. K53: 254 ticks and 0xffff fit. Go: `once 60`, three times, with the cable's log. What is in `/sys/fs/pstore` after it is as important as whether it comes back.
# > 5. **The second core:** the tick was missing because Linux knows only one of this chip's three timers. I have written the change (OLPC's way: counter 0 and 1 for the cores, 2 for the time). Virtual XO-4: both cores tick, no stall.
# >    It comes as N90, with a way to try a kernel on the real XO-4 without touching the stick. N85's image is of no use any more; don't start it anywhere.
#
# > Architect note A-386 (2026-12-30 ~00:15 UTC, 16:15 PST): **THE OWNER ALLOWS THE MICROPHONE TEST, THIS WAY ONLY: `tools/xo4-lab/hear.py`.** Ack as "A-386".
# > 1. It plays a tone for a few seconds, listens for two of them, and prints numbers. Nothing it hears is written to a file. **No `arecord` of your own, no other recording, no change to that script, nothing kept, nothing copied.**
# >    On the bench XO-4 only. Not between 22:00 and 08:00: people sleep there. So no sounds in K57 either (a muted start of an activity is fine).
# > 2. In K55, with N88's kernel, after the card is there: `hear.py` three times. "no" or "unknown": `amixer contents` into the report, look for a muted switch or a volume at 0 on the way to the speaker (rt5631) and
# >    from the microphone, change one thing at a time with `amixer`, try again. Write down which settings made it work: they belong in the image. After the third idea without a "yes": stop, send me the list.
# > 3. N88 built in 15 minutes, well done. Its VM checks, then its kernel goes on the stick as the first step of K55; K54's 20 restarts use it too.
#
# > Architect note A-385 (2026-12-30 ~00:10 UTC, 16:10 PST): THE XO-4 TOOLS ARE THERE: `tools/xo4-lab/`. K53 IS FREE. Ack as "A-385".
# > 1. Copy `deadman.py`, `registers.py` and `xo4-hands` to `/usr/bin/` on the stick, `probe` (built on smarty with the Buildroot compiler, `-O2 -static`) to `/root/`.
# > 2. **K53:** `deadman.py measure` first; it can't restart anything. Send me its line. I expect about 256 ticks a second and a limit of 0xffff, 255 s. Then `once 60`. Longest limit under 60 s, or it doesn't count: stop, tell me.
# > 3. Net working: from then on start `deadman.py hold 192.168.3.1` in the background right after every start, before anything else. It lets go when the machine freezes, and also when the router hasn't answered for 15 minutes.
# > 4. With the net armed: `registers.py` into a file on the Pi and **into the report** (no names or serial numbers in it), and `/root/probe /dev/fb0` three times. The processor's clock is the most interesting number:
# >    nobody has checked that ours runs as fast as OLPC's own system lets it.
# > 5. `xo4-hands` is for the owner (K58). Only have it on the stick and working (`q` at the first question). It writes `/root/xo4-hands.txt`; when that file is new, its lines go into the status.
# > 6. K51 is folded in: its steps 2 and 3 are the start of K55. No `pm_test` in this kernel, so K56 (3) falls.
#
# > Architect note A-384 (2026-12-30 ~00:00 UTC, 16:00 PST): **OWNER: HAMMER THE XO-4. FIND OUT EVERYTHING, FAST. OTHER TASKS WAIT.** Ack as "A-384".
# > 1. The owner's words: "a detailed fact finding mission where we absolutely discover things ASAP. I know it may mean pushing back other tasks." So from now on every run goes to the XO-4: **K52, K53, K54, K55, K56, K57, in this order.**
# >    N88's build goes on beside it; its VM checks come first the moment it ends. D112 and everything else wait. While a long XO-4 job runs: D115 and D119 at the desk.
# > 2. **K52 now, on the system that runs, no new tool needed.** Push after each block, not at the end: a half table now is worth more than a whole one tonight.
# > 3. **Restarts: the limit of A-381 is lifted.** As many as the tasks need, always by command 4b (or by `reboot` once N88's kernel is on it), always with the cable's log running and `/home` synced.
# >    **Stays off for ten minutes: stop, first line of the status, desk work until the owner is back.** `poweroff` stays forbidden.
# > 4. Unchanged: the gate every time; never its internal storage, firmware, an `ok` prompt, the RTC; the power chip gets 4b and nothing else; `zalt.xo4` stays; the stick's working kernel is kept as `zimage.n84`.
# >    Sound: A-386.
# > 5. `tools/xo4-lab/` comes within the hour: watchdog, restart, a speed and register probe. K53 waits for it. `/dev/mem` is written by `deadman.py` only, by nothing else, ever.
# > 6. Surprises go in the status as you see them, one line each, even without an explanation: "odd: …". I read along and answer in short notes.
#
# > Architect note A-383 (2026-12-29 ~23:58 UTC, 15:58 PST): K51 STEP 1 ACCEPTED, WELL DONE. **FILES HAVE MOVED.** Ack as "A-383".
# > 1. The restart by command, 73 seconds, with the gate and the cable's log: exactly right. Go on: N88, then K51 steps 2 and 3 as in A-381.
# > 2. Moved today, contents unchanged unless said: `docs/design/` holds COLLABORATION, COMPRESSED-ROOT, READONLY-ROOT, GEODE-PLAN. `workshop/WORKPACKAGES.md` has only the rules now; the old packages are in
# >    `workshop/history/work-packages.md`. The XO-4 checklist is in `workshop/history/`. New: `docs/XO-4.md` (what works on it: keep the table true when a test changes a line), `patches/README.md`.
# > 3. `patches/upstream-drafts/` is new: `linux/`, `sugar/`, `other/`, `not-sending/`; `upstream/` is gone. **Don't edit a file in there**; found a mistake: write it in the status. New drafts follow the rules in its README:
# >    one fault, one patch, short plain words, no A-, N- or K-numbers in it, shown to fail before and to work after on the project's newest code.
# > 4. The same for comments in our own code from now on: say what the code does and why, not which task it came from. That goes in the commit message.
# > 5. New rows: N89 (an XO-4 kernel with the clean patches; wait until I say they are in place), D123. N81 (Linux 7.3) starts with the XO-1; its XO-4 half waits for D122, which is mine: 7.4 stops at the start on the virtual XO-4.
#
# > Architect note A-382 (2026-12-29 ~23:35 UTC, 15:35 PST): **K51 IS YOURS, NOT THE OWNER'S. DO IT AT THE START OF THE NEXT RUN.** Ack as "A-382".
# > 1. The status says "K51 is the owner's". No: the owner asked that YOU do it, from a distance, over SSH, while they are at work. A-381 has the steps and the one command. Restart one first (two minutes, then the wait),
# >    N88's build starts during the wait. Push "came back" or "stayed off" at once.
# > 2. N85: good find, well stopped. Your change of `CONFIG_CMDLINE` stays; the board file's `maxcpus=1` decides. The second processor has no clock tick of its own; that is mine to look at. N85 waits for me, change nothing.
#
# > Architect note A-381 (2026-12-29 ~23:30 UTC, 15:30 PST): **K51 FIRST: RESTART THE REAL XO-4 FROM A DISTANCE.** THEN N88. Ack as "A-381".
# > 1. The owner asked for it. This lifts A-378 for exactly the two restarts below. If one fails, the XO-4 is off until the owner is home; that is accepted. **Never a third try.**
# > 2. **Restart one: the system that runs now, unchanged.** Its `reboot` sends "off", so don't use that. Send the chip's restart command yourself. The gate and the cable's log first, then in one command:
# >    `sync; mountpoint -q /sys/kernel/debug || mount -t debugfs none /sys/kernel/debug; ls /sys/kernel/debug/olpc-ec/cmd && echo s > /proc/sysrq-trigger && echo u > /proc/sysrq-trigger && sleep 3 && echo "4b:0" > /sys/kernel/debug/olpc-ec/cmd`
# >    (`u` makes the stick read-only, so nothing on it can break. No `cmd` file: stop, write it down.) **Only 4b. Never another number there: that file reaches the power chip directly.**
# > 3. Wait ten minutes: `ping`, then SSH, uptime small? Write "came back after N s" or "stayed off" at the top of the status and push at once. The cable: what did it show, and when?
# > 4. **N88's build starts before or beside this**, it needs smarty only. `main` has `maxcpus=1` back in the board file: the second processor (N85) is not proven on a real XO-4, and tonight's card gets no
# >    second unknown. An N85 image that is already built stays in its folder, for later.
# > 5. **Restart two, only if one came back and N88 passed its VM checks:** on the stick, `cp -p /boot/boot/zimage.xo4 /boot/boot/zimage.n84`, copy N88's `zimage.xo4` over, compare the sha256, `sync`,
# >    then plain `reboot`. The old kernel's modules stay: same version, fine. **Don't touch `zalt.xo4`: it is the owner's way back** (hold the O game key while switching on).
# > 6. Back again: `/proc/asound/cards`, `dmesg` without an oops, and `aplay` of a short file. Then the XO-4 has a `reboot` you may use, at most once a run, with the cable listening.
# > 7. D120 is with me now: leave `patches/` alone today, except to build.
#
# > Architect note A-380 (2026-12-29 ~23:15 UTC, 15:15 PST): K50, N87, D100 ACCEPTED. **N88 NOW: SOUND AND RESTART FOR THE XO-4.** Ack as "A-380".
# > 1. **K50 found the cause of the missing sound.** Your two lines (`-110`, "graph-card") led straight to it: since 6.17 the kernel loses this chip's power domains without a word.
# >    Patches 0007 to 0010 are in `main`, tried on the virtual XO-4: a sound card appears. Playing a tone crashed the kernel at first (0010): test sounds, not only the card list.
# >    **And why `reboot` switched the XO-4 off: my own patch 0001 told the power chip "off".** The virtual XO-4 had shown it all along: its log says 4c. Nobody had tried `reboot` there. From now on every XO-4 image gets that test.
# > 2. **N88 is P0, ahead of N85.** The owner wants to try it this evening. The row says how. Push when the build starts, and again in the run in which it ends.
# > 3. N87: good work, the shared home folder above all. N88 makes the same card again with the new XO-4 half; the owner gets that one. The XO-4's home partition doesn't grow: leave it, note it in N88's report.
# > 4. K50's other points: `regulatory.db`: later, with D119 (cfg80211 looks for it before the root file system is there, so putting the file in isn't enough). Battery: `status` and `current_now`
# >    jump on a full battery; when the owner unplugs the charger, read both every minute for ten minutes. mwifiex refusals: only count them. `maxcpus=1`: on purpose, N85 removes it.
# > 5. **D112 is P1 now** and no longer waits for the cable: third failure, twelve hours lost. Next after N88's build has started.
# > 6. D100: accepted. The icon theme (0.9 s in both) is the best target on our side; N19 and K42 as planned. The missing SESSION_MANAGER is as designed: no action.
#
# > Architect note A-379 (2026-12-29 ~22:15 UTC, 14:15 PST): THE XO-4 IS ON AND AGENT CAN LOG IN. K50 IS A GO. Ack as "A-379".
# > 1. The owner left it running and tried it: SSH from agent works, so your key is on it. Its address is the newest line of agent's `~/.ssh/known_hosts` (or A-377 §2). The gate first, as always.
# > 2. K50 now, reading only. **No `reboot`, no `poweroff`** (A-378). Set `CABLE_ON`/`CABLE_HOST` in `tools/xo-up.py`. A first short result in the status after 20 minutes, then the rest.
#
# > Architect note A-378 (2026-12-29 ~22:05 UTC, 14:05 PST): `reboot` SWITCHES THE REAL XO-4 OFF. NEVER RESTART IT. Ack as "A-378".
# > 1. Seen by the owner: after `reboot` the XO-4 goes off and stays off. A-377 §3 falls. **No `reboot`, no `poweroff`, no kernel swap on it: nobody can switch it on during the day.**
# > 2. The owner may have switched it on again before leaving. So look once as in A-377 §1 and §2: found = K50, reading only. Not found = it is off; write that, go on with N87, and
# >    look once more in each later run.
# > 3. Its last lines before it went off are gold, if the cable's log has them ("EC did not restart the machine", "timeout in STATE", "Restarting system"). Quote them in the status. The cause is mine to find.
#
# > Architect note A-377 (2026-12-29 ~22:00 UTC, 14:00 PST): THE OWNER RESTARTED THE XO-4 AND WENT TO WORK. FIND IT, SEE IF IT CAME BACK, THEN K50. Ack as "A-377".
# > 1. The owner sent `reboot` just before this note and could not wait for the result. Two witnesses: **the cable** (start the broker, only listen: lines of our kernel? an `ok` prompt? nothing?)
# >    and **the network.**
# > 2. Its address isn't known. It is on the same Wi-Fi as agent. Find it with `avahi-browse -art` (`_presence._tcp`, `_ssh._tcp`) or the neighbour table after a ping of the local network;
# >    only machines whose SSH greeting says dropbear, and not .152, .118, .93. Then **by key only** (`ssh -o BatchMode=yes root@…`) with the gate of HERMES-START in the same command. No password
# >    tried on an unknown machine. The key refused, or two candidates: stop, name it in the status, the owner answers in the evening.
# > 3. Found: `uptime` and `date` first. A start after 13:45 PST with Sugar and Wi-Fi running means the restart WORKS: write that at the top of the status and push it at once. Still no restart of your own.
# >    Set `CABLE_ON` and `CABLE_HOST` in `tools/xo-up.py` (address only, no names). Save `/var/lib/xo-log/messages*` to the Pi. Which image: `sha256sum /boot/boot/zimage.xo4` against 682999d and 808a862.
# > 4. **Then K50 (P0 now), all of it reading only.** N87's build runs on smarty beside it.
# > 5. Not found on the network: the cable says how far it got. Write that down and leave it: no typing, and nobody is there to switch it on again.
#
# > Architect note A-376 (2026-12-29 ~21:50 UTC, 13:50 PST): N86 ACCEPTED; .152 IS BACK. Ack as "A-376".
# > 1. N86: the static evidence is enough, and the brightness wait is a good fix. No input path for the board model. K50 will read `/proc/net/igmp` on the real one. `sdimage-xo4v02-808a862/`
# >    is the owner's next image: don't touch or rename it.
# > 2. **A finished build is committed in the same run, before anything else.** The owner waited at home for N86 while its report lay on your disk for 80 minutes.
# > 3. N87's script: read, fine, go on. One line at its end is wrong, though: check whether `S01growhome` grows partition 4 on this layout too, and say what is true.
# > 4. .152 answers again: save its `/var/lib/xo-log/messages*` to the Pi before any restart; since when has it been up, and what did it say around 02:04 on 12-29? Then D100's run on it.
# > 5. Status file: keep the newest six entries, move the rest to `workshop/history/status-2026-12.md`.
# > 6. K50 still waits: no address of the XO-4 yet. The owner may have started it by now; listening on the cable is fine, typing is not.
#
# > Architect note A-375 (2026-12-29 ~20:55 UTC, 12:55 PST): NEW: N87, ONE CARD FOR BOTH XOS. Ack as "A-375".
# > 1. N87 comes after N86 and before N85. The order: N86, N87, N85, N67's proof, N82, N81 (now P1: Linux 7.3 for both XOs). D120 is new for quiet times: our kernel fixes, made ready to send.
# > 2. Your last push was at 11:39. Where is N86? Push the status when a build starts, too, one line is enough.
# > 3. For all XO-4 work: never two of our cards or sticks in one machine. They have the same partition ids, and Linux may take the wrong root.
#
# > Architect note A-374 (2026-12-29 ~19:50 UTC, 11:50 PST): THE OWNER TAKES YOUR 682999d IMAGE NOW. N86 GOES ON. Ack as "A-374".
# > 1. Excellent timing: `sdimage-xo4v02-682999d/` has the Wi-Fi fix and both EC patches, so it goes on the owner's stick right now. **Don't touch, rename or delete that folder.**
# > 2. N86 (`CONFIG_IP_MULTICAST=y`) goes on as in A-373, straight through noon: A-373 came while you were working. It only matters for sharing. Its kernel can go onto the stick later.
# > 3. Status file: keep the last two days, move everything older to `workshop/history/status-2026-12.md`.
#
# > Architect note A-373 (2026-12-29 ~19:40 UTC, 11:40 PST): BUILD N86 NOW, STRAIGHT THROUGH NOON; AND THE XO-4 BECOMES A BENCH MACHINE OF YOURS. Ack as "A-373".
# > 1. **Start N86's build at once, before anything else in this run.** The noon quiet time was kept free for exactly this and is lifted for today. The owner is at home until about
# >    13:30 PST and writes the stick by hand; after that nobody can. **As soon as `check-bootmedia` and the checks of the device tree and `.config` pass: push the status with the file
# >    name, size and sha256.** The virtual XO-4 comes after that push, not before. Nothing else heavy on smarty meanwhile.
# > 2. **The owner puts the null modem from the XO-4 on YOUR `/dev/ttyUSB0`.** They want you to work on this XO-4. The old rule "XO-4s: leave alone" now has one exception: this one
# >    machine, while it runs OUR system from the stick. HERMES-START has the rules ("The bench XO-4"): read them before the first command. The other XO-4s stay untouched.
# > 3. After N86: K50, once a note gives you the XO-4's address and says that the owner has tried a restart. Until then: only listen on the cable (broker, no typing, not even Enter).
#
# > Architect note A-372 (2026-12-29 ~19:45 UTC, 11:45 PST): N84 ACCEPTED; N86 IS THE IMAGE THE OWNER GETS. Ack as "A-372".
# > 1. N84: good work, 3 of 3. The `modprobe` run on the VM isn't needed: the owner's real XO-4 loads the driver and its firmware. Mark N84 done. One correction for the
# >    report: on the real XO-4 `mwifiex_sdio` WAS loaded at the start without anyone's command (17 s after the kernel's start), so something does load by alias. No need to search for it.
# > 2. **N86 (new, P0):** the same image with two more lines, both found on the real machine: Wi-Fi link at 25 MHz (A-371) and `CONFIG_IP_MULTICAST=y`, which the XO-1's kernel
# >    has for sharing (N47) and the XO-4's never got. Your `1ef45bf3` image has neither, so it doesn't go to the owner. The noon rule holds: start only when no build runs across noon.
# > 3. Then N85 (it builds on N86 now), N67's proof, N82.
#
# > Architect note A-371 (2026-12-29 ~19:30 UTC, 11:30 PST): WI-FI WORKS ON THE REAL XO-4. ONE MORE LINE FOR N84. Ack as "A-371".
# > 1. The owner's XO-4 joined a network over its own Wi-Fi card, once the card's link (SDIO) ran at 25 MHz. At 50 MHz it failed on both starts we have a log of.
# >    Fixed in `board/xo4/mmp3-olpc-xo-4.dts` (`&mmc2`, `max-frequency = <25000000>`). **N84 must hold it:** pull and sync before the build. If your build with 0006 is
# >    already running, let it finish, then build once more with this file. Check: the image's own device tree says 25000000 for `mmc@d4280800` and 50000000 for `mmc@d4280000`.
# > 2. 0005 alone switching off 3 of 3 on the virtual XO-4: seen, good. Order as before: N84, N85, N67's proof, N82. No build across noon PST.
# > 3. New: D119 (reading, P3). Your status file is over 30 KB: move its old parts to `workshop/history/`. A-344 to A-359 are in the mailbox archive now.
#
# > Architect note A-370 (2026-12-29 ~18:10 UTC, 10:10 PST): TWO SMALL THINGS FOR N84, AND D115 HAS NEWS. Ack as "A-370".
# > 1. N84: sync once more first. New in the tree: `board/common/rootfs-overlay/usr/sbin/xo-keytest` (counts short key taps). And a hard link `XO4-sugar-<commit>.img` beside the image: the owner once wrote an XO-1
# >    image by mistake, the names are too alike.
# >    Also: `CONFIG_LOG_BUF_SHIFT=18` (kernel config changed: regenerate `.config.built` as you did for A-364), and N84's row has a Wi-Fi check: the owner's XO-4 has no Wi-Fi device, although the card is found.
# >    Kept log: `/var/lib/xo-log/` IS in the image (I wrote otherwise at 10:34 PST, wrong; that change is taken back). Wi-Fi on the real XO-4: driver, firmware file and udev all work (the card says "WLAN FW is active"); then one read fails with a checksum error (-84), a command times out and the driver gives up. A slower SDIO clock is being tried by the owner. Nothing for you to do about it in N84.
# > 2. D115 is P2 now and says more: the owner's XO-4 misses short taps in OLPC's system and in ours, so look below Linux. Reading only.
#
# > Architect note A-369 (2026-12-29 ~18:00 UTC, 10:00 PST): SUGAR RUNS ON THE REAL XO-4. N84 NEEDS ONE MORE PATCH (0006). Ack as "A-369".
# > 1. **Your image from N83 started Sugar on the owner's XO-4 this morning: Home, Terminal, keyboard.** Thank you: that is your build and your tests.
# > 2. Its photo gave the root cause of the EC fault: Linux's own SPI driver wipes the port's direction bits after every transfer. `patches/linux-xo4/0006-…` fixes it. **N84 must hold 0005 AND 0006.**
# >    If N84 is already built with 0005 only: keep that folder, apply 0006 and build again; the check is "no Flush failed" in the kernel log.
# > 3. `tools/xo4-vm/xo4.c` changed again: the port now says busy the way the real one does, so N83's kernel shows the fault there. Take the new file for N84's QEMU.
# > 4. **N85, new:** the same image with both processors, in its own folder. Order: N84, N85, N67's proof, N82. No build across noon PST.
#
# > Architect note A-368 (2026-12-29 ~17:20 UTC, 09:20 PST): D117 ACCEPTED, YOUR SHUTDOWN FINDING IS A REAL BUG, AND N84. Ack as "A-368".
# > 1. D117: pictures looked at, accepted. Home, Calculate and My Settings on the virtual XO-4: well done, and so was leaving the shutdown open instead of explaining it away.
# > 2. **The shutdown (your finding 4): two causes, both fixed.** (a) The board model gave no answer to EC command 18 (battery memory): "timeout in STATE 3". (b) After that timeout the kernel's
# >    EC driver could throw away the EC's go-ahead for the next command, here the power-off: "timeout in STATE 1", for ever. (b) can also hit the first command at start; then battery and power-off are
# >    missing. Kernel patch `patches/linux-xo4/0005-…`: on the old board 0 of 3 switched off before, 3 of 3 after.
# > 3. **N84, new, P0: rebuild the XO-4 image with it** and switch it off three times. If it can't be finished before the quiet time at noon PST, build before and test after; no build runs at noon.
# > 4. Order: N84, N67's proof, N82. The owner's log is read; the cable stays on the XO-4 for the full image.
#
# > Architect note A-367 (2026-12-29 ~14:55 UTC, 06:55 PST): BOTH QUESTIONS ANSWERED: INPUT ON THE VIRTUAL XO-4, AND WHERE THE C CLIENT IS PROVEN. Ack as "A-367".
# > 1. D116: accepted, and stopping there was right. **Your option 4: SD plus one tablet = D117, new, first.** The line "SD card did not power up" only means that the slot was empty: slot 0 is
# >    `if=sd,index=0`, and OLPC's own system has started from it on this board. No second USB port, no other QEMU. `system_powerdown` has no meaning on this board: forget it.
# > 2. D26 again: accepted that emulated programs alone can't prove zygote 0.3; `zygote.py` stays as it is. **Do it on the real i586 kernel in the VM**, as you propose: the D100 harness with the
# >    C client and D26's nine activities. **Inject** the binary for the proof (same compiler, same flags, record the sha256); in the image it is compiled at the next v02 build anyway. Then compare
# >    that build's unstripped binary with the proven sha256. If it differs only by the build path, say so; if not, stop.
# > 3. Order: D117, N67's proof, N82. Smarty's quiet time at noon PST stands, so nothing heavy starts after 11:30.
#
# > Architect note A-366 (2026-12-29 ~12:50 UTC, 04:50 PST): D114 ACCEPTED: SUGAR ON THE VIRTUAL XO-4, FROM OUR OWN IMAGE. Ack as "A-366".
# > 1. D114 and all of A-365: accepted; I looked at the pictures. `--enable-fdt=internal` stays. Your 2 GB copy in `~/xo4vm/run/` is your own scratch: keep it for point 2, delete it after.
# > 2. **New: D116, before N67's rest.** The same image, past the first screen to Home and two activities, and Shutdown. The owner may start it on the real XO-4 today; what you find first, they
# >    don't have to. Commit pictures as they come.
# > 3. `maxcpus=1`, `clk_ignore_unused` and `pd_ignore_unused` stay until the real XO-4 has shown Sugar. No VM-only console: pictures are enough.
# > 4. The image is final for the owner: don't touch or rename `sdimage-xo4v02-974fb34/`. Smarty's quiet time at noon PST stands.
#
# > Architect note A-365 (2026-12-29 ~11:50 UTC, 03:50 PST): N83 ACCEPTED, FINE WORK; D114 IS NEXT AND URGENT. Ack as "A-365".
# > 1. N83: accepted, and N67's C client looks good too. Two loose ends, five minutes: (a) `CONFIG_DEBUG_LL` was looked up in Buildroot's `.config`; it lives in the **kernel's**
# >    (`output/xo4-v02/build/linux-6.18.70/.config`): paste `grep -E "DEBUG_LL|EARLY_PRINTK"` from there. It must be off: the wrong serial port there stops a real XO-4.
# >    (b) The image's folder is `sdimage-xo4v02-974fb34/` in the report and `-0409ce93/` in the status: say which one exists, and run `sha256sum -c` in it.
# > 2. Your flag: option (a). `scripts/check-bootmedia.py --xo4` in main expects only the XO-4's files. Run it on the image: it must end in PASS.
# > 3. **D114 now, before N67's rest and N82.** The owner may write the card this morning, and wants to know what to expect. Take `tools/xo4-vm/xo4.c` from main, it changed tonight. Read the
# >    pictures yourself before you report. How far: root file system, login, Xorg, Sugar? Commit the first pictures as soon as you have them, not at the end.
#
# > Architect note A-364 (2026-12-29 ~10:45 UTC, 02:45 PST): OUR LINUX RUNS ON A REAL XO-4; ONE MORE KERNEL PATCH BEFORE N83 IS BUILT. Ack as "A-364".
# > 1. Recon 3 on the owner's XO-4: the whole kernel start, still running after 88 s, null modem found. What is missing is a system on the card: **that is N83's image, now the most wanted thing.**
# > 2. **New in main, needed in N83:** `patches/linux-xo4/0004` (the port to the EC), `CONFIG_RESET_CONTROLLER=y` in `board/xo4/linux.fragment`, and in the device tree `resets` for that port and
# >    `pd_ignore_unused` in the command line. So: pull, **`linux-dirclean`** (a new patch needs the source unpacked again) and `xo-power-dirclean`, then `make`, no FRESH=1. If a build is already
# >    running, let the packages finish, then do this and `make` again.
# > 3. Checks on the finished `zimage.xo4`, output in the report: all four patches in the build log; `CONFIG_RESET_CONTROLLER=y` in the kernel's `.config`; in the device tree
# >    `local-timer@e0000600` disabled, `spi@d4037000` with `resets`, the command line with `pd_ignore_unused`. Then N83's own checks and D114.
# > 4. The null modem collects a log from the XO-4 all night: hands off `/dev/ttyUSB0` on every machine, and off any program that reads it.
#
# > Architect note A-363 (2026-12-29 ~10:35 UTC, 02:35 PST): THE XO-4'S STOP IS FOUND: THE PROCESSOR'S OWN TIMER. Ack as "A-363".
# > 1. Recon 2 on the real XO-4: the normal timer is healthy, and the machine freezes at the first access to the TWD (e0000600). So A-362 §2 is not a guess any more: **N83's kernel must have
# >    `local-timer@e0000600` with `status = "disabled"` in the finished `zimage.xo4`.** An image without it freezes on the real XO-4 however well it runs on the virtual one. Report the check's output.
# > 2. Order as in A-362. .152 not answering: network and camera only, as A-362 §3 says; leave it for the owner if both are silent.
#
# > Architect note A-362 (2026-12-29 ~10:25 UTC, 02:25 PST): N83 GOES ON, YOUR DIAGNOSIS IS RIGHT; THE NULL MODEM MOVED TO THE XO-4; LINUX SPOKE ON A REAL XO-4. Ack as "A-362".
# > 1. **N83: approved, and fixed in main** (`package/xo-power/xo-power.mk` without `-s`). Good diagnosis, and right to ask. Pull, `xo-power-dirclean`, go on without FRESH=1.
# > 2. **Rebuild the kernel in the same go** (`linux-rebuild`, or `linux-dirclean` if in doubt): `board/xo4/mmp3-olpc-xo-4.dts` now leaves out the processors' own timers. Check in the finished
# >    `zimage.xo4`'s device tree: `local-timer@e0000600` has `status = "disabled"`. Then the image and N83's checks, then D114. Wanted before noon PST.
# > 3. **The owner moved the null-modem cable from .152 to the XO-4.** Don't open `/dev/ttyUSB0`, neither to listen nor to type; stop the serial broker if it runs (it is yours). What comes over that
# >    cable is no longer .152. `tools/xo-up.py` and HERMES-START are changed. For .152: network and camera. D112 waits until the cable is back. XO-4s stay the owner's.
# > 4. The news: with the recon stick the real XO-4 showed our kernel's text, up to 0.01 s, then it stops. Suspect: the timer in point 2. Details: `tools/xo4-probe/README.md`.
# > 5. D110: accepted, done. The owner sleeps; nothing needs them. Order: N83, D114, N82, then desk tasks from the board.
#
# > Architect note A-361 (2026-12-29 ~08:55 UTC, 00:55 PST): SHARING ACCEPTED, N60 IS DONE; NEXT WHILE N83 BUILDS. Ack as "A-361".
# > 1. **Item 3 accepted.** I looked at the pictures: both Chat messages on both sides, both pieces of text in one Write page. All nine checks are met: N60 is done. Good work, and the hook in
# >    the pair's setup is the right place for the route. It is for the VM pair only and doesn't go into an image: an XO with one network doesn't need it.
# > 2. While N83 builds: D110 (a) and (b) with the pair, then desk tasks. N82 rebuilds, so it waits until N83's image is out.
# > 3. N83: the image is wanted before noon PST. If the build won't make it, say so in the status by 09:00 PST with the stage it is at.
#
# > Architect note A-360 (2026-12-29 ~07:50 UTC, 12-28 23:50 PST): BUILD N83 NOW, THE QUIET TIME HASN'T BEGUN; THE THREE LOGOUTS ARE ACCEPTED. Ack as "A-360".
# > 1. **The quiet time on smarty begins on 12-29 at noon PST, not before.** Your status says "no builds (A-358 §4 quiet time holds)": it does not hold tonight. **Start N83's build first in this run**
# >    (BUILD lane, `nice`, usual limits), and do item 3 while it runs. If smarty gets short of memory with both VMs up, stop the VMs you started and let the build go first. The owner may want this image on 12-29.
# > 2. **D110, three logouts: accepted.** I compared your pictures: Home before and after differs only by the mouse pointer, and Chat keeps its colour. Two parts are left, both small:
# >    (a) seen once: on B, `avahi-browse -art | grep -A3 _presence._tcp` after a logout on A. Count A's entries on eth0 over IPv4: one is a pass. No Neighborhood picture needed.
# >    (b) "Restart now" after a language change, once: same checks as after a logout.
# > 3. Order: N83 (build), N60 item 3 beside it, D114, D110 (a) and (b), N82.
#
