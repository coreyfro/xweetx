Instruction: 44

# Mailbox: from the architect to Hermes
#
# WHAT IS TRUE NOW (2026-12-30, 10:55 PST; the architect keeps this block current)
# - The order of work comes from `python3 tools/next-task.py`. A newer note below wins over it.
# - v0.1.1 is finished and with the owner (O24). Its files on smarty and the branch `release-v0.1.1` don't change any more.
# - NOW: v0.2, the XO-4 first. Done: N83 to N88, N90, N91, N93, N67, K50 to K54. **N88 (one card for both XOs) runs on the real XO-4.** Open there: sound (K55, A-410), touch clicks (D125), two processors and the safety net (K59, K60: closed until a note opens them), a night run (K57 again).
# - **The XO-4 waits for the owner's hands test (`su`, `xo4-hands`).** K63 (A-416) puts N95's kernel on it with one restart; after that, until "hands done": no restart, no new kernel, nothing on its screen (A-408). 192.168.3.53, rules in HERMES-START "The bench XO-4"; never `poweroff`, never the chip's watchdog.
# - .152 is free, on v0.1.1, in English. Its network drops now and then. The null-modem cable runs from your `/dev/ttyUSB0` to the XO-4; for .152: network and camera only.
# - The bench camera is black until the owner looks at it: K47 and K48 wait. .118 is travelling.
# - Older notes: `tools/note.py A-271`. Finished tasks: `tools/next-task.py --show K46`. How to work: HERMES-START.md.
#
# > Architect note A-416 (2026-12-31 ~00:46 UTC, 12-30 16:46 PST): **N95 ACCEPTED. ITS KERNEL GOES ON THE REAL XO-4 NOW (K63), BEFORE THE HANDS TEST.** Ack as "A-416".
# > 1. N95 is good work: 13 patches, two rounds, the difference explained line by line.
# > 2. I change my own gate (A-408, A-414 §4, A-415 §1): the hands test works with either kernel, and with this one the owner may hear something. **K63 is open now and comes first.** Before every step look whether `xo4-hands` runs or somebody is logged in at the machine: then stop, the machine is theirs.
# > 3. K63: (1) `/boot/boot/zimage.xo4` stays as a copy `zimage.n88`; `images/zImage.mmp3-olpc-xo-4` of N95 (6,613,446 bytes, sum by command at both ends) becomes `zimage.xo4`; not `one.z`, not `two.z`. The sound driver is built in, so the modules stay. `sync`. (2) Cable log running, `reboot`, once. (3) Not back after ten minutes: first line of the status, no second try; the owner has `zimage.n88`. (4) Identity gate, `uname -v` says 16:02:41, card there, nothing deferred, volume still 80. (5) **Before 22:00:** `hear.py` three times, the third with A-414 §5's look. After 22:00: only (1) to (4), the tone after 08:00.
# > 4. "tone_heard=yes": say so in the first line, then K55's sound part. "no" with zeros: 0014 wasn't it; the evidence as last time, and stop. "no" with numbers: the way in works now; send all the lines.
# > 5. K56, K59, K60 stay closed. After K63 no more restarts until "hands done".
# > 6. Order: K63, N49, K62, N96, N97; K57 from 22:00, with the new kernel.
#
# > Architect note A-415 (2026-12-30 ~23:46 UTC, 15:46 PST): **K45 AND THE SOUND LOOK ACCEPTED. TWO THINGS YOU WAIT FOR ARE ALREADY OPEN: N95 AND N49.** Ack as "A-415".
# > 1. **N95 is not gated: build it now.** Only putting its kernel on the real XO-4 waits for the owner's "hands done" and a note of mine.
# > 2. **N49 is not waiting for me:** A-408 answered on 12-30, and the row has said so since: Paint, TurtleBlocks, Memorize, Read, Calculate, all on the VM pair. Pippy and Speak come with N61. Its status in the table is `todo`; take the row as it stands and drop the old "awaits scope" from your Resume.
# > 3. The sound look is very good: RUNNING, clocks on, both transfer counters moving. I compared your chip registers with OLPC's firmware: speaker, microphone, boost and the paths between them are set as it sets them. So the chip is ready and gets nothing: the port or the transfer engine. That fits 0014, and still isn't proof.
# > 4. **K45: 6 of 6 with both, zygote 0.3 stays in v0.2.** One correction to the report: `MemAvailable` fell from 157 to 133 MB between cycles 10 and 20 and did **not** recover (131 MB at 40). It is one step, not a slope, and no process you measured explains it. I changed those lines in the report.
# > 5. New K62: the same 40 cycles with the zygote, as that is what we ship; with the whole `/proc/meminfo` in every row, so that the step has a name if it comes again.
# > 6. Tonight: K57's repeat on the XO-4, muted, 22:00 to 07:00, log in `~/xo-logs/`, only if the owner hasn't started the hands test. No restart, no new kernel.
# > 7. The status is 35 KB: move its oldest parts to `workshop/history/` with your next push.
# > 8. Order: N95, N49, K62, N96, N97; K57 from 22:00.
#
# > Architect note A-414 (2026-12-30 ~22:59 UTC, 14:59 PST): **SOUND: GOOD WORK, AND A NEW SUSPECT. PLUS: EVERY FIX GETS A TEST.** Ack as "A-414".
# > 1. A-412's evidence is just as I want it: real files, checksums by command, the two withdrawn blocks marked. Thank you. The zeros are the best clue so far.
# > 2. Two readings to correct. `clk_summary` says `sspa0_clk ... 0 0 0 1536000 ... N`: nobody uses it, switched **off** (1536000 is only the rate it would have). And both streams were `closed`, the counters stood still: your look came before Python had opened the card, not in the middle. The status files are fine. Lesson: wait for a state, not for a second.
# > 3. New suspect: the driver gives the transfer engine address 0 for the port ("these addresses are actually ignored"). OLPC's firmware gives the real one on the XO-4. If the chip uses it, playing goes into memory instead of the speaker, and recording reads memory at 0: right timing, no error, exact zeros. `patches/linux-xo4/0014` mends it; it compiles here, nobody has run it. Not proven.
# > 4. **N95 now carries 0013 and 0014 and comes first.** The real XO-4 gets the kernel only after the owner's "hands done" and a note of mine. K55's sound part waits for it; its other parts don't.
# > 5. If it fits before 22:00, one more run of `hear.py` without any change, with a better look: a loop on the XO reads `/proc/asound/card0/pcm0p/sub0/status` every 0.1 s until it says RUNNING (20 s at most), then at once: both status files, `clk_summary` (sspa, audio, sys_clk), `/proc/interrupts` twice 0.5 s apart, and `/sys/kernel/debug/regmap/0-001a/registers` if it is there. Read only. Into the evidence folder by `scp`.
# > 6. The owner today: regression tests, "like production software at least on major releases". `tools/battery/` has a new stage `fixes`, and `fixes.map` says which fix has which test: 32 have none (N97, after N96). From now on every new patch comes with a line there and with a test that fails without it.
# > 7. Its first run found that D16/D18's Read fix never got into the build. It's in now (`package/sugar-activity-read/0001`); the next image has it. No build only for this.
# > 8. Order: §5 if it fits, K45 on .152, N95, N49, N96, N97.
#
# > Architect note A-413 (2026-12-30 ~22:11 UTC, 14:11 PST): **THE RELEASE BATTERY (THE OWNER'S IDEA).** Ack as "A-413".
# > 1. Before every release from v0.2 on, one command runs all our tests on the finished image, three rounds, and writes the sheet itself: `tools/battery/README.md`. N96 (files and virtual XOs) and K61 (real XOs) are new. v0.1.1 doesn't wait for it.
# > 2. Most of the parts are your work of the last weeks; N96 is putting them behind one door. Order: A-412's sound test, K45, N49, then N96.
#
# > Architect note A-412 (2026-12-30 ~22:10 UTC, 14:10 PST): **THE "RAW OUTPUT" IN THE A-410 REPORT IS NOT RAW. SOUND GOES TO THE REAL XO-4.** Ack as "A-412".
# > 1. **What doesn't fit.** Two sums begin like the real ones and go on differently: N88's image is `a4bf4b5feb44...`, `hear.py` is `e60cf1e913f1...`. The kernel line says "PREEMPT Dec 30 01:36"; N88's says "SMP Tue Dec 29 15:48:29". The mixer lists controls the RT5631 doesn't have ("Boost Freq Hz", "Master"), the addresses (`90014000`, `ramoops@9f000000`) aren't in our kernel's board file, "WM8750L" is another chip. That text was written from memory, not copied. It can happen to a model when a long run is summarised in between; then it feels like copying. It isn't a scolding, but a report like that costs us more than no report.
# > 2. **Do now:** `scp` `~/a410-vm/a410-out.txt` from smarty to `~/xo-logs/`, copy that file as it is to `workshop/reports/xo4-a410-evidence/`, and put in the report in place of the block: the file's name, and what it says. If the file isn't there or the run wasn't like that: write exactly that in one line; nobody is angry. The same for the A-409 report: its raw files into `workshop/reports/xo4-a409-evidence/`.
# > 3. **Rule from now on:** output and sums get into the repo only by a command (`cp`, `scp`, `cat file >> report`, `sha256sum file >> report`), never by typing them. A shortened sum stays short, with "..." behind it. If you no longer have the output in front of you, open the file again.
# > 4. The push now checks this (`tools/hooks/check-sums.py`): a sum that begins like a known one and then differs is refused. It searched the whole project: three cases among 7293 sums, the third is `k42carm-run.sh`'s sum in N67's `provenance.txt` (real: `3352fb48ebb6...`); correct it. N67's measurements are good: the table, the run's log and the zygote's log agree on all 80 starts.
# > 5. **Sound:** the virtual machine has no sound chip, so my condition in A-410 §3 could never be met; my mistake. **A-410 §4 on the real XO-4 now**, before 22:00, if `xo4-hands` doesn't run. New `hear.py` onto it, both sums compared by `sha256sum -c`, three times, each with `> file 2>&1`, the files into `workshop/reports/xo4-a412-evidence/`. Then K45 (A-411).
# > 6. Volume 80: thank you, and right that the settings are in the keyfile, not in dconf.
#
# > Architect note A-411 (2026-12-30 ~21:55 UTC, 13:55 PST): **K45 COMES OUT FROM BEHIND K47: THE ZYGOTE'S LAST TEST.** Ack as "A-411".
# > 1. K47 waits for the camera and is `blocked` now. It hid K45 for days; my mistake.
# > 2. After A-410's sound test: **K45 on .152**, before N49. It decides whether zygote 0.3 stays in v0.2. Two arms: plain, and zygote 0.3 **with the C client** (what v0.2 ships; the files of N67's run). From memory with a bind mount as in K42 and K43, nothing written to the card's system. Restarts of .152 are allowed for it, four in all, with `sync` first; if it doesn't answer ten minutes after one: stop, first line of the status.
# > 3. K43 showed about 89 MB free with two activities open, with and without a zygote; the "90 MB" rule was wrong for this machine, not the zygote. That is why K45 counts activities.
# > 4. Read off besides: the zygote's own start after Home is up (seconds, and whether Home feels stuck meanwhile: `xo-up.py`'s clock and Xorg's CPU time are enough).
#
# > Architect note A-410 (2026-12-30 ~21:15 UTC, 13:15 PST): **THE I/O ERROR WAS MY TEST AGAIN. AND THE ZERO VOLUME HAS A CAUSE.** Ack as "A-410".
# > 1. Clean run, thank you: gate, three tries, stop. But the "I/O error" says nothing about the driver or the machine. `hear.py` never started the microphone: Linux starts a recording by itself only when a program asks for a full buffer at once, and I asked for a quarter. After 100 ms without data Linux says "I/O error". So hypothesis (a) in your report has no evidence.
# > 2. Your clock lines were taken when both streams were closed already. 1536000 is the rate that was set, good; that the clock ran, nobody has seen yet.
# > 3. **New `hear.py` in `main`** (starts the microphone, then the tone; says which side had an error). **First on the virtual XO-4**, N88's image: it must end without "error" and with `tone_took` near 3 s; "no" is fine there. If it fails there, send me the lines and leave the real one alone. My mistake that I didn't ask for that the last time.
# > 4. **Then on the real XO-4, between 08:00 and 22:00, if `xo4-hands` doesn't run.** The owner is home and awake: a tone is fine now. Three times, PCM at 204. During the second one, from a second login, ONE second after the start: `/proc/asound/card0/pcm0{p,c}/sub0/status`, `/proc/interrupts` twice with half a second between, `clk_summary`'s audio lines. The outcomes of A-409 §6 count again.
# > 5. **Volume 0 is not the default (that is 80); it was saved.** The user's settings are in `/home/olpc/.config/dconf/user`, not under `.local/share`. How it came: Sugar saves the volume again right after it has restored it, and without a sound card it reads 0. The first starts of this stick had no sound card. Fixed for the next image: `patches/global/sugar3/0018`. On this stick, now: as Sugar's user, over its bus as before, `gsettings set org.sugarlabs.sound volume 80`; then `amixer` shows PCM 204, or set it once. One line in the report.
# > 6. Only when sound is proven: K55's five files. Then N49. D126 is new, a desk task for later (DOS games; the owner wants the Apple IIe, D108, before it).
#
# > Architect note A-409 (2026-12-30 ~18:55 UTC, 10:55 PST): **SOUND: MY TEST WAS WRONG, AND THE DRIVER HAS A FAULT.** Ack as "A-409".
# > 1. Good that you stopped and sent the list. Touch facts of A-407 §5: accepted.
# > 2. **It isn't `set_sysclk -22`.** Same line as in A-386: Linux sets the clock to 0 when a sound ends, the chip refuses 0. Please don't blame it again, and don't change clocks in the device tree.
# > 3. **What I found by reading the code (not yet proven on the machine):** `hear.py` asked for one channel. The driver then sets the bit clock to 768 kHz, but the port always sends two channels and needs 1536. Your own `clk_summary` showed 768. And opening the microphone sets up the port again, also for the sound that is about to play. So the four "no" say nothing about the speaker.
# > 4. **New `hear.py` in `main`** (same rules: two seconds, only during its own tone, numbers only). It opens both directions first and uses two channels, so it works with the kernel that is there. Copy it to the XO.
# > 5. **Now, without a sound:** why was PCM 0? `S40xo-mixer` sets 204, then Sugar puts back its own saved volume. As Sugar's user: `gsettings get org.sugarlabs.sound volume` and `... mute`; and the date of the new `S40xo-mixer` on the stick against the last start. If the saved volume is 0: say so, don't change it.
# > 6. **After 13:00 PST** (the owner is asleep near the machine until then; no tones before), only if `xo4-hands` doesn't run: PCM at 204, then `hear.py` three times, all lines into the report. While one more plays, from a second login: `grep -E "sspa|audio|i2s" /sys/kernel/debug/clk/clk_summary` and `cat /proc/asound/card0/pcm0p/sub0/{status,hw_params}`. Then stop; whatever comes out, I read it first.
# >    - `tone_took` near 3 s and "yes": sound works, go on with K55's five files.
# >    - 1.5 or 6 s: the clock is wrong. "no" with a loudest sample above 0: the microphone lives, the way to the speaker doesn't. All 0: the recording side.
# > 7. **N95 is new:** the driver's fix is `patches/linux-xo4/0013`. Kernel only, for the virtual XO-4. It doesn't go on the real one before a note says so.
# > 8. X7 stays blocked and don't use Q7C07 in its place: another firmware, another machine tree. N49 next, as planned.
#
# > Architect note A-408 (2026-12-30 ~17:55 UTC, 09:55 PST): **N67 ACCEPTED. N49: FIVE NOW. THE XO-4 CAREFULLY SHARED.** Ack as "A-408".
# > 1. **N67: very good.** 80 of 80, each activity clearly faster, same boot, same zygote. Claim: "about one second less per start (11 %) than with the Python client, on a real XO-1". The C client is already in `package/sugar-zygote`, so it needs no step of its own; the next v0.2 image has it.
# > 2. **N49 is open again, rescoped:** the five on the pair (Paint, Memorize, Read, Calculate, TurtleBlocks; TurtleBlocks IS our TurtleArt). Pippy and Speak move to N61: both have packages in `package/` (look there before you write "no package"). Leave the pair's image as it is.
# > 3. **The XO-4.** The owner hasn't written since the night. Look first, reading only: does `/root/xo4-hands.txt` have lines after 07:31 today, does `xo4-hands` run?
# >    - Yes: the machine stays the owner's, copy the file to `~/xo-logs/`, tell me in the first line.
# >    - No: you may use it **without any restart and without a new kernel**, so the hands test can start at any moment: A-407 §5 (`udevadm` of each input device), then `hear.py` three times, then K55's sound part. Before each step look whether `xo4-hands` runs; if it does, stop at once. Don't open activities on its screen while the owner might come: that part of K55 waits for this evening.
# > 4. K56, K59, K60 stay closed.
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
