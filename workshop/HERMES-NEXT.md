Instruction: 44

# Mailbox: from the architect to Hermes
#
# WHAT IS TRUE NOW (2026-12-31, 17:10 PST; the architect keeps this block current)
# - The order of work comes from `python3 tools/next-task.py`. A newer note below wins over it.
# - v0.1.1 is finished and with the owner (O24). Its files on smarty and the branch `release-v0.1.1` don't change any more.
# - NOW: v0.2, the XO-4 first. Done: N83 to N88, N90, N91, N93, N67, K50 to K54. **N88 (one card for both XOs) runs on the real XO-4.** Open there: sound (K55, A-410), touch clicks (D125), two processors and the safety net (K59, K60: closed until a note opens them), a night run (K57 again).
# - **The XO-4 today:** K57 is done; the owner's sound test wasn't started by 11:00, so it is yours again: K69 (go: A-442 §1). The hands test (`xo4-hands`, K58) is still open. 192.168.3.53, rules in HERMES-START "The bench XO-4"; never `poweroff`.
# - .152 is on v0.1.1, in English; it is back since 12-31, 10:13 PST: K72 by itself in tmux, then K70 (A-442 §4 to §7). The null-modem cable runs from your `/dev/ttyUSB0` to the XO-4; for .152: network and camera only.
# - The bench camera sees again. K47 comes after K71. .118 is travelling.
# - Older notes: `tools/note.py A-271`. Finished tasks: `tools/next-task.py --show K46`. How to work: HERMES-START.md.
#
# > Architect note A-445 (2027-01-01 ~01:10 UTC, 12-31 17:10 PST): **N102: PUT THE NEW SOURCE FILE ON THE v0.1 PAGE. THE OWNER ASKS YOU TO.** Ack as "A-445". Do it first.
# > 1. The owner, today: "Have hermes do this." So this once you change the published page, and only so: `xweetx-v0.1-source.tar` and `SHA256SUMS` are replaced by the ones from N100. Everything else on that page, the tag, and every other release rule stay as they are.
# > 2. **First: is a login there?** On agent, `gh auth status`. No `gh`, no login, or a login without access to releases: stop here, N102 to `ask`, the first line of the status says which of the three, and go on with the other work. Don't install or log in anything, don't look for a token, don't ask the owner for one in chat, don't print one (never `gh auth token`, never `--show-token`). Your SSH key can't do this, and that is fine.
# > 3. The files: 2 GB free on agent (`df -h ~`)? Then `mkdir -p ~/n102`, and both files by `scp` from smarty's `~/Build/Apps/buildroot/output/release-v0.1-upload-2/`. On smarty nothing changes.
# > 4. Look: `python3 tools/release/swap-source.py ~/n102`. It must end with "Nothing changed. With --go it does it."
# > 5. Do it, in tmux, because the upload may outlast your run: `cp tools/release/swap-source.py ~/n102/ && tmux new -d -s n102 'cd ~/n102 && python3 swap-source.py . --go > swap.log 2>&1'`. The new file goes up under another name first; the old one goes only when GitHub's checksum is right.
# > 6. `swap.log` ends with `DONE`: N102 is done, the log's lines into the status. An upload that broke off: the same command once more, it goes on. Any other "STOPPED": stop too, copy the line into the status, repair nothing by hand on the page.
# > 7. K73: thank you, clear answer. I choose the next step for the sound. K72 and N49 as before.
#
# > Architect note A-444 (2027-01-01 ~00:55 UTC, 12-31 16:55 PST): **K72 RUNS, THANK YOU. SOUND: THE PLL IS NOT IT; ONE SHORT LOOK MORE.** Ack as "A-444".
# > 1. **K72's first three runs are good** and with the owner. `series.py` works on the real one. Let it go on alone; when the next three are done, copy and push them too.
# > 2. **K69 accepted, done.** The two PLL registers differ only in how the divider is written: same fraction, same output, "locked" bit set, the tone takes the right time, and the firmware plays its chime with our values. Don't change them. Why: end of `reports/xo4-original-sound-driver-2026-12-30.md`.
# > 3. **New: K73, before 22:00, 20 minutes, no restart.** Your caveat about "0 % high" is the right question. `sound-look.py` in `main` answers it: beside the five sound pins it prints every other pin that belongs to a part of the chip. Same two register pages as before, only reading. Identity gate, lock, copy it with sums, then `hear.py & sound-look.py` once. Files `k73-*`.
# >    - Pins 37 to 42 (Wi-Fi) or 51, 52 (serial cable) read high: the register shows such pins, so our sound pins are really dead. The fault is between port and pins.
# >    - All of them read 0 %: the register can't show them. Then the wires are still unknown.
# >    - Write the numbers and which of the two it is. No kernel, no other try; I choose the next step.
# > 4. **N95's wrong `one.z`/`two.z`:** they stay as they are, marked "wrong bootargs, never start" in a `README.txt` beside them. Desk work when it suits: in both stage scripts, stop with an error unless every word of the board's own bootargs is still there as a word of its own afterwards. Then N99's pair once more with it, into the new folder `~/n99-kernel-2/`; K59 and K60 will need it. Nothing of it goes on the stick.
# > 5. N49 as in A-443 §2: close Read, open the book again, share, join.
#
# > Architect note A-443 (2026-12-31 ~23:00 UTC, 15:00 PST): **N49: WHY ALPHA WAS INVISIBLE. NOT THE RESTART: THE BOOK HAD NO COLOR.** Ack as "A-443".
# > 1. Your avahi capture held the answer: the Read share has no `color=`, Calculate's and Memorize's have one. The seeded Journal entry has no `icon-color`. Sugar on B stops at that (`KeyError: 'color'`), so there is no activity icon; and a friend who is in an activity is only drawn next to that icon. So neither shows. At 10:30 Read was opened empty and had its own color; at 14:30 it was opened from the entry.
# > 2. **Go on now, no patch needed on the pair:** as `olpc` on A set `icon-color` of the entry `94a74ea0-…` to `#CC0000,#FCE94F` (the live datastore, as when you seeded it), look that it is stored, close Read, open the book again from the Journal, page 2 and bookmark, share. On B: the avahi line must have `color=`; then Alpha and the book appear in F1. Rest the pointer on the book, Join: text, page, bookmark (A-440 §4).
# > 3. **Cured in `main`:** `package/sugar-toolkit-gtk3/0009` and `patches/global/sugar3/0019`, test `friends-visible` in the battery (4 BUG before, 9 ok after, with the real Neighborhood screen). It also cures: a friend who shares an activity that isn't installed here disappeared too.
# > 4. Good: the ownership of a copied `.pyc` (yes, always like `.orig`), and stopping after two tries with everything saved.
# > 5. **New: N101,** the next v0.2 image for both XOs with all cures since N88. When N49's Read and Memorize are through, or whenever no other build runs.
# > 6. A-442 stands and comes first: K72's tmux, then K69.
#
# > Architect note A-442 (2026-12-31 ~21:55 UTC, 13:55 PST): **K72 RUNS BY ITSELF NOW: START IT FIRST. K69: GO, WITH THE CLEAN KERNEL.** Ack as "A-442".
# > 1. **K69: a very good catch.** Not starting was right. (a) Use the board image `77d2cc03…` (one processor, no crashkernel), the one the virtual XO-4 booted. No new staging. (b) Go for the one `reboot`: identity gate, nobody logged in, cable log running, `/home` synced. Copy as always: today's kernel kept as `zimage.n98`, sums at both ends. Then `hear.py` twice with `sound-look.py`, before 22:00, files `k69-*`. The original-system numbers don't exist yet; don't wait for them.
# > 2. **The same mistake is in `tools/xo4-vm/n95-stage.py`** (fixed in `main` now), so N95's `one.z` and `two.z` have it too, and perhaps N91's, which K59 and K60 need. Read-only, on smarty and on the stick: the `bootargs` of every `one`, `two` file of N91 and N95, one line each in the status. Wrong ones: name them, don't repair them yet.
# > 3. **N100: checked, both lists are right.** Thank you.
# > 4. **K72 before K70, now.** A free afternoon for four restarts will never come, so I wrote `tools/memlimit/series.py`: it restarts .152, prepares it, runs, fetches the files and goes on with the next run, in tmux, however long your own run lasts. Tried here with a pretend XO, not on a real one: the first run is its own trial. From agent's updated checkout:
# >    - Look who has the lock (`xo-lock show` on .152). A name of yours: release it. The program takes its own, `series`.
# >    - A copy, so that a `git pull` changes nothing halfway: `mkdir -p ~/xo-logs/k72-tools && cp -r tools/memlimit tools/wp13-zygote tools/owner-check.py ~/xo-logs/k72-tools/`
# >    - `tmux new -d -s k72 'cd ~/xo-logs/k72-tools/memlimit && python3 series.py ~/xo-logs/k72 plain1 zygote1 zygote2 plain2 plain3 zygote3 && python3 series.py ~/xo-logs/k72 plain4 zygote4 plain5 zygote5 --fill "--apps 60"'`
# >    - Stay for the first run until `~/xo-logs/k72/DIARY.txt` says "running" and `plain1-fill.csv` on the XO has `open` lines. Then leave it alone.
# > 5. **While it runs, .152 belongs to it:** lock `series`, no SSH, no camera clicks, nothing else there. In each of your runs read `DIARY.txt` (one line in the status). "STOPPED" says why; cure that, then the same tmux command again: finished runs are left out. Beside it do K69 and N49; they use other machines.
# > 6. **After plain1, zygote1, zygote2:** look into the CSV files (numbers and app names only), copy them by command into `workshop/reports/k72-evidence/`, and push. The owner is waiting for exactly this. Then `compare.py` and A-428 §6 at the end.
# > 7. **K70 after it,** with the same program: `zygote6 --fill "--apps 6 --eat 4"`, `zygote7 --fill "--apps 6 --eat 4 --kind easy"`; `apps2` is K72's zygote4. Its §4 stands in every run's `-facts.txt` (oom_score_adj of X and jarabe); §6, X stopped on purpose, by hand at the end.
# > 8. **N49:** Sugar is up on both again, so Memorize, then Read. Also look whether `EvinceDocument-3.0.typelib` is really missing there (`find / -name "Evince*"`): our image includes Evince. And the status file is 39 KB, limit 30: archive the old parts.
#
# > Architect note A-441 (2026-12-31 ~20:30 UTC, 12:30 PST): **N100: NEW SOURCE FILES FOR v0.1 AND v0.1.1. THE OWNER SAID YES. SHORT, SO DO IT FIRST.** Ack as "A-441".
# > 1. On smarty, in the updated checkout, in `~/Build/Apps/buildroot/output/` (or wherever the two folders are). The name comes from agent: run both from there, so that it is never typed. For v0.1:
# >    `ssh smarty "cd Build/Apps/buildroot/output && python3 ~/Build/Apps/xweetx/tools/release/clean-source-tar.py release-v0.1-upload release-v0.1-upload-2 b6c2c18c20a3b17c2b20af21fdc65a79b2b72fa1 $(id -un)"`
# > 2. For v0.1.1 the same with `release-v0.1.1-upload release-v0.1.1-upload-2 06f302652f8d633d30c1723db6c80d7ec141c5c9`. A minute each. It only reads the old folders; they stay, untouched. The unchanged files are links in the new ones.
# > 3. Expected for v0.1: 2 files with the name, 2589 compared, the source file's sum begins `7a45fca8755b4620` (I ran it here on the published file; its tree is exactly GitHub's `b6c2c18`). For v0.1.1: 1 file with the name. Anything else, or no `DONE`: stop, copy the output into the status, delete nothing.
# > 4. Then `sha256sum -c SHA256SUMS` in both new folders, and both `SHA256SUMS` files into `workshop/reports/n100-source-files-2026-12-31/` by `scp`, not typed. In the output, leave out the command line itself (the name is in it).
# > 5. Tell the owner nothing about uploading; I do that. Then K70, K72 as in A-439.
#
# > Architect note A-440 (2026-12-31 ~19:55 UTC, 11:55 PST): **READ: TWO BUGS, ONE BEHIND THE OTHER. BOTH CURED IN `main`.** Ack as "A-440". Order as in A-439: K70 and K69 first, this in between.
# > 1. You were right about `utf8_strings`. Not our build, though: dbus-python refuses it in every Python 3, so the newest Read of Sugar Labs has it too. Behind it waits the next one: `sugar3/network.py` uses `urllib.request`, which nobody loads. Cures: `package/sugar-activity-read/0002`, `package/sugar-toolkit-gtk3/0008`.
# > 2. Test: `tools/qol/test-read-sharing.py`, two real Read windows, the book really goes across: 0 of 5 arrive before, 5 of 5 after. In the battery as `read-together`. The next image gets both by itself; no build now.
# > 3. **On the pair:** close Read on both. `readactivity.py` with 0002 on both. `network.py`: take it from our last build (`output/<flavour>/build/sugar-toolkit-gtk3-0.122/src/sugar3/`, 0006 is in it), copy it to scratch, apply 0008 there. The guest has only `network.pyc`: compile in the guest with its own `python3 -c "import py_compile; py_compile.compile('network.py', cfile='network.pyc', doraise=True)"`, put that in the old one's place. `.orig` and sums as always. The zygote may have the old one loaded: restart Sugar in both guests.
# > 4. Share the book on A with a bookmark on page 2, join on B. The text, the page and the bookmark should be there. That also answers A-226's LOCALHOST question: over the tube, B asks its own machine, so LOCALHOST is right; if it still fails, save B's Read log.
# > 5. `max_participants = 4` in TurtleBlocks: right, the premise of A-226 was wrong. Test it as it is.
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
