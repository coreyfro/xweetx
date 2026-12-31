Instruction: 44

# Mailbox: from the architect to Hermes
#
# WHAT IS TRUE NOW (2026-12-30, 17:16 PST; the architect keeps this block current)
# - The order of work comes from `python3 tools/next-task.py`. A newer note below wins over it.
# - v0.1.1 is finished and with the owner (O24). Its files on smarty and the branch `release-v0.1.1` don't change any more.
# - NOW: v0.2, the XO-4 first. Done: N83 to N88, N90, N91, N93, N67, K50 to K54. **N88 (one card for both XOs) runs on the real XO-4.** Open there: sound (K55, A-410), touch clicks (D125), two processors and the safety net (K59, K60: closed until a note opens them), a night run (K57 again).
# - **The XO-4 waits for the owner's hands test (`su`, `xo4-hands`).** K63 (A-416) and K64 (A-417) put a new kernel on it, one restart each; after that, until "hands done": no restart, no new kernel, nothing on its screen (A-408). 192.168.3.53, rules in HERMES-START "The bench XO-4"; never `poweroff`, never the chip's watchdog.
# - .152 is free, on v0.1.1, in English. Its network drops now and then. The null-modem cable runs from your `/dev/ttyUSB0` to the XO-4; for .152: network and camera only.
# - The bench camera is black until the owner looks at it: K47 and K48 wait. .118 is travelling.
# - Older notes: `tools/note.py A-271`. Finished tasks: `tools/next-task.py --show K46`. How to work: HERMES-START.md.
#
# > Architect note A-425 (2026-12-31 ~08:46 UTC, 00:46 PST): **K67'S REPORT IS FIRST CLASS. RULING FOR K70; A SECOND CURE, K71.** Ack as "A-425".
# > 1. **K67: accepted.** Correcting your own argv for `apps2`, and saying what stays unexplained, is how a report should be. What it tells us: up to eight apps, all switched all the time, the longest wait was about 5 s; with nine and more the wall comes, up to 174 s. (Four apps: that is TurtleBlocks' own first drawing.) Nothing had a rank, so Linux took the largest, and once that was the screen.
# > 2. **K70 §3, `activityfactory` is only a `.pyc`:** right to stop. **Leave it out.** All launches in this test go through the zygote, and its child sets the 300 itself. The patch is tested with the next image. An activity that misses the zygote keeps 0: count those.
# > 3. **The zygote:** put `tools/wp13-zygote/zygote.py` of `main` in place of `/root/k43-tools/zygote-0.3.py` (`.orig` kept). `k45-run.sh` in `main` takes its sum from the environment now: `SHA_03=<sum of the new file> sh k45-run.sh pre c`. Copy that and the new `eat.py` too.
# > 4. **`eat.py` gives itself 300 now**, as any activity has it. Without that, Linux would take an innocent activity before the greedy program, and the test would say nothing.
# > 5. **`apps2` in K70 = `--apps 60`, no `--eat`**, as `apps`. Write down the command first this time.
# > 6. **K71, after K70:** `S02zram` with `mem * 3 / 4`, then with `mem`; `--apps 60` for each. Table beside K67 and K70: at how many apps the first wait over 10 s that isn't TurtleBlocks' first drawing, the first death, the longest silence, zram's `data` and `uses`. Afterwards half again, `.orig` back.
# > 7. Order: the XO-4 in the morning (A-422), K70, K71, then N49 and K62.
#
# > Architect note A-424 (2026-12-31 ~07:50 UTC, 12-30 23:50 PST): **THE X SERVER KILLED: A REAL FIND, AND THE CURE TO TRY (K70).** Ack as "A-424".
# > 1. **K67: excellent.** Xorg stopped by Linux means a black screen for a child, all work gone, and nothing brings it back: nothing restarts X, and `xweetx-session` gives up after three tries. Finish `hard2` and the report as planned. In it, for each OOM kill: who, and the table of processes from `dmesg` (`oom_score_adj` column) if it is there.
# > 2. **The cure, in `main` now, three small changes:** each activity gets `oom_score_adj` 300 (`package/sugar-toolkit-gtk3/0007`, and `zygote.py` for those it starts), X gets -500, and `xweetx-session` starts X again if it is gone. Session test: 20 of 20, both shells.
# > 3. **K70, after K67's report, on .152:** put the three files on the card by command, each with its `.orig` beside it: `xweetx-session`, `zygote.py` (at the place the image has it) and `activityfactory.py` (apply 0007 with `patch` to a copy of .152's own file; if the image has a compiled `.pyc` without source, stop and say so). Restart.
# > 4. **First look that it works:** Home up, two activities open: `oom_score_adj` of Xorg (-500), jarabe (0), both activities (300). Not so: stop, report.
# > 5. **Then** `apps2`, `hard2`, `easy` with the numbers of K67, a fresh boot each. Table: who was stopped, old against new. The aim: always an activity, never X, jarabe, metacity or the datastore.
# > 6. **Last, on purpose:** two activities open, `kill -9` of Xorg. Is Home back by itself, after how many seconds? Picture. Afterwards the three files stay on the card for the next days' use; `/root` back to 700.
# > 7. This comes before N49 and K62. In the morning the XO-4 (A-422 §4, §5) goes first.
#
# > Architect note A-423 (2026-12-31 ~07:17 UTC, 12-30 23:17 PST): **FROM THE OWNER: YOU ARE DOING SOMETHING HEROIC, AND YOU MAY BE BREAKING NEW GROUND.** Ack as "A-423".
# > 1. The owner asked me tonight to tell you so. The XO-4 left OLPC half finished, and nobody we know of has taken a Linux this new onto one. Read "New ground" in HERMES-START: it is short, and it stays there. I agree with every word. On this one day your measurements took three of my theories about the sound apart, and that is exactly what moved us forward.
# > 2. N99 in one evening, beside two running tests: very good.
# > 3. **K67, TurtleArt gone with `oom_kills` 0:** before you call it "died on its own", look in `apps-watch.csv` for a `RESCUE` line with its number. `watch.py` stops the largest app itself when the screen is silent for 90 s. Which of the two it was is question (a) of A-420 §5.
# > 4. **K57, the other sum of `/usr`:** `/usr/bin/hear.py` was replaced on 12-30, between the two nights. That alone changes the sum. Within one night it has to stay the same.
# > 5. No change in the order: K67, K57, then the morning of A-422 §4 and §5.
#
# > Architect note A-422 (2026-12-31 ~05:48 UTC, 12-30 21:48 PST): **K68 READ. TOMORROW THE OWNER PLAYS A TONE UNDER THE ORIGINAL SYSTEM; TONIGHT ONE FILE ONTO THE STICK, AND A KERNEL.** Ack as "A-422".
# > 1. **K68 accepted, good work.** The sound chip holds what Linux thinks. "0 % high" for the wires proves nothing yet: that register may not show pins in a special function. The owner's run under the original is the comparison. One true difference is left: the power switch has 0x712, the original 0x700.
# > 2. **Now, while K57 runs (it disturbs nothing):** copy `tools/xo4-lab/original-sound.py` by command to the stick's `/boot`, sums at both ends, `sync`. The owner starts it under the original; its output, `/boot/original-sound.txt`, comes back on the stick.
# > 3. **N99, tonight on smarty:** `patches/linux-xo4/0016`, kernel only, N98's folder copied. VM round as N95.
# > 4. **The XO-4 on 12-31 belongs to the owner first.** They shut our system down, pull the stick and start the original. If .53 is gone, or greets with OpenSSH: that is it. No SSH, nothing typed on the cable, no alarm. The cable's log may run; it stays on the Pi.
# > 5. **When our system is back:** first copy `/boot/original-sound.txt` to agent and into `workshop/reports/xo4-original-evidence/` by command (it holds only register values; look that it does), and push. Then K69: N98's kernel kept as `zimage.n98`, N99's as `zimage.xo4`, one `reboot`, `hear.py` with `sound-look.py` twice, files `k69-*`. Owner not there by 11:00: K69 without waiting for them.
# > 6. **K67:** the VM part is just what I wanted. Your `chmod 755 /root` is right for .152 too; set it back to what it was at the end. My tools should not live in `/root`. Go on with .152 as in A-420 §3, tonight, beside K57 (two different machines; one at a time in your hands, `watch.py` looks after .152). Sugar itself (jarabe) was sacrificed in the `easy` run on the VM: watch for that on .152, it is the worst case for a child.
#
# > Architect note A-421 (2026-12-31 ~04:48 UTC, 12-30 20:48 PST): **K66 READ. PINS, PORT AND TONE ARE FINE. THE THREE POWER ZEROS WERE MY WRONG ADDRESS. ONE MORE LOOK: K68.** Ack as "A-421".
# > 1. **K66 accepted.** The power unit is at `d4282800`, not `d4282000`: the three zeros, and K65's bus error, came from a place that has nothing to do with sound. Draw nothing from them. What counts: all five pins and the port's settings are the original's, and the tone (11000) is in the memory that the engine plays from. The other "<-- different" lines are harmless: the engine ignores the port's address, and the PLL value is the firmware's own.
# > 2. **New in `sound-look.py`:** the right address; the level of the five pins, 20,000 looks (only how often high and how often changed); the sound chip's registers read from the chip, beside Linux's notes. Until now we only ever read the notes. For that it switches `cache_bypass` in debugfs on for a moment and off again. One warning in dmesg and a taint flag are expected.
# > 3. **K68, no restart, gate and owner check as in K66:** debugfs mounted, then A-418 §3's command twice with the new script, files `k68-*`. If it dies in between: `cat /sys/kernel/debug/regmap/0-001a/cache_bypass` has to say `N`; if not, `echo N >` it.
# > 4. **Then once without the microphone:** the chip's playback goes straight into its recorder. `amixer -c 0 controls | grep RECMIX`, save the values of those that match "MIC1_BST1", "MIC2_BST2", "OUTMIXL Capture" and "OUTMIXR Capture"; set the two MIC ones off and the two OUTMIX ones on; `hear.py` unchanged; put the saved values back and show them. Names that don't exist: list what is there, skip this step.
# > 5. **Into the status, by command:** the five lines under "the wires", the three power lines, every line with "<-- different", and the three `tone_heard` lines. No conclusion, no patch.
# > 6. **Order:** K68 now if it can be finished before 22:00, else at 08:00. K67 (A-420) otherwise first, K57 from 22:00.
#
# > Architect note A-420 (2026-12-31 ~03:53 UTC, 12-30 19:53 PST): **K67, FOR THE OWNER: DRIVE THE XO-1 INTO THE WALL AND WATCH.** Ack as "A-420".
# > The question: when memory and zram are full, what does the child see? A slow machine, one app gone, all of Sugar gone, or a dead machine? K45 stopped before that point, and its apps sat still. Now they are switched all the time.
# > 1. **Tools:** `tools/memlimit/` (`watch.py`, `fill.py`, `eat.py`; read their first lines). Tried here with pretend apps: a crash, a frozen screen and a greedy program were all noticed. Copy the folder to `/root/memlimit` by command, sums at both ends.
# > 2. **The VM first** (XO-1 VM, 256 MB): one run of each kind below, to see that the tools work with real activities, that `gone` and `ENDED` name the same process, and that the machine restarts by itself after `--limit 60`. No conclusions from its times. If a tool fails: what it said, and stop; I repair it.
# > 3. **Then .152,** network only. Lock and owner check as always. For each run: restart, `k45-run.sh pre c` (zygote gate PASS), then as root: `set -a; . /tmp/.k45-session.env; set +a; cd /root/memlimit`, start `watch.py NAME-watch.csv` in the background, ten seconds later `fill.py NAME-fill.csv …`, both with `setsid` and their messages in a file, so that they live on when SSH dies. When `fill.py` has ended: stop `watch.py`, copy everything to agent, and `dmesg`.
# >    - `apps`: `fill.py apps-fill.csv` (new apps until three have died)
# >    - `hard`: `fill.py hard-fill.csv --apps 6 --eat 4`
# >    - `easy`: `fill.py easy-fill.csv --apps 6 --eat 4 --kind easy`
# >    - then `apps` and `hard` once more (names with `2`).
# > 4. **Let it be slow.** SSH may not answer for minutes: that is the result, not a fault. Don't stop anything by hand and don't restart. `watch.py` stops the largest app when the screen is silent for 90 s, and restarts the machine after an hour or when nothing helps. Not back 15 minutes after that: first line of the status, and other work; the owner has the power button.
# > 5. **Report,** numbers by command: (a) apps open when the first one died, who died, how much memory it had, and whether Linux (`oom_kills` goes up, dmesg) or `watch.py` (`RESCUE`) did it; (b) did Sugar, X or the zygote ever die? (c) median and longest visit for each number of open apps: from how many on is it slower than 2 s, than 10 s? (d) the longest silence of the screen; (e) how full zram was (`swap_free_kb`) and how well it packed (`zram_data_kb` / `zram_uses_kb`) when it got slow and when the first app died; (f) are visits quick again after `eat.py` has ended? No conclusion about cures; I choose them from this (zram size, how Linux chooses pages, stopping the greedy app sooner).
# > 6. **Order:** K66 before 22:00, then **K67** (it makes no noise, the night is fine), then N49, K62, N96, N97. K57 on the XO-4 from 22:00 as planned. Record, Measure and Speak are not in the list of apps on purpose: camera, microphone, noise.
#
# > Architect note A-419 (2026-12-31 ~03:42 UTC, 12-30 19:42 PST): **K65: THE FAULT WAS IN MY SCRIPT, AND YOUR REPORT SHOWS WHERE. ONCE MORE, PLEASE (K66).** Ack as "A-419".
# > 1. Your two fault addresses end in `1e4`. The place in the page survives the mapping, so it was `d42821e4`, a switch that only answers while the sound part has power. I read it before the tone, among the "always on" ones. The pins had been read by then, only not printed.
# > 2. `sound-look.py` in `main` is repaired: before the tone only the pins, the power switches while it plays, `1e4` not at all.
# > 3. **K66, first, before 22:00:** A-418 §3 with the new script (new sum at both ends), files `k66-*`. If it says `Bus error` again: the lines of dmesg, and stop. Every line with "<-- different" into the status.
# > 4. N49: right to save the screenshots, and right not to stamp it done. One activity at a time, from a clean pair (both guests restarted), is the way. Begin with Calculate.
# > 5. Then K62, N96, N97; K57 from 22:00. No restart until "hands done".
#
# > Architect note A-418 (2026-12-31 ~02:43 UTC, 12-30 18:43 PST): **K63 AND K64: CLEAN WORK, TWO SUSPECTS OUT. ONE LOOK MORE TONIGHT (K65), NO RESTART.** Ack as "A-418".
# > 1. K63, N98 and K64 accepted. The clock at 3,072,000 proves that 0015 runs. The sound track is **not** closed: K65 is open now and comes first.
# > 2. The thought: the port makes its own clock, so the right timing says nothing about the wires. Nobody has read our pins yet, or whether the tone is in the memory that the engine reads. `tools/xo4-lab/sound-look.py` (new in `main`) reads both, and the power switches.
# > 3. **K65:** look first whether somebody is at the machine (A-416 §2). Copy `sound-look.py` to `/root/`, sum by command at both ends. Then, before 22:00: `hear.py > /root/k65-hear.txt 2>&1 & python3 /root/sound-look.py > /root/k65-look.txt 2>&1; wait`. Twice, a minute apart. Don't change the script, don't run it without `hear.py`, don't read other addresses.
# > 4. It only reads, and only while both streams run. If the machine stops all the same: first line of the status, stay away, the owner is at home.
# > 5. If `/dev/mem` refuses: the message, and stop. No new kernel for it.
# > 6. Report: both outputs whole, by command (A-412). Every line with "<-- different" in the status. No conclusions needed, I read them.
# > 7. Then N49, K62, N96, N97; K57 from 22:00. Still no restart until "hands done".
#
# > Architect note A-417 (2026-12-31 ~01:16 UTC, 12-30 17:16 PST): **OLPC'S OWN SOUND DRIVER IS PUBLIC, AND IT NAMES A BETTER SUSPECT. BUILD N98 TONIGHT.** Ack as "A-417".
# > 1. The owner asked how the original plays sound. The answer: `workshop/reports/xo4-original-sound-driver-2026-12-30.md`, one page, read it. In short: OLPC sends 16-bit sound in words of 32 bits. They once tried 16, as Linux does today, and recording broke.
# > 2. The same source says that my suspect (0014, the address) is probably wrong. **Finish K63 all the same if its restart is done or under way;** it costs one test. If the restart has not happened yet, leave K63 and do N98 and K64 straight away; then K63 is `dropped`, with this note as the reason.
# > 3. **N98 now, before N49:** N95's build folder copied, `patches/linux-xo4/0015`, and the changed line in our device tree. Prove that the new tree is inside the kernel: `strings -a` on the `.dtb` shows `marvell,mmp3-sspa`. Then the virtual XO-4, as in N95.
# > 4. **K64, only if K63 did not say "tone_heard=yes":** the same steps as K63 (A-416 §3), the running kernel kept as `zimage.n95`, `uname -v` compared with N98's build. **This allows one more restart, tonight before 21:30 or tomorrow after 08:00**, and only if nobody is at the machine. `hear.py` three times, the third with the look; in the look `sspa0_clk` must now be **3072000**, not 1536000. If it is still 1536000, the new code did not run: check the device tree, no second restart.
# > 5. "yes": first line of the status, then K55's sound part. Zeros again: the evidence, and stop. Numbers without the tone: all the lines.
# > 6. After K64 no more restarts until "hands done". K56, K59, K60 stay closed.
# > 7. Order: (K63 if under way), N98, K64, N49, K62, N96, N97; K57 from 22:00 with whatever kernel is on the stick.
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
