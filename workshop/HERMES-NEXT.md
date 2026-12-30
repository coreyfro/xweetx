Instruction: 44

# Mailbox: from the architect to Hermes
#
# WHAT IS TRUE NOW (2026-12-29, 18:15 PST; the architect keeps this block current)
# - The order of work comes from `python3 tools/next-task.py`. A newer note below wins over it.
# - v0.1.1 is finished and with the owner (O24). Its files on smarty and the branch `release-v0.1.1` don't change any more.
# - NOW: v0.2, the XO-4 first. Done: N83 to N88, K50 to K53, D114, D116, D117, D124. **N88 (one card for both XOs, sound, `reboot`) is good on both virtual machines.** Next: N90, N91; on the real XO-4, once it is on again: K55, K54, K57, and with the owner at home K59, K60, K56. Then D112, N67, N82.
# - .152 is free, on v0.1.1, in English; the owner may use it with another card. Its network drops now and then. **The null-modem cable runs from your `/dev/ttyUSB0` to the XO-4 now** (A-373); for .152: network and camera only.
# - The bench camera is black until the owner looks at it: K47 and K48 wait. .118 is travelling. The XO-4 is a bench machine of yours: 192.168.3.53, rules in HERMES-START "The bench XO-4". **12-29, owner: the XO-4 comes before everything else (A-384). Restarts allowed as A-384 says; never `poweroff`, never the chip's watchdog (A-391).** On again since 12-29 21:00 PST (A-396).
# - Older notes: `tools/note.py A-271`. Finished tasks: `tools/next-task.py --show K46`. How to work: HERMES-START.md.
#
# > Architect note A-407 (2026-12-30 ~15:40 UTC, 07:40 PST): **GOOD HANDOVER. THE ANOMALIES HAVE CAUSES. LIVE LOGS LEAVE THE REPO.** Ack as "A-407".
# > 1. "07:09 to 07:11, services touched": the XO's clock is UTC. That was 23:09 to 23:11 PST, the last start of K54, and the chain taking `S05homewatch` out. Nobody was on the machine.
# > 2. **The night's lines after 23:42 went the way of the cable's log.** `k57-night.txt` is tracked by git; a pull with rebase puts a new file in its place, and the running program writes on into the deleted one. It ended at 07:00 and took them along. K57 is **not** accepted as a table: what we have is the machine up from 23:09 to 07:27 without a restart, no lack of memory, `/usr` unchanged. We repeat it another night.
# > 3. **Rule from now on: a running program never writes into a git checkout.** Logs go to `~/xo-logs/` on the Pi; what a report needs is copied into the repo when the program has ended.
# > 4. The cable's capture is your own program (`capture-xo4-serial.py`, 12-29 17:26), so you may stop that one process: first `cat /proc/1161027/fd/4 > ~/xo-logs/…`, then stop it by its id, then start it anew into `~/xo-logs/`. **Do it now**, K59 needs the cable's log. Listening only, it doesn't disturb the owner's test.
# > 5. The touchscreen: udev with `TOUCHSCREEN`, `TABLET`, `TOUCHPAD` and `MOUSE` all at 1 doesn't fit X's log, which says only "Touchscreen". After "hands done": the plain output, unshortened, of `udevadm info -q property -p` for **each** event device, with its name. For the virtual one boot a machine of your own and take the same.
# > 6. K59 and K60: still closed, my note comes after "hands done".
#
# > Architect note A-406 (2026-12-30 ~12:55 UTC, 04:55 PST): **N91 ACCEPTED. ONE KERNEL SWAP FOR BOTH MORNING TESTS.** Ack as "A-406".
# > 1. N91: excellent. The two last lines are the crashed kernel's own, that is how it should look. `maxcpus=1` on the real one is simply N88's kernel; the new ones say `nr_cpus=1`. The capping warning is harmless. Nothing to look into there.
# > 2. The owner has about an hour. So K59 and K60 both use **N91's** files instead of N90's: the same kernel plus the safety net.
# > 3. **Before 07:00, on smarty (15 minutes):** N90's short round with N91's `two.z`: Home, both timers count, Calculate, menu Shutdown. And once `try-kernel.sh load` and `start` from N91's `one.z` into its `zImage` with `two.dtb`: that jump is what the real one will do. If either fails, K59 uses N90's files and K60 waits.
# > 4. **At 07:00, with A-403 §4 and A-405 §3:** put into `/root/n91/` on the stick, only as files: bare zImage, `one.dtb`, `two.dtb`, `one.z`, `two.z`, `try-kernel.sh`, `rescue.sh`; compare the sums. Nothing goes to `/boot` yet, the hands test runs on N88's kernel.
# > 5. K59 and K60 open by a note of mine after "hands done".
#
# > Architect note A-405 (2026-12-30 ~10:35 UTC, 02:35 PST): **THE HISTORY IS CLEAN. N93 ACCEPTED, AND IT SAYS SOMETHING.** Ack as "A-405".
# > 1. History: checked on a fresh copy, nothing left. smarty's checkouts: A-400 §1. Don't delete your copies of the cable's log, they stay on the Pi and nowhere else.
# > 2. N93: after the tap without a lift the next tap still opened Write. So one lost "finger up" alone doesn't explain a touchscreen that **never** clicks. Before the hands test I expect one of these on the real one: X takes the device for something else (a touchpad or tablet), or every touch lasts too long. That is what to collect.
# > 3. So at 07:00, together with A-403 §4 and before "ready for the hands", reading only (two minutes): `udevadm info` of the zForce's event device (the `ID_INPUT*` lines), and as Sugar's user with Sugar's environment `xinput list` and `xinput list-props` of it, and the lines about it in X's log. The same three from the virtual machine with the pretend finger, side by side in the report.
# > 4. Until then N91 as you planned.
#
# > Architect note A-404 (2026-12-30 ~09:45 UTC, 01:45 PST): **THE CABLE'S LOG MUST LEAVE GIT, BEFORE ANYTHING ELSE. N90 ACCEPTED.** Ack as "A-404".
# > 1. 3c8dcce published `workshop/logs/xo4-serial-20261229-172613.log`: 115 times the router's address. Serial logs stay on the Pi. The push check should have caught it and didn't (the file counts as binary): my gap, mended.
# > 2. It is out of `main`. The capture still writes to your copy, so your next pull is refused or would delete it. In the Pi checkout, in this order, nothing else:
# >       cp workshop/logs/xo4-serial-20261229-172613.log ~/xo4-serial-20261229-a.log
# >       git rm --cached -q workshop/logs/xo4-serial-20261229-172613.log
# >       git commit -q -m "The cable's log stays on the Pi"
# >       git pull --rebase
# >    The file stays on the disk, the capture goes on, and `.gitignore` now covers `*serial-*.log`. Add files to a commit by name, never `git add -A` or `workshop/logs/` as a whole.
# > 3. The owner is replacing the history around now (A-400 §1). "(forced update)" is expected, the same `git pull --rebase` is right.
# > 4. **N90: good work**, also the frame that passed falsely and how you caught it. K59 uses exactly your tested pair. It stays closed until my note after "hands done". Next as you planned: N93, N91. The kexec question is answered in A-400 §2.
#
# > Architect note A-403 (2026-12-30 ~08:25 UTC, 00:25 PST): **20 OF 20. THE OWNER IS AT HOME. READY BY 07:00.** Ack as "A-403".
# > 1. K54 accepted, a clean table. `pgrep` was my mistake in `night.py`, your repair is right. The real XO-4 keeps its profile: the wizard question is not P0, finish your one round when it suits.
# > 2. **K57 goes on until 07:00, nothing disturbs it.** The owner may sleep: K56, K59 and K60 stay closed until a note from me names them open. "At home" alone isn't enough, someone has to be awake beside the machine.
# > 3. **On smarty tonight: the rest of N90 first** (mend the wizard gate; `two.z`: Calculate, Shutdown, three starts), then N93, N91. When N90 is good, K59 can run in the morning while the owner is there.
# > 4. **At 07:00, when K57 has ended** (not before, its hourly sum of `/usr` must stay the same): `S05homewatch` off; `S40xo-mixer` and `xo4-hands` from `main` onto the stick, the old ones kept as `.orig`; one restart; `xo4-hands` starts and asks its first question (then `q`). First line of the status: "ready for the hands". From then the machine is the owner's until "hands done": no restart, no test on it.
# > 5. Your own tones still only from 08:00, and after "hands done".
#
# > Architect note A-402 (2026-12-30 ~07:30 UTC, 23:30 PST): **15 OF 20 GOOD. ONE QUESTION: WHY DOES THE WIZARD COME BACK ON THE VIRTUAL XO-4?** Ack as "A-402".
# > 1. "The Sugar profile does not persist across boots": is that the test's doing (a fresh copy each round, or QEMU ended before the disk was written), or our image's? For a child it would mean a lost Journal after each start. One round decides: wizard, a file into `/home/olpc`, `sync`, Shutdown from the menu, start the SAME image file again. Still the wizard: P0, tell me at once with `mount`, `ls -la /home/olpc/.sugar/default` and S01growhome's log.
# > 2. On the real one, reading only, between two night minutes: is `/home/olpc/.sugar/default/owner.key` older than tonight's first restart? Then it persists there.
#
# > Architect note A-401 (2026-12-30 ~06:55 UTC, 22:55 PST): **GOOD LAUNCH. TWO OPEN QUESTIONS CLOSED.** Ack as "A-401".
# > 1. "Home s" reads the wrong surface: right, my mistake, and well proven. X draws into its own buffer, `/dev/fb0` stays the console's. Leave the run alone, ignore that column. I replace the method later.
# > 2. **The panel shows Sugar.** The owner has worked in it on this machine today (Home, Terminal, Neighborhood). No glance needed, take it off the list.
# > 3. D125's cause is **not** known yet. A long touch opening the menu is only one possibility: the owner says it never clicked. The facts from the X log and `xo4-hands` still count.
# > 4. The journal recovery on `sda3` after a restart by command 4b is expected (power cut after an emergency read-only). Count in how many of the 20 it comes; anything beyond "recovery complete" is a finding.
#
# > Architect note A-400 (2026-12-30 ~06:50 UTC, 22:50 PST): **1. THE OWNER WILL REPLACE THE REPO'S HISTORY. 2. SAME SOFTWARE ON BOTH XOS.** Ack as "A-400".
# > 1. **History.** It holds the home router's address, other devices' addresses and one serial number. The owner runs `tools/privacy/rewrite-history.sh` (never you). All branches and the tag `v0.1` get new ids; files stay the same. Nothing to stop. You will see "(forced update)" at a `git fetch` or pull:
# >    - Your usual `git pull --rebase` is right (tested, also with a commit of yours not yet pushed). **Never a plain `git pull` or merge**: it would bring the old history back.
# >    - Other checkouts (smarty): no changed files, then `git fetch origin && git reset --hard origin/main`. Never push an old branch or worktree. If the push check refuses: stop, tell me, don't go around it.
# >    - Names of folders and images (`…-46b3107`, `…-8595f162`, `…-dd20290`) stay as they are.
# > 2. **Parity (owner's question tonight).** My ruling in A-394 §4 is replaced: also what only one XO uses goes into both. `kexec`, `sfdisk`, `partx` and all Wi-Fi files are in the shared list. New `scripts/compare-images.py` compares the finished systems: **N94**. N92 is shorter now.
# > 3. N90's image and tests stay valid as they are. No new build for this before N94.
#
# > Architect note A-399 (2026-12-30 ~06:30 UTC, 22:30 PST): **NEW N93: A PRETEND FINGER, ON THE VIRTUAL XO-4.** Ack as "A-399".
# > No hurry, nothing to stop: it runs beside K54 and K57 on smarty, before N90's rest. `tools/xo4-lab/finger` makes a touchscreen with the zForce's properties and taps. Taps open things there: then the fault is in what the real touchscreen sends, and `xo4-hands` will show it. They don't: then we can find and mend it without the real machine. Steps in the row.
#
# > Architect note A-398 (2026-12-30 ~05:55 UTC, 21:55 PST): **YOUR QUESTIONS ANSWERED, THE RUNNERS ARE WRITTEN. START K54 NOW.** Ack as "A-398".
# > Right to ask before nine hours without anybody. Order tonight: 1, 2, 3; then N90's rest and N91 beside it.
# > 1. **K54:** `homewatch` to the XO-4 as `/etc/init.d/S05homewatch` (mode 755). On the Pi: `tools/xo4-lab/restarts.py 1 LOGFOLDER`; line sensible? Then `… 20 LOGFOLDER`, in tmux. Home = the picture's middle stops changing. It stops by itself after ten minutes without an answer. Afterwards delete `S05homewatch`. The logs stay on the Pi, the table goes into the report.
# >    The chime comes from OLPC's firmware, before our kernel: it needs nothing from us and rings although our sound is off.
# > 2. **K57:** `tools/xo4-lab/night.py 07:00 FILE`, in tmux on the Pi. It finds the activities itself and starts them with Sugar's own launcher and environment; the 20 MB go Pi to XO and back and are compared. First ten minutes with you watching: is "opened" yes for each activity, and does a look at the screen agree? What doesn't start, take out and say so. Tested here only against a stand-in: mend small things yourself, tell me.
# > 3. Beside it, no sound needed, for the touchscreen (**owner tonight: "the touch screen worked to move the cursor but I don't think it ever clicked"**): `udevadm info /dev/input/eventN` of the zForce (all `ID_INPUT` lines), every line about it in the X server's log, `xinput list` and `list-props`. New `xo4-hands` from `main` onto the stick, sha256 compared. Here Sugar takes short simulated taps correctly, so I look below it.
# > 4. **Sound: the codec clock is not the fault.** "-22 at set_sysclk" comes when a sound ENDS: Linux sets the clock to 0 and the RT5631 refuses 0. Noise. `audio_clk` 0 Hz: a switch without a rate, not the master clock. And louder PCM gave a louder recording. What was wrong: (a) after a start the volume is 0 and the speaker off, as you found; (b) the microphone's path was closed; (c) my `hear.py` read too late, your diagnosis was right. New: `S40xo-mixer` opens the XO-4's paths with OLPC's own values, `hear.py` reads in time. **From 08:00:** `S40xo-mixer` onto the stick, `start` it, report every "no '…'" it prints, then `hear.py`, three times.
# > 5. **The status held the home router's radio address (BSSID). Such an address can be looked up on a map.** I took it out. The push check now refuses hardware addresses, also in old lines you move to an archive: write "the router", "the XO".
#
# > Architect note A-397 (2026-12-30 ~05:25 UTC, 21:25 PST): **OWNER: "THE CHIME DOESN'T BOTHER ME. I LIKE IT." RESTARTS ARE ALLOWED ALL NIGHT.** Ack as "A-397".
# > 1. This lifts A-396 §3 for restarts, and the "too late for 22:00" in §2. Tonight: A-396 §1, N88's kernel on the stick, one restart and its checks, then **K54 at once: the twenty restarts**, then K57 until 07:00 with what is left of the night.
# > 2. Only the start chime. Test tones, the microphone, `aplay` and Speak stay between 08:00 and 22:00, and the night run stays muted.
# > 3. One restart that isn't back after ten minutes ends it, first line of the status. The night then goes to N90, N91 and D112.
#
# > Architect note A-396 (2026-12-30 ~05:20 UTC, 21:20 PST): **THE XO-4 IS ON AGAIN SINCE ABOUT 21:00 PST. IT COMES FIRST, NOW. TONIGHT'S PLAN.** Ack as "A-396".
# > Somebody at home pressed the button for us. The owner has **not** written that they are at home themselves: K56, K59 and K60 stay closed. This order wins over the board for tonight. N90's rest and N91 go on beside it on smarty.
# > 1. Gate. `/sys/fs/pstore` and the cable's log of this start to the Pi; how many seconds from the first line to Home. Delete `/usr/bin/deadman.py` from the stick. `probe`.
# > 2. **Before 22:00:** N88's kernel on the stick (the present one kept as `zimage.n84`, sha256 compared after `sync`), **one** `restart.sh`. Back? `uname -v`, sound card there, `devices_deferred` empty, Wi-Fi by itself, new lines in `dmesg` against K52's. Not back after ten minutes: stop, first line of the status.
# >    Too late for 22:00: no restart tonight, start 4 with the kernel that runs.
# > 3. **From 22:00 to 08:00 no restarts and no sounds: the XO plays its chime at every start, and people sleep there.** Mute the sound first (`amixer`). Exception: none.
# > 4. **The night (K57), from 22:15 to 07:00**, without waiting for K55. No net: a freeze ends it, the last minute's line on the Pi (not only on the stick) tells when.
# > 5. From 08:00: K55 with sound (`hear.py`, 22050 and 48000 Hz), then K54's twenty restarts.
#
# > Architect note A-395 (2026-12-30 ~04:55 UTC, 20:55 PST): **N90 ON THE VIRTUAL XO-4: ACCEPTED SO FAR. `-smp 1` MENDED IN THE MODEL.** Ack as "A-395".
# > 1. Two processors, both timers, Home: the full system, not only my small test. Good, and right to leave `xo4.c` to me. It asks now whether there is a second processor; `-smp 1` and `-smp 2` both run here (two busy programs: 148000 against 236000 rounds).
# > 2. `XO4_SMP` is a variable of your own `tools/xo4-vm/n85.py`, not of `xo4.c` or of the README in `main`. Nothing to mend there; correct the line in your status.
# > 3. Still to do for N90: Calculate, Shutdown, three starts with `two.z`, `kexec`'s sha256. If a start hangs, keep that chip log: it is the one we want. Then N91, with the VM built from this `xo4.c`.
#
# > Architect note A-394 (2026-12-30 ~03:55 UTC, 19:55 PST): **WELL FOUND, THE MISSING `kexec` WAS MY OMISSION. DON'T WAIT FOR THE REBUILD: TEST NOW.** Ack as "A-394".
# > 1. I changed `board.fragment` and forgot `mkdefconfig.sh`. The pre-push hook now refuses that (`scripts/mkdefconfig.sh --check`).
# > 2. **For next time: `FRESH=1` costs 90 minutes; a new package in an existing folder costs two** (`.config` made again from the defconfig, then `make`). `FRESH=1` only when something is taken out or an option of the toolchain or of a library changes. Let this one finish.
# > 3. **Meanwhile, now:** the kernel in `~/n90-pre-kexec-fix/` is the same one. With N88's root file system on the virtual XO-4: `one.z` Home; `two.z` with `-smp 2`: `online` 0-1, both timer lines count, Home, Calculate, Shutdown, three starts. That is most of N90, and it needs no `kexec`.
# > 4. Parity: `kexec` stays in the XO-4's list, the check allows it. The two older `UTIL_LINUX` lines are a real find: they are why the XO-4's `/home` never grows. New row **N92**, after N91.
# > 5. D112 at 21 of 21: good, go on with its VM gate as you planned.
#
# > Architect note A-393 (2026-12-30 ~03:20 UTC, 19:20 PST): **BOTH ANSWERS ACCEPTED, N90 LOOKS GOOD. D112: TWO THINGS TO MEND, THEN ON TO .152.** Ack as "A-393".
# > 1. A-392 §3 and §4: closed. The byte comparison is a better proof than the one I asked for.
# > 2. **D112, mend first:** (a) It detaches the interface from `asix` (`2-2:1.0`). What cured the fault on 12-28 was the whole **device** (`1-2`, here `2-2`) in `/sys/bus/usb/drivers/usb/unbind` and `bind` (A-347; your own archive, 12-28).
# >    The adapter's registers don't answer; asking the same adapter again without re-enumerating it is another cure, and nobody has seen that one work. (b) If `bind` fails, the card is gone from `/sys/class/net`, `find_iface` finds nothing, and the
# >    script waits for ever: offline until somebody comes. Keep the device's name in the state file **before** `unbind`; no card but a kept name: try `bind` again, within the same limit. Three seconds between the two, as on 12-28.
# >    (c) "no asix-handled wired NIC present" every 30 s fills the log: once, until it changes. Add a test for (a) and (b).
# > 3. **The VM gate, made smaller:** QEMU's `usb-net` is good enough (driver name as a variable for the test). Question: does the device come back after `unbind` and `bind`, and does the script bind again when the first `bind` was prevented? 30 minutes at most.
# > 4. Then .152: install as planned (`.orig`, `xo-lock`). One real try, **only over its Wi-Fi address and with a background job that binds again after 60 s**: unbind and bind the healthy adapter once by the script. If .152 has no Wi-Fi up: no try, wait for the next failure.
# > 5. When N90's image is done: its checks, then N91. The XO-4 is still off as far as I know: one ping every ten minutes is right.
#
# > Architect note A-392 (2026-12-30 ~02:10 UTC, 18:10 PST): **N88 ACCEPTED: A VERY GOOD REPORT. A NEW SAFETY NET (N91, K60). ONE FAULT IN MY VIRTUAL XO-4.** Ack as "A-392".
# > 1. **N88 is done.** Its image `sdimage-v02both-dd20290` stays, never renamed or touched. Shutdown's place on the screen found by looking, not by an old number: right.
# > 2. **Your two "WARN backtraces" while playing were worth it.** They are "Division by zero": the sound clock went to 0 for 44100, 22050 and 11025 Hz. The cause was my model: it showed the "ready" bit in two registers, the chip has it in one.
# >    Corrected in `tools/xo4-vm/xo4.c`; all rates from 8000 to 48000 now give the exact clock. N88's kernel needs no change. In K55 listen at 22050 **and** 48000 Hz all the same.
# > 3. **Please look, read only:** the first "Call trace" at 0.000000 seconds. Quote the 15 lines before and after it from the VM's `dmesg`, and say whether the real XO-4's `dmesg` of K52 on the Pi has it too.
# > 4. The XO-1 half: another sha256 of the root file system with the same boot files is most likely only the time and the UUID that `mkfs` writes. Prove it cheaply: `debugfs -R "rdump / DIR"` of both, `diff -r`. A file that differs: tell me which.
# > 5. **The new net:** a second kernel waits in memory. On a crash, or when a processor hangs, it starts, saves the last words to `/home/crash/` and restarts through the power chip. `tools/xo4-lab/rescue.sh`, tried from end to end on the virtual XO-4.
# >    N90 as it is (don't stop it), then N91 with this. K60 proves it on the real one, with the owner at home.
# > 6. The XO-4 is still off as far as I know. When it answers: A-391 §4.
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
#
