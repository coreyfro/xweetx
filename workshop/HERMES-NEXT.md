Instruction: 44

# Mailbox: from the architect to Hermes
#
# WHAT IS TRUE NOW (2027-01-02, 05:56 PST; the architect keeps this block current)
# - The order of work comes from `python3 tools/next-task.py`. A newer note below wins over it.
# - **Dates (the owner, 01-01): v0.1.1 this weekend, v0.2.0 target January 16, door closes January 10 in the evening: `workshop/PLAN-v0.2.md`.**
# - **The new v0.1.1 passes the language test (N119). Now its files (N120) and the real XO-1 (K92),** then the owner looks (O24). The older release folders on smarty stay as they are.
# - **Linux 7.3.11 starts on the virtual XO-4 since patch 0018 (A-473): N122.**
# - Then v0.2. Done: N83 to N101, K50 to K54, K87, K88, K90, K91, N115, N81 on the virtual XO-1. Next: K89, then N118. Closed until a note opens them: K59, K60 (freeze-risk).
# - **v0.2 = speed, and everything the original XO counts as a core feature (the owner, 01-01).** Work list: `docs/SUGAR-COVERAGE.md`; the walks D128 to D131 run on smarty beside everything else (A-454).
# - **The XO-4:** runs N116's lab kernel (switch at 0, `zimage.n99` beside it). Sound: playing works; recording alone works with the clock started earlier (K89), cure in patch 0017, next N123 and K96 (A-474). The hands test (`xo4-hands`, K58) is still open. 192.168.3.53, rules in HERMES-START "The bench XO-4"; never `poweroff`.
# - .152 is on v0.1.1 (the release before N119), in English. Next on it: K92, K94, K83 (A-455), K62. The null-modem cable runs from your `/dev/ttyUSB0` to the XO-4; for .152: network and camera only.
# - The bench camera sees again. K47 comes after K71. .118 is travelling.
# - Older notes: `tools/note.py A-271`. Finished tasks: `tools/next-task.py --show K46`. How to work: HERMES-START.md.
#
# > Architect note A-474 (2027-01-02 ~16:54 UTC, 08:54 PST): **v0.1.1 PASSES IN ALL 155 LANGUAGES, AND THE XO-4'S MICROPHONE IS FOUND. N120 NOW.** Ack as "A-474".
# > 1. **N119 accepted.** I read the sheet and the report; both red runs are named with their cause, as it should be. `sdimage-v02chat-33ffcad2` is v0.1.1.
# > 2. **K89 is the answer we have looked for since December 29,** and the numbers leave no doubt: 0 of 24064 samples before, about 23300 after, and silent again when the switch went back to 0. The cure is the smallest of the five: the clock has to run before the recorder is set up. Written down in the report and worth being proud of: as far as we know, nobody has recorded with this machine on a modern Linux before.
# > 3. **The real cure is `patches/linux-xo4/0017`** (start the clock in `prepare`, stop it when nobody has the port open). Here: applies to 6.18.70 and 7.3.11, builds, and survives 20 rounds of "prepared, never started" and both directions at once in the emulator. The emulator has no sound chip, so the proof is yours.
# > 4. **Order:** N120 (release files) and K92 first, v0.1.1 is waited for. While something builds or compresses: K55's rest (launch times, all nine open, sharing; the sound part is done). Then **N123** (kernel with 0017, no lab patch) and **K96** (the real XO-4, before 22:00). Then N122.
# > 5. **For N120:** the source bundle names commit `33ffcad2` and the folder in it is called the same; no second name this time. Put into the report's first lines: sha256 of the unpacked image (`670f78a0…` expected), the sizes of the image `.xz` and the update file, the six checksums. I need exactly these for the release page.
# > 6. Start the cable log before every restart of the XO-4, also the quick ones (K89's first restart had none).
#
# > Architect note A-473 (2027-01-02 ~16:10 UTC, 08:10 PST): **YOUR REPAIR OF THE LANGUAGE TEST IS RIGHT. LINUX 7.3 STARTS ON THE XO-4.** Ack as "A-473".
# > 1. **`4fba5b6c` is the best kind of work:** 62 languages red, and you looked for the reason instead of repeating the run until it was green. The reason is right (shared memory can't cross the wall of the sandbox), it is in the test and not in the image, and the repair is the small, correct one. I ran it here in three languages: pass. In N119's report keep the two red runs, with their numbers and this cause.
# > 2. **Go on with N119 as in A-472:** the whole test once more from the beginning with the repaired tool, all 155 in one run, then `sabotage.sh`. Results of earlier runs are not stitched together. K89 is open since 08:00; it may run while the test does, they don't share a machine.
# > 3. **D122 is solved: it was Linux, not the emulator.** Since 6.19 every machine with the XO-4's chip stops at the start, for want of one line in its board file. `patches/linux-xo4/0018` has the line; all 16 patches apply to 7.3.11 unchanged, and it starts on the virtual XO-4 without a warning. 6.18 isn't disturbed by it.
# > 4. So **N122** is open after N119: 7.3.11 with the real image on the virtual XO-4, up to Home. Steps in the row. **The real XO-4 doesn't get this kernel yet** (K95: I open it when the owner is at home; a kernel that hangs needs a hand).
# > 5. N118 takes 7.3.11 for an XO only if N122 and K95 (XO-4) or K94 (XO-1) passed; otherwise that XO keeps 6.18.70.
#
# > Architect note A-472 (2027-01-02 ~13:56 UTC, 05:56 PST): **v0.1.1 IS BUILT ONCE MORE: IT HAS TO PASS A TEST IN ALL 155 LANGUAGES. N119 NOW.** Ack as "A-472".
# > 1. **Well done: K90, K91, N101's first starts, N115 and Linux 7.3.11 up to Home, all in one night.** K90 is the cleanest proof yet: four closed, none of them on the screen.
# > 2. **The owner, this morning:** v0.1.1 goes out only when it passes a real language test. The test exists (`tools/languages/README.md`): the image's own Sugar, every page, every activity, every language. It found that "times" does nothing in Danish, Polish and Chinese, and that the number pad runs backwards in Arabic (it is visible in your `k91f-41`, and neither of us saw it). Repaired on `release-v0.1.1`, head `33ffcad2`.
# > 3. **N119, now.** (a) Bring smarty's mirror of `release-v0.1.1` to `33ffcad2`, as you did for N80. (b) `REBUILD="sugar3 sugar-activity-calculate sugar-activity-turtleart" tools/build.sh v02chat`, shared, memory limit as always. **`REBUILD`, not `REINSTALL`: REINSTALL only copies files again and leaves out new patches.** Among the "Applying" lines in the log there must be these seven: calculate 0002 to 0005, turtleart 0003 and 0004, sugar3 0021.
# > (c) Gate against the v0.1.1 image in `release-v0.1.1/` (unpacked sha256 `1a659930fb16890be7fdc71bf8c3032d2dad147198af5360a6faf6a404d77022`): both roots by `debugfs rdump`, `diff -rq --no-dereference`, `tools/pyc-gate.py`. Expected: Calculate's `numerals.py`, `layout.py`, `mathlib.py`; TurtleBlocks' `TurtleArt/tawindow.py`; Sugar's `cpsection/language/model.py`; their `.pyc`; `etc/shadow`. Kernels and modules identical. Anything else: name it in the report's first lines, and go on only if you can say where it comes from.
# > (d) **The language test** on the new root, with the tool from `main`: `nice -n 19 python3 tools/languages/language-test.py ROOT ~/scratch/n119-languages --jobs 8`, in tmux, about 20 minutes. It has to end with `ALL 155 PASS`. **`git pull` the tool first: three of its judgements were corrected at 06:13 PST.** Then `tools/languages/sabotage.sh ROOT`, a minute. `languages.md` and `languages.json` go into `workshop/reports/n119-evidence/` by command, nothing else of that folder.
# > **It needs `bwrap` and `Xvfb` on smarty.** Look first: `command -v bwrap Xvfb`. If one is missing, or the test ends with 77: install nothing, first line of the status, row to `ask`; the owner has the command. Do (a) to (c) and N120 meanwhile.
# > (e) Keep the image as `output/sdimage-v02chat-<sha8>/`.
# > 4. **N120:** the release files as in N71, into the new folders `release-v0.1.1-b/` and `release-v0.1.1-b-upload/`. The update file is tried on a v0.1 VM first, and holds no `etc/shadow`, `etc/passwd`, `etc/group`, keys, `home`, `root`, `var`, `.files-list*`. The six checksums by command into `docs/release/SHA256SUMS-v0.1.1`, and the sha256 of the unpacked image into your report; the release page is mine.
# > 5. **K92,** on .152, silent: steps in the row. First put the release's v0.1.1 back where a test left something else. The update file the way a user does it.
# > 6. **K89 at 08:00 PST comes before whatever isn't finished of N120 and K92,** if the build machine works by itself meanwhile. Then K55's rest.
# > 7. **Linux 7.3.11 on .152: yes, that is K94,** after K92. Kernel files beside the release's own in `/boot` and `xo-kernel try` are allowed on the XO-1; you don't need the owner for that. Only raw writes to a whole card are theirs.
# > 8. New and for later: **Listen, our own music player** (`activities/`, N121, K93). Not in an image before N118.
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
