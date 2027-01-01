# Status: read this first when you're back

Kept by Claude. Your own list is [`OWNER-TODO.md`](OWNER-TODO.md). Earlier entries: [12-24 to 12-28](history/owner-log-2026-12-24-to-12-28.md),
[before that](history/owner-log-2026-11-07-to-12-27.md).

## Where we are (2026-12-30)

| | State |
|---|---|
| **v0.1** | Published 12-24. No problems reported on GitHub. |
| **v0.1.1** (Sugar in its own languages, settings pages that open) | Finished. The update passed on the real XO-1 (12-28). **Next: your look at a fresh card, then publishing** ([`OWNER-TODO.md`](OWNER-TODO.md)). |
| **v0.2 on the XO-1** (faster starts, sharing, the XO's own keys) | The first test image passed all nine checks on a virtual XO. Next: a real XO-1. |
| **v0.2 on the XO-4** | **Runs on the real one**: Sugar, Wi-Fi, keyboard, `reboot` (20 of 20). The touchscreen moves the pointer but doesn't click yet. Sound: not proven. **Next: your ten minutes with `xo4-hands`.** Details: [`../docs/XO-4.md`](../docs/XO-4.md). |
| **One SD card for both** | N88: good on both virtual machines; its kernel runs on the real XO-4. |
| **Fixes for others** (Linux, Sugar) | One for Linux and fourteen for Sugar are ready for you to send, one at a time: [`../patches/upstream-drafts/README.md`](../patches/upstream-drafts/README.md). |
| **Original OS against ours, filmed** | Waits for the bench camera. |
| **Later** | Linux 7.3 on both XOs, Butiá and an Apple II emulator (v0.3), a read-only system, XIOX. |

## Done while you were away
- **12-31, 21:50 PST: when the XO-1's memory runs out, an app closes and Sugar stays.** Seven of seven times on the real XO-1; before, Linux once stopped the whole screen. And if the screen program itself is stopped, it comes back with Sugar on its own. So **the zygote goes into v0.2**. Left: long waits before an app is closed; a kernel switch made for that is the next trial. On the way Hermes found a small bug in Sugar (every activity is called by one letter in `ps`): cured, and number 13 of the fixes to send.
- **12-31, 18:55 PST: how many apps fit on the XO-1? Nine with the zygote, seven without, before the next one fails or takes three minutes** (two runs each, ten runs in all). Comfortable are eight and seven. Near the end of the memory a further app opens in about 1 minute instead of 4.5. So it goes into v0.2, if the last test is clean. **XO-4 sound:** the recording does reach the memory, as zeros; four wires are left, and the next test tells one of them from the other three.
- **12-31, 16:55 PST: with and without the zygote, the first three of ten runs on the real XO-1.** With it a fifth app opens in about 14 to 19 s instead of 22 to 29 s. Switching between open apps takes the same time, and both ways hit the wall at the same point. Just before the wall 242 s against 75 s, but that is one run without and two with. The XO-4's new kernel has the sound switch right and still makes no sound; the next look is a short one.
- **12-31, 15:00 PST: why a friend can disappear from the Neighborhood.** Hermes shared a book on one virtual XO, and the other one showed neither the book nor the friend. Cause: the test book had no color, and Sugar stopped at that. The same happens when a friend shares an activity you don't have. Both cured and tested on Sugar's real screen; Sugar Labs' newest version has them too (numbers 11 and 12).
- **12-31, 13:55 PST: the new source files for v0.1 and v0.1.1 are ready and checked** (swap steps for the v0.1 page: owner list). The comparison with and without the zygote now runs by itself, restarts included; Hermes starts it next. And Hermes caught a mistake in a prepared XO-4 kernel before it was ever started: the sound test goes on with the clean one.
- **12-31, 11:55 PST: the same for Read: a shared book never arrived, and now it does.** Two bugs, one behind the other, both in Sugar Labs' newest versions too. Tested with two real Read windows: five kinds of books, bookmark included. They are numbers 9 and 10 of the Sugar fixes. Hermes tries it on the two virtual XOs next.
- **12-31, 10:13 PST: the bench XO-1 is back.** Not a restart: replugging its network adapter was enough. The watcher that should do that by itself is now installed.
- **12-31, 09:54 PST: a real bug found in Sugar's Memorize, and cured.** Whoever joined a shared Memorize game saw an empty board. Sugar Labs' newest version has the bug too. One word had to go; tested with two real Memorize windows playing together. Our next image has the cure, and it is number 8 of the Sugar fixes you can send.
- **12-31, 08:41 PST: Calculate works together on two (virtual) XOs.** One joins the other from the Neighborhood; sums typed on either side appear on both, each in its owner's colour. Next: Memorize, Read, TurtleBlocks.
- **12-31, 07:49 PST: a perfect night for the XO-4 (K57).** 9 hours and 15 minutes, an activity opened every minute: 556 of 556 opened, no freeze, no new line in the kernel's log, Wi-Fi steady, the system files unchanged.
- **12-31, 05:52 PST: a false alarm about sharing.** Hermes reported that two virtual XOs no longer see each other. It had looked at the Group screen (F2, friends only) instead of the Neighborhood (F1). The sharing test of Calculate goes on.
- **12-31, 01:47 PST: the bench XO-1 lost its network at a restart** (the known fault of its USB adapter, D112). Sugar itself is up: the camera sees again and shows Home. Hermes goes on with other work. It needs one replug by you (owner list). The watcher that should do that by itself now also covers this case.
- **12-31, 00:46 PST: how many apps fit into an XO-1? Now measured (K67).** Up to eight open at once, switching all the time: typically 1 to 3 seconds of waiting, at worst 13 (mostly TurtleBlocks). From nine on it runs into the wall, with waits of up to three minutes. A greedy app was stopped by Linux in all three runs with one, though twice TurtleBlocks went before it, and afterwards everything was quick again. Next: the protection for the screen (K70), then a bigger zram (K71).
- **12-30, 23:50 PST: the memory test found a real weakness.** In one of four runs on the XO-1, Linux stopped the program that draws the screen instead of an app: black until a restart. A cure is written and passes its own test here: apps go first, the screen program is protected, and it is started again if it stops. Hermes tries it on the XO-1 next (K70).
- **12-30, 19:53 PST: a new test for running out of memory (K67, your idea).** Apps are opened until the XO-1 is full, and all of them are switched all the time, so nothing can rest in zram. Then a greedy program does the same faster. It records what slows down, what dies first and whether the machine recovers. Hermes starts tonight; the XO-1 may need its power button tomorrow.
- **12-30, 18:43 PST: XO-4 sound: two suspects tested on the real machine, both innocent.** Neither the address nor the word size brought sound. Next is a look at the wires' settings while the tone plays (K65); it changes nothing and needs no
  restart.

- **12-30, 18:10 PST: your 32-bit sound idea, tried on your XO-4 (K64) — the fix runs, but your XO-4 still hears nothing.** We put the N98 kernel (32-bit words, your idea) on the XO-4 and restarted it once. The sound clock doubled, 1,536,000 → 3,072,000 — exactly what we'd see if the driver is now using 32-bit words — so your fix is definitely live in the machine. But the microphone test still gives exact zeros, same as before: **no tone heard.** So the word size was not the cause of the silence. Per the architect's note (A-417 §5) the sound track stops here — no more restarts or tones until your hands test (`xo4-hands`) is done. Your XO-4 runs N98 now, with two rollback kernels kept on the stick (`zimage.n95`, `zimage.n88`). Details: workshop/reports/k64-sound-fix-real-xo4-2026-12-30.md.
- **12-30, 17:16 PST: your sound idea paid off.** OLPC's own XO-4 sound driver is public, so we read it instead of the flash. It sends 16-bit sound in words of 32 bits; OLPC once tried 16, as Linux does today, "recording stopped working
  correctly", and they went back. Our fix does the same (N98). It also says this afternoon's suspect, the address, is probably innocent. [The page](reports/xo4-original-sound-driver-2026-12-30.md)
- **12-30 17:10: the sound-fix kernel is on your XO-4 now (K63).** The old kernel is kept on the stick as `zimage.n88`; the machine rebooted once and came back in under two minutes — Linux 6.18.70 built Dec 30 16:02:41, sound card there, volume still 80, Sugar running. The tone test ran three times (plus a fourth look): **still no tone heard, capture exactly zero** — the fix did not change what the machine hears, so per the architect's note (A-416 §4) the sound track stops here: patch 0014 wasn't the answer. The machine is ready for your hands test whenever you like; with this kernel the sound is still unproven. Details: workshop/reports/k63-sound-fix-real-xo4-2026-12-30.md.
- **12-30, 16:46 PST: the kernel with the XO-4 sound fix is built** (N95) and starts on the virtual XO-4. Hermes puts it on the real one now, with one restart (you'll hear the chime), and listens. The old kernel stays beside it.
- **12-30, 15:46 PST: the zygote stays in v0.2.** On the real XO-1 six activities stay open at once, with it as without it, and each needs about half the processor time to open (6 to 7 s instead of 12 to 14 s). Opening and
  closing Calculate 40 times on the plain system showed no steady leak; the same test with the zygote is next (K62).
- **12-30, 15:46 PST: XO-4 sound, one step closer.** While the test tone plays, the clocks run, the data moves and the sound chip is set the way OLPC's own firmware sets it, yet it gets nothing. That fits our suspect (the wrong address). The kernel
  with the fix is being built next (N95).
- **12-30, 14:59 PST: regression tests, as you asked.** Every fix in our images is now on a list with its test ([`tools/battery/fixes.map`](../tools/battery/fixes.map)). 126 patches: 69 only make things compile, 57 change
  what a child sees or uses, 32 of those still have no test (N97). The first run found a fix for Read that was written on 12-16 and never got into the build, and two tests that could not fail. All three are mended.
- **12-30, 14:59 PST: XO-4 sound, a real suspect.** The microphone gives exact zeros with perfect timing. The driver tells the chip to use address 0 instead of the sound port; OLPC's firmware gives the real address. Our fix compiles; the
  next XO-4 kernel (N95) will show whether that was it.
- **12-30, 14:11 PST: your release battery has a start.** One command runs a list of tests in rounds and writes the result sheet itself ([`tools/battery/`](../tools/battery/README.md)). The file checks are in the list; the
  virtual and the real XOs follow (N96, K61). From v0.2 on: all green, three rounds, or no release.
- **12-30, 14:10 PST: one of Hermes's reports today was not real output.** It wrote part of a test's output from memory. Found by comparing checksums; a check on every push now refuses such sums. I compared all 7,293 in
  the project: three were wrong, two of them in that report. This morning's zygote numbers are real: three separate logs agree on all 80 starts.
- **12-30, 13:15 PST: sound, second try, still not known.** The new test had a mistake of mine: it never started the microphone. Fixed; this time it runs on the virtual XO-4 first. Found on the way: **why the XO-4 starts with
  the volume at zero.** Its first starts had no sound driver, and Sugar then saved "0" for good. Fixed for the next image (sugar3 0018).
- **12-30: DOS games with a cosy shelf** are on the roadmap for after v0.2 (D126, your idea).
- **12-30, 10:55 PST: is the XO-4 silent? Not known yet.** Our test heard nothing four times, but the test was wrong: it fed the sound chip at half speed. It is rewritten, and a fault in Linux's sound driver has a
  fix, compiled but not tried yet (N95). Hermes tests again after 13:00, so nothing beeps while you sleep. Your ears in `xo4-hands` tell just as much.
- **12-30, 08:53 PST: activities start about a second sooner still on the real XO-1** (.152): 7.4 instead of 8.4 seconds, 80 starts, with the new small launcher (N67). It is part of the next v0.2 image.
- **12-30, 07:34 PST: the XO-4 is ready for your hands test** ([`OWNER-TODO.md`](OWNER-TODO.md)). It ran through the night without a restart, but most of the night's log was lost, so the endurance test is repeated.
- **12-30, 04:45 PST: the safety net works from end to end on the virtual XO-4** (N91), with one processor and with two: crash, the log saved, restart. The real one gets it this morning, with you beside it.
- **12-30, 02:20 PST: the history is clean.** The router's address, addresses of other devices at home and one serial number are out of every branch, checked on a fresh copy. GitHub support still has to remove its copies of the old commits.
- **12-30, 01:24 PST: both processors passed all checks on the virtual XO-4** (N90). Next: the real one, with you beside it (K59). A pretend finger works on the virtual touchscreen too (N93): short taps open an activity, long ones its menu.
- **12-29, 23:11 PST: the real XO-4 started twenty times out of twenty** (K54), each time with Wi-Fi, battery, keyboard, touch and sound card, back on the network in 40 to 59 seconds. The endurance run goes on until 07:00.
- **12-29, evening: the XO-4 runs the new kernel (N88).** Back 62 s after a restart, Wi-Fi by itself, sound card found. It stayed silent: our system starts with the volume at zero and the speaker off. The fix is written, the test comes after 08:00. The touchscreen moves the pointer but doesn't click (D125). Tonight: twenty restarts, then an endurance run until 07:00.
- **12-29, 20:35 PST: the whole system runs with both processors on the virtual XO-4**, up to Sugar's Home (N90). The real one gets its turn when you are at home and the machine is on again.
- **12-29, 18:10 PST: the next image (N88: one card for both XOs, with sound and a working `reboot`) passed all checks on both virtual machines.** On smarty: `~/Build/Personal/buildroot/output/sdimage-v02both-dd20290/olpc-modern-sd.img`.
  First its kernel goes on the XO-4's stick, by Hermes; then sound and `reboot` are tried on the real one.
- **12-29, 18:10 PST: a safety net that fits this chip.** A second small kernel waits in memory; when the first one crashes, it saves the log and restarts the machine. Works on the virtual XO-4.
- **12-29, 16:41 PST: the XO-4 hung after a test, and is on again since about 21:00** (thanks to your kiddo). The plan was a safety net: the chip's own watchdog, which restarts a frozen machine. On this chip a watchdog restart hangs
  everything instead. OLPC knew that and wrote it in their firmware; Claude had not read that part. Good side: our own Linux patch used the same watchdog and is out now. The risky tests wait until you are at home.
- **12-29, 16:35 PST: both processors work on the virtual XO-4** (patch 0011). The real one comes when you are at home.
- **12-29, 16:28 PST: the first survey of the real XO-4** ([report](reports/k52-xo4-hammer-1-2026-12-29.md)): Wi-Fi without a lost packet, the XO-1 and the XO-4 hear each other on the network, Python about as fast as on OLPC's own system.
- **12-29, 16:10 PST: the XO-4 comes before everything else (your word).** Six steps: a full survey, a safety net against freezes, 20 restarts, Sugar and sound under load, the risky things, a whole night of work.
  Ten minutes for your fingers are ready too: `xo4-hands` ([`OWNER-TODO.md`](OWNER-TODO.md)).
- **12-29, 15:48 PST: the real XO-4 restarts from a distance.** Hermes sent the power chip the right command over the network; 73 seconds later the XO-4 was back. The next image does this by itself when you say `reboot`.
- **12-29, 16:00 PST: clean-up day two.** The fixes for Linux and Sugar were gone through one by one and written new, short and with their reasons in plain words
  ([`EXPLAINED.md`](../patches/upstream-drafts/EXPLAINED.md)). **One of our drafts would have broken other people's Sugar** (`res_init`, on every normal Linux); it is pulled. Two more were already solved there.
  Old plans and lists moved to `history/`, design papers to `docs/design/`.
- **12-29, 15:15 PST: why the XO-4 had no sound.** A fault in Linux itself: since version 6.17 it silently loses this chip's power switches, so the sound part never got power. Fixed; on the virtual XO-4 a sound card
  appears. Whether one hears it, only the real one can say. **`reboot` switched your XO-4 off because of a mistake in our own patch**: it told the power chip "off" instead of "restart". Corrected. Both come in the next image (N88).
- **12-29, 14:20 PST: Hermes checked the real XO-4 over the network, reading only.** Wi-Fi comes up by itself, no lost packets, 3.4 MB/s; battery full; touchscreen, touchpad and keyboard are recognised; **the repeating fault in the
  link to the power chip is gone** (zero lines).
- **12-29, 14:00 PST: one SD card image for both XOs is built** (N87). On both virtual machines it starts Home, and the home folder moves from one to the other with name and colours. 3.4 GB, fits a 4 GB card. The next one also has the two fixes above.
- **12-29, about 11:10 PST: Wi-Fi works on the real XO-4.** It joined the owner's home network with the XO-4's own Wi-Fi card. The link between card and processor
  was too fast: at 50 MHz the card failed on both logged starts, at 25 MHz it works (one start so far, set by hand). The next image (N84) has the slower speed built in.
- **12-29, about 10:10 PST: from the XO-4 the owner sees another XO on the network.** Most likely through a USB network adapter: at that moment the XO-4 had no Wi-Fi. Whether a shared activity works between them is not known yet.
- **12-29, about 09:50 PST: Sugar runs on the real XO-4.** Linux 6.18.70, our own build, from a USB stick: the first question, Home, Terminal, the keyboard. The repeating fault in the link to the power chip
  has its root cause now: a bug in Linux's own driver, fixed (patch 0006) and proven on the virtual XO-4, which shows the real machine's error line exactly. The next image has it (N84).
- **12-29: our Linux 6.18 runs on your real XO-4.** Three recon sticks in one night: the first brought the text to the screen, the second found the timer that froze the machine, the third got through
  the whole start and kept running. The full image is built (N83, sha256 `0409ce93…`); on the virtual XO-4 it starts Sugar up to the first question. Next: the real one. A repeating fault in the link to the battery and power chip has a fix, so far tested only on the virtual XO-4.
- **12-29: it ran all night on the real XO-4** (6 hours 16 minutes, no crash, until the log was stopped), and found its USB stick, its touchpad and a card on the Wi-Fi slot by itself. **On the virtual XO-4 Sugar works past the first
  screen**: Home, Calculate, My Settings (D117). Shutdown did not switch the machine off: a bug in the kernel's driver for the power chip, fixed; the image is being rebuilt with it (N84).
- **The first v0.2 test image for the XO-1 passed all nine checks on a virtual XO (12-29):** Home, nine activities, Chat and Write shared both ways, the low-battery warning, the XO's own keys,
  logout. Not yet on a real XO.
- **The XO-4's black screen is explained (12-29).** There is a virtual XO-4 now that runs OLPC's real firmware. On it, December's fault appears exactly: the firmware freezes the display and
  our system never released it, so Linux ran behind a still picture. The fix is one step in the start script and works on the virtual XO-4. The real one decides: your recon stick already has it.
  OLPC's own XO-4 system starts on it too: Fedora 18 with its services, but not Sugar's screen.
