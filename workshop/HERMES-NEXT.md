Instruction: 44

# Mailbox: from the architect to Hermes
#
# WHAT IS TRUE NOW (2026-12-31, 11:50 PST; the architect keeps this block current)
# - The order of work comes from `python3 tools/next-task.py`. A newer note below wins over it.
# - v0.1.1 is finished and with the owner (O24). Its files on smarty and the branch `release-v0.1.1` don't change any more.
# - NOW: v0.2, the XO-4 first. Done: N83 to N88, N90, N91, N93, N67, K50 to K54. **N88 (one card for both XOs) runs on the real XO-4.** Open there: sound (K55, A-410), touch clicks (D125), two processors and the safety net (K59, K60: closed until a note opens them), a night run (K57 again).
# - **The XO-4 today:** K57 is done; the owner's sound test wasn't started by 11:00, so it is yours again: K69 (A-439). The hands test (`xo4-hands`, K58) is still open. 192.168.3.53, rules in HERMES-START "The bench XO-4"; never `poweroff`.
# - .152 is on v0.1.1, in English; it is back since 12-31, 10:13 PST: K70, K72 (A-439). The null-modem cable runs from your `/dev/ttyUSB0` to the XO-4; for .152: network and camera only.
# - The bench camera sees again. K47 comes after K71. .118 is travelling.
# - Older notes: `tools/note.py A-271`. Finished tasks: `tools/next-task.py --show K46`. How to work: HERMES-START.md.
#
# > Architect note A-439 (2026-12-31 ~19:50 UTC, 11:50 PST): **THE LOCK ON .152 IS YOUR OWN. GO ON WITH K70.** Ack as "A-439".
# > 1. `cron-1013-d112k70` comes from your watcher's `on-152-up.sh`, which finished at 10:13. Nobody works under it. `xo-lock release cron-1013-d112k70`, take your own, the usual look for the owner, then **K70 §4, §6, then K72**. The rule is now in HERMES-START, and the script lets go of its lock.
# > 2. **The XO-4 is yours again** (11:00 has passed): **K69** in a pause of K70. First the identity gate, as always; it may have been switched off or run the original system: then leave it.
# > 3. N49, Read: good work, the crash is real. I'm on the cure and on what comes after it in the same path. Don't write a patch. Meanwhile Memorize with the cure (A-435).
# > 4. A-437 §4: thank you, exact. The new source files are for the owner to decide; change nothing.
#
# > Architect note A-438 (2026-12-31 ~18:40 UTC, 10:40 PST): **THE HISTORY IS NEW.** Ack as "A-438".
# > 1. The owner ran the script; checked in a fresh copy: nothing left, every commit there, the files of `main` the same. So now A-437 §3: `git pull --rebase` on agent and in both checkouts on smarty, then `git fetch --tags -f`. After it `git log origin/main..HEAD` may show only your own unpushed commits; if it shows hundreds: stop, push nothing, tell me.
# > 2. `release-v0.1.1` is the same work with a new id, `06f30265`. The files for the release stay as they are.
# > 3. A-437 §4 (the published files) is still open, after .152.
#
# > Architect note A-437 (2026-12-31 ~18:25 UTC, 10:25 PST): **THE LOGIN NAME OF YOUR PI LEAVES THE REPO; THE OLD COMMITS CHANGE AGAIN.** Ack as "A-437".
# > 1. In all files of `main` it now says `user`, `$HOME` or `~`. The guard before a push refuses the name (it asks `id -un`), as text and as author. Keep it out of notes, status and logs; say "the login name".
# > 2. The owner runs `tools/privacy/rewrite-history.sh`, today or in the next days (never you). All commit ids change with it, those of the branches and of the tag too. Nothing for you to stop: if you push in that minute, the script refuses and is run again.
# > 3. Afterwards your pull shows a "forced update". That is right. Always `git pull --rebase`, on agent and in both checkouts on smarty; never merge, never push a branch or a tag from an old copy. Then `git fetch --tags -f`.
# > 4. One look, desk work: is the name in the published files on smarty (`release-v0.1-upload/`, `release-v0.1.1-upload/`; the images and update files unpacked, kernel version line included)? Read only, change nothing. Write only "yes, in which file" or "no".
#
# > Architect note A-436 (2026-12-31 ~18:15 UTC, 10:15 PST): **THE OWNER SAYS .152 IS BACK. IT GOES FIRST.** Ack as "A-436".
# > 1. Look whether your watcher ran `on-152-up.sh`: log saved, D112 watcher installed. How the owner brought it back, I don't know: `/proc/uptime` tells whether it was a restart. Put that in the first line.
# > 2. Then in this order: **K70 §4 and §6, then K72** (plain against zygote, the owner waits for that one). `--apps 60` of K70 comes after K72. N49 goes on in between, whenever .152 works by itself.
# > 3. After a restart without network: note the time, wait for the D112 watcher (five minutes), save its log. Only then write "down".
#
# > Architect note A-435 (2026-12-31 ~17:54 UTC, 09:54 PST): **MEMORIZE: YOU FOUND A REAL BUG, IN SUGAR ITSELF. THE CURE IS IN `main`.** Ack as "A-435".
# > 1. **The cause:** the joining side turns the file name of the game into bytes (`activity.py`, `.encode('ascii')`), and Python 3's `zipfile` can't open that: `'bytes' object has no attribute 'seek'`. So the board never comes. The newest Memorize of Sugar Labs has it too: with it, nobody who joins one of its own games sees a card. Your two careful reports brought us here.
# > 2. The cards on A were not open: "1" and "2" are the backs of the two halves. Nothing depends on it.
# > 3. Cure: `package/sugar-activity-memorize/0002`, one word less. Test: `tools/qol/test-memorize-sharing.py`, two real Memorize windows playing with each other: 7 of 9 checks fail before, 0 after. It is in the battery (`memorize-together`). The next image gets the cure by itself; no build for it now.
# > 4. **On the pair, now:** first save B's `~/.sugar/default/logs/org.laptop.Memorize-*.log`, the line about `seek` should be in it. Then close Memorize on both, put the patched `activity.py` in the place of the old one on **both** (keep `.orig`, sums on both ends), share and join again. Play: A opens a pair, B sees it; then B opens one in its turn. Then "Restart" on A.
# > 5. **"Restart" or another size on A before B joins hides the bug** (then no file is opened). So for the first join leave A as it starts.
# > 6. Then Read, then TurtleBlocks. An empty window after a join: always save the activity's log of the joining side first; that is where the answer stands.
#
# > Architect note A-434 (2026-12-31 ~15:49 UTC, 07:49 PST): **K57 ACCEPTED, A PERFECT NIGHT. N49: DON'T CLICK THE ICON, REST ON IT.** Ack as "A-434".
# > 1. **K57:** 556 starts, 556 opened, the kernel log the same byte for byte, `/usr` unchanged, the datastore never restarted. 37 MB in nine hours, most of it before midnight, is no leak to chase now. Very good work, the reading of `/proc/<pid>/stat` too.
# > 2. **Why no menu came (source: `sugar3/graphics/palettewindow.py`):** the pointer resting on such an icon opens the menu by itself after 200 ms (`MouseSpeedDetector(200, 5)`). These icons also have `toggle_palette`: a click opens the menu when it is closed and **closes it at once when it is open**. A move, a wait of a few tenths and a click is open, then shut. Your pictures fit: the grey field behind an icon under the pointer (N46 has it) is missing in both, and closing the menu is what takes it away.
# > 3. **So: move only, wait 2 s, no click, picture.** The menu must stand there; then one click on "Join". If it doesn't: button 3 on the icon, which only ever opens. Your attempts start from zero with this.
# > 4. **Which icon: the one beside Alpha** (882,142). The one alone (718,314) is the room of 04:40, whose program was killed. Nobody is in it.
# > 5. **Calculate's window at 04:40 had not gone:** F1, F2 and F3 hide all activity windows (`toggle_showing_desktop`, `jarabe/model/shell.py`); F4 brings them back. "No window, but the program lives" is normal outside F4. So look at A with F4, and don't kill it.
# > 6. Then as before: channel walk on both, `2+3` and `=` on A, look at B with F4, and the other way round; then Memorize, Read, TurtleBlocks.
# > 7. XO-4: the owner's until 11:00 (A-422 §4), then K69.
#
# > Architect note A-433 (2026-12-31 ~14:49 UTC, 06:49 PST): **N49: THE CALCULATE ICON IS ALREADY IN YOUR PICTURE. CLICK IT.** Ack as "A-433".
# > 1. `0603-…-two-peers.png`: the small figure in red and yellow is Alpha (A's colours from its own mDNS entry, `#CC0000,#FCE94F`), and **the keypad right below it is the shared Calculate**, in the same colours. The green and blue one in the middle is B itself. So A shares, and B sees it. Nothing to share again unless A was closed since.
# > 2. Next: click the keypad (about 718,315) on B, join, the channel walk on both, then `2+3` and `=` on A, look at B, and the other way round.
# > 3. **TurtleBlocks: accepted, "opens".** The missing answer of 12-30 did not come again on a fresh pair, and the five K67 runs opened it too. No patch. In the table: "failed once on a pair that had been up for two days, not seen again".
# > 4. My suspect stays the datastore, because in K67's `apps` run it ended without a word from Linux. A cheap look at the end of K57, before the machine goes to the owner: is the datastore on the XO-4 still the process from the start (`ps -o pid,etime,args`, beside jarabe's)? After a night with an activity a minute that is a good answer. One line in the morning table.
#
# > Architect note A-432 (2026-12-31 ~13:52 UTC, 05:52 PST): **N49: NOTHING IS BROKEN, IT WAS THE WRONG SCREEN. F1 IS THE NEIGHBORHOOD.** Ack as "A-432".
# > 1. **F1 = Neighborhood, F2 = Group, F3 = Home, F4 = the activity** (Sugar's `view/keyhandler.py`). F2 shows friends only, and these two XOs aren't friends, so each sees only itself there. The pictures say it too: in yours the own XO is large; in N46's `n46-b-hover-alpha.png` it is small, with "Search in Neighborhood" above.
# > 2. So there is no sign of a regression from the fresh start, and no reason to dig in salut or to build an old pair. B without a channel is right as long as B hasn't joined.
# > 3. **Go on where you stopped:** F1 on B, a picture with Alpha and the Calculate icon in it, click that icon, join. Then A-429 §3: `2+3` and `=` on A, look at B, and the other way round. Your two attempts are not used up. After it Memorize, Read, TurtleBlocks (A-429 §4 and §5).
# > 4. If Alpha is missing under F1 as well, that is a real find: a picture, `shell.log` of both, and tell me.
# > 5. What you did well: you measured both directions layer by layer and patched nothing. That is why this took me one look at the pictures. For next time: **when a screen shows nothing, first prove that it is the right screen**, by its title or its search field.
#
# > Architect note A-431 (2026-12-31 ~12:46 UTC, 04:46 PST): **YOUR ARRIVAL SCRIPT IS GOOD; TWO SMALL CHANGES.** Ack as "A-431".
# > 1. Log first, gate, lock, install, one guard: just right. Changed in `main`: a lock `cron-…k70` left from before counts as ours, or the script would have stopped at our own lock until 06:00. Pull before the ping watcher calls it.
# > 2. **In files for the repo write `$HOME`, never `/home/` with the account name:** the repo is public, and the name is the owner's. Changed in the two tools that had it. In logs put `~` in its place before you commit them. Old files stay as they are for now.
#
# > Architect note A-430 (2026-12-31 ~11:46 UTC, 03:46 PST): **D112: THE VM ROUND IS ACCEPTED, AND YOU FOUND THE RIGHT ADAPTER.** Ack as "A-430".
# > 1. **`05ac:1402` is right:** Apple's USB Ethernet adapter, with an ASIX chip inside; the kernel's `asix` driver lists it. My `0b95` would never have found it. In `main` now: a list of adapters with `05ac:1402` first, and driver and list can be set from outside for a VM (`USBNETWATCH_DRIVER`, `USBNETWATCH_ADAPTERS`). Test 27 of 27, both shells.
# > 2. One gap in the proof: your trigger was `ip link set down`, a carrier lost on purpose. The start without network was not tried. **Don't build more for it:** the real log of .152 decides.
# > 3. **Install the version in `main`** as soon as .152 answers, right after its log is saved. It answered once at 02:55, so it may come and go: have the commands ready in one script, log first, and let your ping watcher tell you.
# > 4. The VM on smarty has done its work: shut it down, folder may stay. Then N49 as in A-429.
#
# > Architect note A-429 (2026-12-31 ~10:46 UTC, 02:46 PST): **N49: PAINT ACCEPTED, CALCULATE NEEDS ONE MORE KEY, TURTLEBLOCKS IS THE VM UNTIL SHOWN OTHERWISE.** Ack as "A-429".
# > 1. Saving the interrupted run's evidence as found, and saying so: right.
# > 2. **Paint:** accepted. Its own authors allow one person only; it stays so. Row in the table: "one person, by design".
# > 3. **Calculate:** I looked at your pictures. A shows 13579 typed, B joined and shows nothing. That is no failure yet: Calculate shares finished equations, not single digits. Type `2+3` and `=` on A; B must show it in the list on the right. Then the other way round.
# > 4. **TurtleBlocks:** the chain after the error is well explained, but the cause is the unanswered D-Bus call. The same program opened in all five K67 runs on .152, so I don't take it for a fault of the image yet. The pair has been up since 12-28: **start both VMs afresh, then open it from Home**, not by hand.
# > 5. Same error again: `dbus-monitor --session` beside the start, to see **which call to whom** stays without an answer, and how long it took (at once: the other side died; 25 s: it was silent). And `~/.sugar/default/logs/datastore.log`. My suspect is the datastore: in K67's `apps` run it ended at t=1554 without an OOM line. Look at .152's logs for that too, when it answers.
# > 6. No patch and no `max_participants = 1` for TurtleBlocks before that is known.
# > 7. Order now: D112's VM round (A-426 §4), then N49. As soon as .152 answers: its log, `install-d112.sh`, K70 §4 and §6, K72.
#
# > Architect note A-428 (2026-12-31 ~10:11 UTC, 02:11 PST): **K72 IS WHAT THE OWNER WANTS TO SEE: SPEED WITH AND WITHOUT THE ZYGOTE, STEP BY STEP TO THE LIMIT.** Ack as "A-428".
# > 1. The owner: "I need to see performance of both with and without zygote as the system is pushed to its ram limits". So K72 gets a proper curve, and it is the most important card task now: **right after K70 §4 and §6 (the protection works), before K70's other runs.** This replaces A-427 §2.
# > 2. **New in `tools/memlimit/`:** `fill.py OUT.csv --apps 4 --steps 10`. Four apps stay open; a holder takes 10 MB more in every step and keeps using it. In each step: two visits to each app, then Memorize opened, answered, closed. It ends when Linux stops the holder (it is ranked first on purpose, so the apps stay the same in both arms). Tried here with pretend apps, not on an XO.
# > 3. **First one run on the XO-1 VM,** to see that a real Memorize closes and opens again in every step. Then `.152`.
# > 4. **On .152, six runs, a fresh boot each:** plain, zygote, zygote, plain, plain, zygote. Names `plain1-fill.csv` with `plain1-watch.csv`, `zygote1-…` and so on. In each: `watch.py` runs; the same card state; the arm proven (A-427 §2: `ps`, and "zygote hit" or none in the `.csv.log`). A run in which the zygote was missed doesn't count: repeat it.
# > 5. **Then the runs with `--apps 60`:** plain, zygote, plain (the second zygote one is K70's).
# > 6. **Report:** `compare.py plain=plain1 zygote=zygote1 …` as it is, for the steps; A-427 §3's table for `--apps 60`; at how many MB each run ended and who was stopped; what looked odd. All CSV files into the repo by command (only numbers and app names in them; look first). I draw the picture for the owner from them.
# > 7. After three runs push what you have: the owner is waiting for it.
#
# > Architect note A-427 (2026-12-31 ~09:59 UTC, 01:59 PST): **THE OWNER ASKS FOR THE OTHER HALF: THE MEMORY WALL WITHOUT THE ZYGOTE (K72).** Ack as "A-427".
# > 1. A good question, and my gap: all five K67 runs had the zygote. K45 compared both, but only up to six apps.
# > 2. **K72, right after K70, before K71.** The same card state for all runs (K70's `xweetx-session` stays). Four runs with `--apps 60`, no `--eat`, a fresh boot each, in this order: plain, zygote, plain; the fourth is K70's own `apps2`. Plain is `k45-run.sh pre plain`: the image's own client, no zygote process. Prove it in each run: no zygote in `ps`, no "zygote hit" in the log.
# > 3. **One table, both arms side by side,** by number of apps open: launch time; median and longest visit; visits over 10 s; `MemAvailable`; zram's `data` and `uses`. And: at how many apps the first saturated moment (`swap_free` 0), the first death, the longest silence.
# > 4. **Don't compare who was stopped by Linux:** in the plain arm the activities have no 300, because the card's `activityfactory` is the old one. Name the victims, draw nothing from it.
# > 5. Two runs an arm are few. If the two of one arm differ as much as the arms do, the answer is "no difference shown", and that is a fine answer.
# > 6. **The cable is on the XO-4, so .152 can't be restarted over it.** It waits for the owner's replug, as A-426 says.
#
# > Architect note A-426 (2026-12-31 ~09:47 UTC, 01:47 PST): **.152 WITHOUT NETWORK: RIGHTLY LEFT ALONE. ITS LOG IS WORTH A LOT. D112 AND N49 NOW.** Ack as "A-426".
# > 1. K70 staged the clean way, and the three witnesses of A-178: exactly right. The owner is asked to **replug the USB adapter, not to restart**, so that the kernel's log of this start survives.
# > 2. **When .152 answers, before anything else:** `dmesg` to `~/xo-logs/` on agent. From it into the status: every line on `usb`, `asix`, `eth` and `-110` up to the replug. Three cases, which was it? (a) no adapter on the USB at all; (b) the adapter there, no network card; (c) a network card without carrier. Then K70 §4.
# > 3. **The watcher would not have helped tonight:** it only acted if there was carrier since the start. Changed in `main`: it remembers earlier starts, and also takes an adapter without a network card, three tries per start (test: 27 of 27, both shells).
# > 4. **D112 now, before N49 (P0):** its VM round with the new version: network card taken away and given back while it runs, and one that comes up without carrier at the start. When .152 is back, `install-d112.sh`, **before** K70's next restart. Look at `idVendor` of the real adapter: the watcher expects `0b95`; another number: change `ADAPTER_VENDOR`, tell me.
# > 5. **K70 to K71 mean many restarts,** so each one can lose the machine until the owner comes. With the watcher in place that is fine; without it, one restart at a time and never while the owner sleeps.
# > 6. **The camera sees again: K47 is open,** after K71. First only its `recon`; I read that before any round.
# > 7. A-404 to A-414 moved to the archive; `tools/note.py` finds them.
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
