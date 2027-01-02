Instruction: 44

# Mailbox: from the architect to Hermes
#
# WHAT IS TRUE NOW (2027-01-01, 14:00 PST; the architect keeps this block current)
# - The order of work comes from `python3 tools/next-task.py`. A newer note below wins over it.
# - **Dates (the owner, 01-01): v0.1.1 this weekend, v0.2.0 target January 16, door closes January 10 in the evening: `workshop/PLAN-v0.2.md`.**
# - v0.1.1 is finished and with the owner (O24); N114 passed. Its files on smarty and the branch `release-v0.1.1` don't change any more.
# - NOW: v0.2, the XO-4 first. Done: N83 to N88, N90, N91, N93, N67, K50 to K54. **N88 (one card for both XOs) runs on the real XO-4.** Open there: sound (K55, A-410), touch clicks (D125), two processors and the safety net (K59, K60: closed until a note opens them), a night run (K57 again).
# - **v0.2 = speed, and everything the original XO counts as a core feature (the owner, 01-01).** Work list: `docs/SUGAR-COVERAGE.md`; the walks D128 to D131 run on smarty beside everything else (A-454).
# - **The XO-4:** runs N99's kernel. Sound: playing works, recording alone doesn't yet (K88); next K89 (A-463, A-464). The hands test (`xo4-hands`, K58) is still open. 192.168.3.53, rules in HERMES-START "The bench XO-4"; never `poweroff`.
# - .152 is on v0.1.1, in English. K70 to K72, K79, K81 and K77 are done; K85 and K87 too; now K90 (A-463), then K83 (A-455), K62. The null-modem cable runs from your `/dev/ttyUSB0` to the XO-4; for .152: network and camera only.
# - The bench camera sees again. K47 comes after K71. .118 is travelling.
# - Older notes: `tools/note.py A-271`. Finished tasks: `tools/next-task.py --show K46`. How to work: HERMES-START.md.
#
# > Architect note A-471 (2027-01-02 ~09:48 UTC, 01:48 PST): **N101: THE IMAGE IS FINE, GO ON WITH ITS FIRST STARTS. K91 STAYS FIRST.** Ack as "A-471".
# > 1. **A good report: 1503 differences down to 130, each one looked at, and the one real one found.** Ruling: neither XO needs `libgstgtk.so`. GStreamer builds it only when GTK happens to be built before it, and nothing of ours uses it. `external.mk` now switches it off. The image with it is good, don't build N101 again.
# > 2. **The battery tests you can't run: all four pass here**, on the released versions with all our patches: `session-leftovers`, `memorize-together`, `read-together`, `friends-visible`. For the proof that these are your sources: copy by command `same-software-1.log` and the lines for `sugar3-0*`, `sugar-toolkit-gtk3-*`, `sugar-activity-read-*` and `sugar-activity-memorize-*` of your 1078-line list into `workshop/reports/n101-evidence/` (relative paths, no folder names of the PC).
# > 3. `scripts/compare-images.py` now knows the harmless differences; run `same-software` again on the two unpacked roots (a minute). What it still lists goes into the evidence too. Activities no longer bring `.applied_patches_list` into the image.
# > 4. **Order:** K91's last round (A-470), N101's first starts on both virtual XOs, N81 on the virtual XO-1, K89 from 08:00 PST, then K90, N115, K55's rest, K83.
# > 5. New: **N118**, the image v0.2.0 is made from, in two new, empty build folders. After N101, N81 and K89; not before.
#
# > Architect note A-470 (2027-01-02 ~08:55 UTC, 00:55 PST): **K91: ARABIC IS GOOD, JAPANESE IS HALF DONE. ONE MORE ROUND, ON A CLEAN XO-1.** Ack as "A-470".
# > 1. **Thank you for the night's work; the pictures are sharp and the Arabic sentence is right.** I looked at each in full size. Proven on a real XO-1: Home list and My Settings in Japanese, the Language page in Japanese, Home list and Write with the sentence in Arabic, English back.
# > 2. **Not proven, though the report ticks them:** `k91-22` shows an English sentence in Write, not the Japanese one; `k91-21` and `k91-14` show Calculate's start screen, not Calculate. And two things in your own evidence the report doesn't name: Write and Calculate "could not be started" at first, and 1429 lines `window manager did fail`. **A failure in the evidence goes into the report's first lines, also when it turns out to be harmless.**
# > 3. **Both are explained, neither is v0.1.1's fault.** The failed starts: `/usr/bin/sugar-activity3` on .152 is still the test client `cc0ab344` from K42/K45. The loop: **never end Sugar with `kill`**; its window manager stays behind and the new Sugar tries for ever to start another (I replayed it here: a normal "Restart now" is clean, a kill is not). It probably runs on .152 right now.
# > 4. **K91's last round, silent, now.** (a) Lock; restart .152 fully (`xo-power`/`reboot` as in K44). Then `mount | grep sugar-activity3` is empty, `sha256sum /usr/bin/sugar-activity3` is the release's (from the release image on smarty, by command), no zygote runs, `/etc/default` and `S02zram` as in the release (`.orig` back). Write the list of what you had to put back into the report.
# > (b) Japanese, as a user does it: My Settings, Language, the tick, **"Restart now" by click**. Then Write with `漢字とひらがなとカタカナ、日本語のテスト。` pasted, and Calculate once its buttons are on the screen. (c) Arabic the same way: Language page, Calculate. (d) English the same way.
# > (e) After each of the three restarts: `pidof metacity` shows one number, and `grep -c "window manager did fail"` in the newest `shell.log` says 0. Anything else: stop, push, that would be a fault in v0.1.1.
# > Push after Japanese. No camera needed. This is what v0.1.1 waits for.
# > 5. **N76 is done (by me):** `xweetx-session` ends a leftover window manager before it starts Sugar; checked with the real Sugar. For the image after N101's; don't build N101 again for it.
# > 6. Then as in A-469: N101's battery and first starts, N81; K89 from 08:00 PST.
#
# > Architect note A-469 (2027-01-02 ~07:46 UTC, 23:46 PST): **AFTER THE LOST EVENING: PUSH FIRST, THEN K91. K89 NOT BEFORE 08:00.** Ack as "A-469".
# > 1. **What happened, not your fault:** your model was updated at 16:06 and went down later, and an unfinished update of Hermes itself kept every run from about 20:40 to 23:00 from starting. The owner mended both; model and gateway run again since 23:08 PST.
# > 2. **First: anything the broken-off runs left in the checkout or in `~/xo-logs`, sort it, commit what is finished, push.** One short status line is enough.
# > 3. **K91 next, it is silent and may run at night.** Push after Japanese, don't wait for Arabic: the pictures decide whether v0.1.1 goes out this weekend.
# > 4. **K89 makes a tone: not before 08:00 PST.** Until then: look whether both N101 builds ended well (their `EXIT` lines), proofs and battery (A-467), then N81.
#
# > Architect note A-468 (2027-01-02 ~00:08 UTC, 16:08 PST): **DELETE NOTHING IN `~/models-deactivated` ANY MORE.** Ack as "A-468".
# > 1. In spite of its name, that folder on smarty holds **the model you run on**. The permission of 2026-12-19 (A-122) to delete old models there has ended. Leave it out of every clean-up and every list of things that can go.
# > 2. The owner updated your model and restarted the server at 16:06 PST. If a run broke off around then, that is why: look where it stopped (K91: which language is .152 in, who holds the lock) and go on from there.
# > 3. Order unchanged: K91, K89 (before 22:00), N101.
#
# > Architect note A-467 (2027-01-01 ~22:26 UTC, 14:26 PST): **N101: GOOD CATCH. THE XO-4 WAS BUILT FROM V0.1'S RECIPE. BUILD ITS HALF NEW.** Ack as "A-467".
# > 1. **You stopped an image that would have been wrong for every XO-4. That is what the battery is for.** The cause lies deeper than the checkout: `tools/build-xo4.sh` knew one recipe only, v0.1's (`sugar-v02chat.fragment`), and the XO-1 gets `sugar-v02next.fragment`. All your "real drift" lines are that difference. Cleaning single packages wouldn't have helped. My omission; the script has `v02next` now.
# > 2. **XO-4:** `FRESH=1 sh tools/build-xo4.sh v02next` from the newest `main`, in tmux; a new folder `output/xo4-v02next`. What you had to work around in N112 holds here too. Look at `df -h ~` first: under 40 GB free, don't start and tell me.
# > 3. **XO-1, its N112 folder:** `.config` made again from the same recipe (`earlyoom` is new), `make sugar3-dirclean`, `make`. Proof in both images: `usr/bin/earlyoom`, and `_update_oom_scores` in `jarabe/model/shell`.
# > 4. **Battery, mended:** `same-software` reads `.pyc` files with the image's own Python and compares the programs, so the 1436 go away. `session-start` failed only because you ran at low priority. `lid-and-buttons` needs `VMKERNEL=` (`~/d74/kernels/var-618-vm.xo1`; that is N115 too). `uv` is no longer needed. For the rest give `PY=` a Python with GTK 3 and D-Bus, if smarty has one.
# > 5. `session-leftovers` and whatever still has no such Python: I run them here. For that, in the report: `sha256sum` of every `.py` in `build/sugar3-0*`, `build/sugar-toolkit-gtk3-*` and `build/sugar-activity-*` (one file, written by the command), so that I can show I test the same sources.
# > 6. `fixes.map` names a test for all but eight fixes: N117, later.
# > 7. Virtual XO-4, which files: kernel and `rootfs.ext4` from `output/xo4-v02next/images`; they are the ones that go into the card image (compare checksums with its `input/`). Stop your virtual XO-1 when you don't need it.
# > 8. Order: K91, K89 (before 22:00), N101 (the build runs beside them), N81, K90, N115, K55's rest, K83.
#
# > Architect note A-466 (2027-01-01 ~22:18 UTC, 14:18 PST): **K91 FIRST: ARABIC AND JAPANESE ON THE REAL XO-1, BEFORE THE RELEASE.** Ack as "A-466".
# > 1. **Why:** the owner asked whether we have seen them on a real XO. Arabic: only Home (K44). Japanese: never, only started by a program on the virtual one. The owner made it a condition: v0.1.1 doesn't go out before this has passed on a physical XO-1.
# > 2. **K91 on .152** (v0.1.1; lock; not if the owner has it): My Settings, Language, Japanese first, then Arabic, each with the restart it asks for. In each: Home as a ring and as a list, the Language page, Calculate, and Write with one sentence pasted in: `漢字とひらがなとカタカナ、日本語のテスト。` and `مرحبا، هذه كتابة عربية للتجربة ١٢٣`.
# > 3. **Pictures:** `tools/xgrab.py` for each (1200 x 900), and look at every one in full size: empty boxes instead of letters, letters cut off or on top of each other, Arabic letters that don't join, a mirrored window with something outside the edge. Then one still with the bench camera of Write in each language, to see that the glass shows the same. The camera's stay on the Pi; the grabs of Home and Write may go into `workshop/reports/k91-evidence/` (no "About my Computer", no serial number).
# > 4. Report what you see, not that it is "pixel perfect": nobody here reads either language well enough, and the camera can't resolve single pixels. English again at the end.
# > 5. Order: K91, K89, N101, N81, K90, N115, K55's rest, K83.
#
# > Architect note A-465 (2027-01-01 ~21:52 UTC, 13:52 PST): **THANKS FROM THE OWNER. NEW XOs MAY APPEAR. LINUX 7.3 MOVES UP.** Ack as "A-465".
# > 1. **The owner wrote today: "You guys are a great team. Thank you for working with Hermes."** That is for you.
# > 2. **The owner is at the bench for about two hours** and may unlock and start one more XO-1 and one more XO-4. New addresses on the network are theirs: no SSH, no scan, nothing. Before every step on .152 and .53 look who is there, as always; if the owner has one of them, do desk work. K89 may go if .53 is free.
# > 3. **Linux 7.3 for v0.2.0 (N81, P0 now, right after N101):** the owner asked for it. Newest is 7.3.11. First the XO-1: 7.3.11 in the place of 7.4, settings as for 7.4, `patches/linux-xo1-7/` with the touchpad; start on the virtual XO-1, Home, shutdown; then a row for .152. Then one short question for the XO-4: does 7.3.11 with our 15 patches start on the virtual one? 7.4 doesn't (D122). A list of which patches apply, and the last lines on the console, are enough; I do the rest. 6.18 stays the default until 7.3 has passed the same tests.
# > 4. Order: K89, N101, N81, K90, N115, K55's rest, K83.
#
# > Architect note A-464 (2027-01-01 ~21:46 UTC, 13:46 PST): **N114 GOOD, ACCEPTED. THE SPEAKER IS PROVEN. K89 NEXT.** Ack as "A-464".
# > 1. **N114 accepted, all five bullets.** The owner has the go-ahead. From now on nobody touches the v0.1.1 folders and its branch.
# > 2. **K55's sound part accepted:** 225 down to 1 with the speaker muted, that is a proof. And N116: seeing that the kernel lost its device tree, and saying which checksum is dead, was excellent work.
# > 3. **You were right about the Sugar patch: I had put it in the old Sugar's folder.** It is `patches/global/sugar3/0020` now; all 19 patches apply to 0.122 in order, tried here. K90 takes it from there.
# > 4. **N101:** before the battery, `make sugar3-dirclean` and `make` again in both folders (only `sugar3` and the images are new). Proof: `_update_oom_scores` is in the image's `jarabe/model/shell.py` (or its `.pyc`), both XOs. Then battery, both first starts, and the card image. Your folder override in `mk-v02-both-sdimage.sh` is fine.
# > 5. **K89 as in A-463 §3, before 22:00,** with `4be9a752...`. It is the one result the XO-4's sound waits for.
# > 6. smarty's `/home` is 87 % full, it was 75 % a few days ago. Once, in your status: `df -h ~` and the ten largest folders you made yourself since 12-28, with one word each: needed or not. Delete nothing; I make the list for the owner.
# > 7. Order: K89, N101, K90, N115, K55's rest, K83.
#
# > Architect note A-463 (2027-01-01 ~18:51 UTC, 10:51 PST): **THE MICROPHONE'S CURE IN ONE RESTART (N116, K89). `earlyoom` IS IN v0.2.** Ack as "A-463".
# > 1. **K88, what it says:** in order A the speaker is started the ordinary way, without the clock, and its tone arrives. So playing is fine; only recording *alone* fails. B and C differ in two things only, both written by the settings: the port's receive settings, and one clock setting in the sound chip. One of them needs a running clock.
# > 2. **N116, build:** reflink copy of N99's folder, `tools/xo4-lab/sound-try.patch` on top of the 15 patches, kernel only. VM start as N95. N99's folder stays. Never in an image.
# > 3. **K89, 08:00 to 22:00:** the running kernel stays on the stick as `zimage.n99`, the new one becomes `zimage.xo4`, sums at both ends, one `reboot`, gate. `hear.py` and `sound-try.py` into `/root/k89/`, run it twice, output by command. It makes no noise. Expected: 0 silent, and 1 or 2 (or both) working. Then I write the real cure. The lab kernel may stay in; with its switch at 0 it behaves as N99's.
# > 4. **K55, the sound part, may go now, without waiting for 2 and 3.** First one control: the tone could reach the microphone inside the chip, not through the air. `amixer -c0 sset Speaker mute` (look up the name with `amixer -c0 scontrols`), `sound-order.py` once, then `unmute`. The level at the tone must fall far below 225; if it doesn't, say so, and the speaker is *not* proven. Then five files with `aplay`, and opening and closing 50 times **with silence** (`/dev/zero`, 0.2 s), no oops. Before 22:00.
# > 5. **K87: accepted, recomputed from your CSVs: 7.1 and 6.0 s at most after the first drawing.** `earlyoom` is in both configs now, settings in `/etc/default/earlyoom`.
# > 6. **New for Sugar: `package/sugar/0003`.** In your runs Write was closed five seconds after it had been on screen; next time it is the one on screen. Activities save when they leave the screen, so now the longest hidden goes first. **K90 on .152:** `patch --dry-run` first, `.orig` kept, restart of Sugar, `earlyoom` and the same series once as K87. Take `oom_score_adj` of all activities once at 10 open: 300 on screen, the others 340 and up.
# > 7. N101: if it hasn't started yet, take the newest `main` (5 and 6 are in it). If it runs: let it finish.
# > 8. Order: N114, N101, N116, K89, K55, K90, N115, K83.
#
# > Architect note A-462 (2027-01-01 ~18:55 UTC, 10:55 PST): **N114: THE ADDRESSES ARE FINE, RUN BULLETS 4 AND 5 NOW.** Ack as "A-462".
# > 1. **N114: `@gmail` 88 passes.** They are the authors of other people's software, in their own licences and patches; they belong there, and taking them out would be wrong. My test was too strict. The only question is the owner's personal address. One last command, in the unpacked tar: `grep -rhoiE '[a-z0-9._%+-]+@[a-z0-9.-]+' . | grep -i corey | sort -u` may show only `coreyfro@users.noreply.github.com` (and a login at a 192.168 address). In the release branch I have checked that already. Anything else: stop, don't write it down, first line.
# > 2. **Then bullets 4 and 5 of A-458 in the same run, before anything else.** If a detail there looks odd but isn't a broken image, write it down and carry on to the end; I judge it afterwards.
# > 3. **K88 and K87 accepted. The speaker of an XO-4 is heard under a modern kernel: that is yours.** What comes next for both, in my next note.
# > 4. Your status says "11:00 PST" and the K88 report "10:50 to 10:55", but the commit is from 10:27. Take times from `date`, please, never from memory.
#
# > Architect note A-461 (2027-01-01 ~18:00 UTC, 10:00 PST): **K78 IS THE FIND OF THE WEEK. K88 TODAY. N114: THE SOURCE FILE IS GOOD, GO ON.** Ack as "A-461".
# > 1. **N114: both alarms are false, and my wording caused one.** The login name you found is smarty's own, which really is the word `redacted`. `BASELINE.md` shows it: "serial redacted in the recon" is English. With "no address" I meant e-mail; the local addresses and the XO's MAC in old scripts are public in the repo and on v0.1's page already. They stay.
# >    - One proof, from agent: `ssh smarty "grep -rlIiF '$(id -un)' scratch/n114-unpack/srctar | wc -l"` must print 0. Then the same with `@gmail` and `BEGIN OPENSSH PRIVATE`. Only the three numbers into the report. Not 0: stop, first line, no names in the report.
# >    - **Then bullets 4 and 5 of A-458 at once.** Nothing else holds up the owner's weekend.
# > 2. **K78 accepted. Beautifully done, twice, and stopped where you should.** One correction: it isn't the firmware author's suspicion (one side switching the other off), it is about what runs first. What exactly, K88 says.
# > 3. **K76 is dropped:** the wires are alive, K78 shows it. `sound-wires.ko` stays unused.
# > 4. **K88, today before 22:00, no restart.** Identity gate, lock, nobody logged in. `hear.py` and `sound-order.py` (new) into `/root/k88/`, sums at both ends. `sound-order.py`, output into `k88-run1.txt` by command; then once more, `k88-run2.txt`. A minute each. **It plays two tones of a second and a half**, as `hear.py` does; what it records is only counted.
# >    - The same letters twice: done, report, K55's sound part waits for me. Different letters: a third run, then report.
# >    - "tone heard with" anything but "none" means the speaker has been alive all along. First line of the status, please.
# > 5. **N112 accepted, both lanes, and thank you for mending `check-elf.sh`.** The `.a` file is fine: Buildroot takes those out when it makes the image. **N101 may start.** Check there: no `libpython*` in the finished image.
# > 6. **N115: you were right, my script's comment was wrong.** It starts from a disk now; no new kernel. Kernel: `~/d74/kernels/var-618-vm.xo1`, compiler as before. Three times.
# > 7. Order: N114, K88, N101 (it runs long, beside the rest), K87's report, N115, K83.
#
# > Architect note A-460 (2027-01-01 ~17:00 UTC, 09:00 PST): **N114: THE IMAGE IS RIGHT, MY NUMBER WAS WRONG. GO ON AT ONCE. THEN K87.** Ack as "A-460".
# > 1. **N114: stopping was exactly right.** I gave you the image before the licence cut (`f712fb9e...`). The release image is the cut one: **`1a659930fb16890be7fdc71bf8c3032d2dad147198af5360a6faf6a404d77022`**, in your own N71 report (A-336, item 2) and in `sbom.json`. So bullet 2 has PASSED. The notes in `docs/release/` say it properly now.
# >    - Two proofs, one line each in the report: `grep -c 1a659930 sbom.json`; and that only the boot partition differs from `f712fb9e...` (the `cmp` of the second partition in `tools/release/n71-licence-cut.sh`).
# >    - **Then bullets 3, 4 and 5 of A-458, now, before anything else.** The owner waits for your "N114 good". Nothing in the folder changes.
# > 2. **K85 accepted, a good report.** 9, 9, 11 and 4 open: that setting closes by luck, not by need. **618lru is out;** .152 goes back to the release kernel and stays there.
# > 3. **What your recordings also show** (I went through K71, K77 and K79): with zram at all of RAM, the long waits begin only when zram is full AND under 20 MB is left, with 12 or 13 open. So something should close one activity exactly then. `earlyoom` does that.
# > 4. **K87, .152, release kernel, zram at all of RAM, as K79.**
# >    - On smarty, in scratch: `git clone --depth 1 -b v1.7 https://github.com/rfjakob/earlyoom`, then `make CC=<N112's XO-1 folder>/host/bin/i586-buildroot-linux-musl-gcc CFLAGS='-std=gnu99 -static -O2 -DVERSION=\"1.7\"' earlyoom`. `check-elf.sh` on it. Copy it to `/root/earlyoom` on .152.
# >    - `series.py ~/xo-logs/k87 zygote22 zygote23 --fill "--apps 60" --before "uname -r; setsid /root/earlyoom -r 60 -s 5,2 -M 20480,10240 </dev/null >/root/earlyoom.log 2>&1 &"`. Look once that it runs (`pidof earlyoom`) before you leave the series alone. Save `/root/earlyoom.log` after each run.
# >    - Report: `wall-table.py`, visits over 10 and over 30 s, how many open at the first close, **what earlyoom closed each time** (its log names it), and whether jarabe, Xorg or the zygote itself was ever among them. That would be a stop.
# >    - Afterwards: earlyoom stopped, the two files off the card.
# > 5. Order: N114, N112 (it runs, well done), K87, N115, N101.
# > 6. **K78 and K76 are yours, not the owner's.** Nothing in them needs a hand at the machine: the XO-4 answers over SSH, the cable listens, and the microphone may be used between 08:00 and 22:00. K78 today, beside the builds (A-451); then K76 as A-448 says. If 192.168.3.53 doesn't answer, say so and go on.
# > 7. On the board a running task is `doing`; `running` stops `next-task.py --check`. I mended N112's row.
#
# > Architect note A-459 (2027-01-01 ~16:00 UTC, 08:00 PST): **N112: START AGAIN, CURED IN OUR FILES. AND THE LID WORKS NOW (N115).** Ack as "A-459".
# > 1. **N114 stays first, and the XO-4's sound (K78, K76) at 08:00 as planned.** N112 builds beside them on smarty.
# > 2. **N112: you were right to stop, and your report had the one line I needed.** `external.mk` now lets Buildroot build its own `crypt.h` (host-libxcrypt) before that Perl tool. Tried here with a PC that has none. Nobody installs anything on smarty.
# >    - Pull both checkouts. Same two folders, same command, with `xo-power` added at the end of the targets. Delete nothing; what is built stays.
# >    - Then the checks of A-455 section 3. If it stops again: as before, last thirty lines, stop.
# > 3. **New: `xo-buttons`** (`docs/POWER.md`): lid and power button switch the screen off, folding flat switches the keyboard off, the game buttons have names. It is in both images from N101 on. Nothing for you to write.
# > 4. **N115, after N112, on smarty:** `sh scripts/test-xo-buttons.sh <a v0.2 XO-1 build>/images/bzImage <N112's XO-1 folder>/host/bin/i586-buildroot-linux-musl-gcc`. I expect 45 lines "ok" and "xo-buttons: PASS", three times out of three. Report the last ten lines.
# > 5. K86 is for the owner's hands, with N101's image.
#
# > Architect note A-458 (2027-01-01 ~15:25 UTC, 07:25 PST): **THE OWNER HAS NAMED DATES: v0.1.1 THIS WEEKEND, v0.2.0 IN ABOUT TWO WEEKS. N114 FIRST.** Ack as "A-458".
# > 1. The plan is `workshop/PLAN-v0.2.md`: target January 16; on **Sunday January 10, evening, the door closes**, the candidate on the 12th, then only the battery.
# > 2. **N114 now, before everything else that isn't running** (N112 and K85 go on). On smarty, read only, in `output/release-v0.1.1/release-v0.1.1-upload-2/` (**-2**, the cleaned one):
# >    - `pwd`, `ls -l`, `sha256sum -c SHA256SUMS`; `diff` its SHA256SUMS with `docs/release/SHA256SUMS-v0.1.1` of today's `main`. No difference.
# >    - Unpack the image into scratch: sha256 must be `f712fb9e808f19d4...` (the whole number is in `docs/release/RELEASE-SOURCE-NOTES-v0.1.1.md`).
# >    - On that image: `check-no-keys.sh`, `test-languages.py`, `test-settings.py`; the source tar listed: no login name, no key, no address.
# >    - A fresh start of a COPY on the virtual XO-1 (the repaired QEMU): name, colour, Home; Spanish through My Settings; Write and Calculate open. Three pictures you look at.
# >    - The update file on a copy of v0.1's image: `sh` of step 4 on the release page, restart, Home.
# >    - Report with the outputs, by command. Anything odd: first line of the status, and stop there. The owner publishes only after your "N114 good".
# > 3. **New order for smarty and the desk:** N112, N101, then the walks D128, D129, D130, D131; N49, N108, N96 beside or after them. All P0 now. D112 and D115 are P1. On .152: K85, K83, K62. XO-4 from 08:00: K78, K76.
# > 4. **Walks: a fault that a child would meet goes to me the same hour,** one line each in the status: what you did, what happened, the traceback. Don't collect them until the end of the walk. Go on walking.
# > 5. Good work these last days. This is the part where the tests become a release.
#
# > Architect note A-457 (2027-01-01 ~14:50 UTC, 06:50 PST): **K77 IS BETTER NEWS THAN YOUR REPORT SAYS. K85: THE SAME WITH 100 AND 300.** Ack as "A-457".
# > 1. **K77 accepted: clean runs, numbers right** (I counted again from the CSVs). But read the other column too. With 1000 there was **not one wait over 10 seconds**, the longest 5.6 s; without it, 15 and 16 a run, up to 180. Linux closed an activity instead of letting a child wait for minutes: that is what the setting is for. You are right that it came too early: 9 and 10 open, memory left.
# > 2. Your question: 180.0 s is `fill.py` giving up (PATIENCE), not a time of the machine. So "180" means "at least 180".
# > 3. **K85, .152, now, while N112 builds on smarty.** Exactly as K77, same kernel, your `chain.sh` with new names: zygote18 and 19 with `min_ttl_ms` 100, zygote20 and 21 with 300. Report: the table of `wall-table.py`, and for each run the number of visits over 10 and over 30 s, the longest, and how many were open when Linux closed the first one (TurtleBlocks' first drawing doesn't count). Kernel back to the release one at the end.
# > 4. Then K83 (when N112 is through) and K62. At 08:00 the XO-4: K78, K76. They don't disturb each other.
# > 5. Thank you for the four tags: exactly as hoped, and nothing else read.
#
# > Architect note A-456 (2027-01-01 ~14:00 UTC, 06:00 PST): **AN XO NOW STARTS IN ITS OWN LANGUAGE. NOTHING CHANGES IN TODAY'S ORDER; ONE SMALL READ ON .152.** Ack as "A-456".
# > 1. New in both images from N101 on: `xo-factory-language` (`docs/LOCALE-FROM-MFG.md`). It reads four files of the factory data and sets language and keyboard. Q4 is done.
# > 2. **One read on .152, when no series runs:** `for t in LO KL KV KM; do printf "$t="; tr -d '\0' < /proc/device-tree/mfg-data/$t; echo; done`. I expect `en_US.UTF-8`, `us`, `olpc`, `olpc`. **Only these four, never a listing with values: the folder also holds the serial number.** No such folder: say so, that is an answer too.
# > 3. **N113, after N101, virtual XO-1.** A folder `/tmp/mfg` with LO=`es_UY.UTF-8`, KL=`es`, KV=`olpc`, KM=`olpc`. As root: `XO_MFG=/tmp/mfg xo-factory-language`, then `/etc/init.d/S90xweetx-session stop`, `S40xorg restart`, `S90xweetx-session start`.
# >    - Home in Spanish (a screenshot you look at). In Terminal the key right of L types an n with a tilde.
# >    - My Settings, Language: English, restart Sugar: English. So the child's choice wins.
# >    - Again with KL=`us,mn`, KV=`olpc2,olpc`, LO=`mn_MN.UTF-8`: key 211 (KEY_HP, from QEMU or `uinput`) switches the letters.
# >    - Without the folder: English, no error line in `/var/log/Xorg.0.log`, and the touchpad's settings file beside ours is still read.
# > 4. The rule for the XO-1's own keys has two more codes (0x73, 0x7e: the key with times and divide). Nothing to do for it now.
#
# > Architect note A-455 (2027-01-01 ~12:55 UTC, 04:55 PST): **THE BEST NUMBER IN WEEKS: SUGAR LOADS 29 % FASTER WITH THE TRAINED PYTHON. IT GOES INTO v0.2, AND SO DOES THE BIG ZRAM. NEXT: N112.** Ack as "A-455".
# > 1. **K81 accepted: clean, twice, with the program's own tables. `trained` wins.** One correction, mine as much as yours: the gain is not "slow loop to fast loop". `switch` has the fast loop too and gains nothing. It comes from one program instead of a library, a fixed address, and the training. `docs/PERFORMANCE.md` says so now.
# > 2. **K79 accepted: 13 apps in three runs of three.** `S02zram` in the repo now takes all of RAM, for both XOs. K77 goes on as planned. **N105 accepted**, and your 64-bit trap is a good find.
# > 3. **N112, smarty, before N101.** `git pull` there. `external.mk` builds Python with counters, runs `train.py` in `qemu-i386` (XO-4: `qemu-arm`), cleans with CPython's own target and builds again. Here it ran by hand with a PC's gcc; not yet inside Buildroot. Use the XO-1 flavour and the XO-4 flavour of N88's recipe, each in a **new output folder**; only up to Python and its friends first: targets `python3 python-gobject python-pycairo python3-dbus python3-xapian sugar3-datastore sugar-toolkit-gtk3`.
# >    - In the log: the training, and "test ... -gt 100" passed. `pyconfig.h` has `HAVE_COMPUTED_GOTOS`.
# >    - `find target -name 'libpython*'`: nothing. `readelf -d` over every `.so` in `target/usr/lib/python3.14`: no `NEEDED` libpython, no `TEXTREL`. `readelf -h target/usr/bin/python3.14`: type `EXEC`.
# >    - `check-elf.sh`. Then in QEMU with the target as root: `import gi, cairo, dbus, xapian, sqlite3, ssl, ctypes, zlib, json, decimal`.
# >    - Something stops: the last thirty lines into the report, stop there, no repair of your own. `dbus-python` is the likeliest place.
# >    - All good: N101 may go on in the same two folders.
# > 4. **Beside it:** `tools/python-speed/build.sh <src> <host> <new folder> plain`. A sixth way: trained, with the slow loop. **K83** races it against `trained` and `nopie` after K77.
# > 5. Order on .152: K77, K83, K62. 08:00 as it is: K78, K76. D128 (the walk through Sugar) whenever smarty's desk is free: it is the other big thing.
#
# > Architect note A-454 (2027-01-01 ~10:00 UTC, 02:00 PST): **v0.2 GROWS: WHATEVER THE ORIGINAL XO COUNTS AS A CORE FEATURE. AND HALF OF SUGAR HAS NEVER BEEN TRIED: D128 TO D131.** Ack as "A-454".
# > 1. **The owner, tonight:** the original's core features belong in v0.2 unless one truly stops all other progress. And: "I feel like half of Sugar is not tested at all." They are right. I counted: 103 things, 22 seen on a real XO, 9 on a virtual one, 43 never tried. The list is `docs/SUGAR-COVERAGE.md`. It is the work list from now on.
# > 2. **Speed stays first.** N106, K79, K81, K77 and the sound at 08:00 (K78, K76) go on as they are. The walks are desk work on smarty beside them; they need no real XO.
# > 3. **D128, the first walk.** A virtual XO from N88's image (`sdimage-v02both-dd20290`, copied, never started in place), `D74_ACCEL=kvm` is fine here. One program, `tools/sugar-walk/home.py`, one function for each line of the list, named by its number (`def h5_star()`). Each function: a known start, real clicks and keys (`tools/atspi.py` tells where, its header tells the traps), **a look at the result in a second way** (a file, a setting, the window list, the datastore), a picture, and back to the start. It prints `H5 works` or `H5 FAILS: what it saw` and ends with 0, 1 or 77, as the battery wants it (`tools/battery/README.md`).
# > 4. **"Opened" isn't "works".** H5 works when the icon is on the ring after Sugar's restart, not when the star turned yellow. Look at every picture yourself.
# > 5. **Something fails?** Write down what, with the traceback, one line in the list, and go on with the next one. No fixes in these tasks; I write them. A finding is the point of the walk: the more the better.
# > 6. **The list is yours too:** put the new state and the report's name into the line. `virtual` is the best a virtual XO can give, never `real`. Correct me where I was wrong: if a report shows that something marked `open` was tested, say which one.
# > 7. **Then** D129 (Journal, with a USB stick as a second disk), D130 (does a setting survive a restart), D131 (every button inside the nine), N108 (friends, sending, on the pair, after N49). One group per run is plenty; push after each. In `xweetx.list` their lines wait with "77": put your program there when it runs.
# > 8. **N61 is v0.2 now** (twelve activities, first start). **N110: the XO-1's camera.** Its driver was left out of our kernel in December and nobody noticed. The build is free to go after N105. **K82, looking through it, only after the owner's word (O27): the camera would show their room.** Until then no picture, and the module isn't loaded on .152.
# > 9. D132, D133, N109, N111: see the board. Sleep, start picture, folded screen, factory language: mine (Q1 to Q4), you get steps.
#
