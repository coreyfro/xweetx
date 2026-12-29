# Status: read this first when you're back

Kept by Claude. Your own list is [`OWNER-TODO.md`](OWNER-TODO.md). Everything before 2026-12-24:
[`history/owner-log-2026-11-07-to-12-27.md`](history/owner-log-2026-11-07-to-12-27.md).

## Where we are (2026-12-27)

| | State |
|---|---|
| **v0.1** | Published 12-24. No problems reported on GitHub. |
| **v0.1.1** (Sugar in its own languages, settings pages that open) | Image built (`8595f162`). All 155 languages start without an error on the virtual XO, nine of them tested in full. The release files are finished and the update passed on the real XO-1 (12-28). **Next: your look at a fresh card, then publishing** (`OWNER-TODO.md`). |
| **v0.2** (faster, sharing between XOs, the XO-1's own keys, the XO-4) | **The first test image is built (12-28)** and does well on a virtual XO: all nine activities open through the fast-launch helper, the battery warning works, the frame key works. Logging out and in works; a fault found on the way (parts of the old session stayed alive and made the Journal rebuild its index) is fixed for the next image. Still to test: memory, sharing. The big speed-up is proven on the real XO-1: activities open in 8.0 seconds instead of 13.6. Sharing works between virtual XOs. The XO-4: a probe stick that shows on the screen where the start stops, for your test tonight or tomorrow (O10). |
| **Original OS against ours, filmed** | Built and rehearsed; the first try on the real XO didn't come back by itself. Continues after v0.1.1. |
| **Later** | Butiá and an Apple II emulator (v0.3), a read-only system, XIOX. |

## Done while you were away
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
- **Your idea "start it after Home is up" works (12-28, N65).** On a virtual XO, Home appears just as fast with the preloader as without it, and activities use it from about
  11 seconds later. It goes into the first v0.2 test image, which Hermes builds next (N60).
- **Faster activity starts: all tests on virtual XOs passed (12-28, N68).** The last one: Chat started the fast way, shared between two virtual XOs, messages both ways.
- **Read-only system: we know now what writes to it (12-28, D99, your idea).** Nine things at every boot, three at the first one. A handful of folders move
  to the `/home` partition, the rest to memory. Tried on a virtual XO: a whole
  session on a read-only system, a text saved in the Journal, and not one byte of the system changed. `docs/READONLY-ROOT.md`.
- **.152 is back (12-28, about 08:40).** You replugged its USB Ethernet. It had run all the time; its USB network adapter stopped answering
  on 12-27 at 16:45. v0.2 should repair that by itself (D112).
- **v0.1.1 on the real XO, first half passed (12-28, K44).** Installed the way a user would, in 9 seconds; nothing in `/home` touched, no card errors, no crash messages.
  Home comes up 0.8 s later than before (53.3 instead of 52.5 s from kernel start), memory the same. My Settings opens again and offers the languages.
  Then the network adapter went a third time (10:06). **Hermes brought it back over your null-modem cable**, without a restart and without you (11:10).
  Then the second half passed too (12:55): Write, Calculate and Chat in Spanish, Sugar in Nepali and in Arabic from right to left, Date & Time, Keyboard and Modem
  open, Software Update gone, sound as before, no error in any session. The update also works typed in Terminal, as a user would.
- **The null-modem rule.** From now on it asks over the null-modem cable before calling .152 down (A-342, `tools/xo-up.py`).
- **Why the XO-1's search and frame keys do nothing (12-28, D96, A-339).** The kernel doesn't know their codes: on OLPC OS a list told it, and that list
  doesn't recognise an XO-1 today. A small rule file brings them back in v0.2: on a virtual XO the frame key now opens and closes the Frame. Real keys come with the first v0.2 card.
- **v0.2 will take 66 MB less on the card (12-28, N73).** Build leftovers were copied into every activity.
- **The v0.1.1 release files are finished (12-28, N71).** Card image 89 MB with the fonts' licences on it, update file 9 MB, source, parts list; all six
  checksums match. The final update was tried on a virtual v0.1: a changed password still works, "olpc" is refused, all nine activities open, Spanish through
  the settings. Hermes also caught 120 files the update would have left slightly out of step, and fixed them. Next: the real XO-1 (K44), without you.
- **All 155 languages pass (12-27, N70).** Sugar and Calculate started in every one without an error; I checked the tables myself. The v0.1.1 release page is
  drafted: `docs/release/v0.1.1-RELEASE-PAGE.md`.
- **smarty cleaned up (12-28, D109).** You removed ten old test folders from memory: 17 GB free instead of about 12.6, and swap down from about 9 GB
  to 2. The result lists are kept in `~/gate-notes` on smarty. Hermes puts big test folders on the disk from now on (A-337).
- **Hermes was stuck from about 13:11 to 15:16 (12-27).** You cancelled the hung run and it went on at 15:20. The cause: with smarty down
  it switched to luthic, luthic went away too, and Hermes waits up to 6 hours for a server to come back. The setting is `agent.offline_wait_minutes`;
  10 is better for us. On agent: `hermes config set agent.offline_wait_minutes 10`.
- **The fast virtual XO works (12-27, A-325).** 14 seconds to start, all nine activities open, Calculate in 2 seconds instead of 20. Only for testing: these
  times say nothing about a real XO. It makes the test of all 155 languages much shorter.
- **Hermes's chat summaries go to smarty first now, luthic is the backup (12-27, A-330, you approved it).**
- **Flash-Next tried on luthic with four jobs of ours (12-27, `tools/model-trial.py`).** Right 10 of 12 times: it finds every planted fault and admits what isn't
  proven, but called a good picture sheet bad in 2 of 3 tries. About 39 tokens a second. Qwen4 hasn't answered the same questions yet.
- **All nine test languages pass (12-27, N70).** Spanish, Nepali, Amharic, Arabic, Hindi, Quechua, Taiwanese Chinese, Samoan and Hebrew: all nine activities
  open in each; I checked the pictures. Hebrew has the one known, harmless
  TurtleBlocks message (D107). Samoan has no translation at all for Calculate, Read and
  TurtleBlocks, so those are in English.
- **Three virtual XOs at once: about 2.5 times faster by Hermes's estimate (12-27, A-320).** smarty had 7.8 GB of memory left beside
  the model, and a build wants 10. You restarted the model with the new `gufo.sh`: 19.7 GB free now, and it keeps about 12 free as its cache fills.
- **Hermes's scheduled job starts every 10 minutes (12-27, A-321).** You approved it. A start that comes due while a run is going is skipped; Hermes
  showed the line in the scheduler and the log that prove it. Hermes may also use three virtual XOs at once now, for the languages (A-320).
- **.152's card is clean again (12-27).** The test files are off it, and Hermes reports that our system came back in four of four restarts with no card errors.
- **Hermes's scheduled job reads the new folders (12-27, W1).** You approved it and Hermes changed the prompt.
- **Clean-up day (12-27, A-318).** The three files Hermes read every run came to about 285,000 tokens, more than twice its memory. Now about 20,000.
  Finished work moved to `workshop/history/`, nothing deleted. v0.1.1 no longer waits for the camera test. An idea of yours that was never
  written down, the Apple II emulator, is on the board (D108), and so is Linux 7.3 as the second long-term kernel (N81).
- **.152 is back in our system (12-27, your message).** Why it didn't return by itself after the test film is not known.
- **The language test found two faults of ours, both fixed (12-27, A-308, A-309, N79, N80).** In Spanish, Sugar itself was Spanish but all nine activities were still
  English, names and insides. Their texts were on the card in a folder where Sugar doesn't look. Proven here with Sugar's own start code (Calculate: Vaciar,
  Etiqueta, Todas las ecuaciones). The image check now fails if it happens again. The new image (`8595f162`) is built, and the pictures
  show it: Calcular, TortuBlocks, Leer and the rest are in Spanish. Nepali, Amharic and
  Arabic pass too (Arabic with the whole screen mirrored); Chinese, Samoan and Hebrew are next, and Hindi and Quechua get a second look.
- **Hermes now works on smarty with the right settings (12-26, late, A-307).** The 23:00 run failed because smarty's model holds 131,072 tokens and
  Hermes's settings said 262,144, so it filled up without summarizing. The owner corrected that, made smarty the default (luthic stays as the backup),
  stopped the stuck 23:14 run and started a fresh one. Confirmed: the fresh run goes straight to smarty. Not yet proven: that it no longer fills up.
- **The language test has begun (N70).** The test machine shows a picture; My Settings lists 11 sections; About Me and Date & Time open cleanly. Spanish is next.
- **The v0.1.1 image passed the stricter Python check (12-26, N78, A-305).** Only the three files we meant to change have changed. The language test (N70) is next; its test machine
  had no picture, which is fixed in `tools/d74-vm-harness.sh`. Hermes's model runs on smarty again.
- **The camera test needs nobody at the keyboard any more (12-26, K47, A-304).** `tools/k47/` starts the original OLPC system from our card, clicks in it with a small helper in
  memory, films it, and comes back to ours. Rehearsed here with the real 11.3 system in an emulator. The first trip on the real XO only looks around. It waits for our card to be in .152.
- **Three more settings pages can't open in v0.1 (12-26, N70, A-295):** Date & Time, Keyboard and Modem. Same kind of fault as Language: data
  missing from the image, and the window then jams until a restart. Found by Hermes. Fixed in the tree and tested on the desk with Sugar's own page code;
  Hermes builds a second v0.1.1 candidate with it. Every image build now checks for this data. **Owner, 12-26: yes, it goes into v0.1.1.** Later the same day a fifth: Software Update can't open (a fault in Sugar itself). It is
  hidden in v0.1.1, and a page that fails no longer jams the window.
- **The memory fault is solved (12-26, N74): it is a bug in QEMU, the emulator our test machines run in, not in XWEETX.** Certain numbers stored across a memory page land half in someone else's memory. Reproduced here 4000 times out of 4000, gone with a one-line fix. Real XOs can't have it. Confirmed on smarty and on .152 the same morning; smarty has a repaired QEMU, and the language test (N70) started again on it. It is in QEMU's newest code too, so there is a bug report for the owner to send (O26).
- **Butiá is on the roadmap (12-26, owner):** target v0.3, starting as an option in the v0.2 test image (D103, N75, O25). The current Butiá board should need no kernel change; the older Arduino one does. Not tested yet.
- **v0.1.1 is off hold (12-26, K48):** on the real XO-1, 40 activity launches without a failure or restart, and afterwards all 7,581 system files still matched the published v0.1. Why we looked: on 12-25 a test machine on smarty had single wrong values in memory in a few program files (N74); its disk and our images are intact. Next: the language test (N70), the release files (N71), the test on .152 (K44), then the owner publishes (O24).
- **Hermes sees again, with a fallback (12-26, A-288):** pictures go to the chat's model first, then smarty, then luthic. The run that hung from 22:00 to 03:15 was stopped.
- **Activities open 41% faster on the real XO-1 (12-25, K43):** 8.0 seconds instead of 13.6, over 120 launches without a failure. That is the new zygote (0.3), for v0.2. It costs about 10 MB of memory with two activities open; the next card test counts how many activities still fit (K45).
- **v0.1 fault confirmed: the Language setting doesn't work (12-25, D101):** the program it needs isn't in the image, and Sugar's own translations were left out. The activities still carry theirs. **Owner: fix it in a v0.1.1.** v0.1.1 is built: 69 languages, 17 MB bigger, nothing else changed, kernels identical (N69). A second build kept the Turkish, Khmer and Serbian texts of two activities (N72, image `63279563`). Next: the virtual machine, the real XO-1 and the release files.
- **smarty clean-up done (12-25, N66):** the owner deleted the 14 old test folders. All are gone, the released files still match their checksums, and 80 GB is free (A-272).
- **The new zygote passed its virtual tests (12-25, N68):** nine activities, 20 launches in a row, save and resume. The real XO-1 is next (K43).
- **The zygote is in for v0.2 (12-25, K42):** with a precise timer, activities open 1.6 seconds (12%) faster on a real XO-1, and the slowest launch with it beat the fastest without (80 launches). Saving and reopening a document works with it. It uses about 6.5 MB while nothing is open. A smaller helper program (N67) could save up to about 0.8 seconds more.
- **The zygote works on a real XO-1 (12-25, K8):** 40 of 40 launches used it and every activity opened faster. How much faster isn't known yet: our timer only looked every 2.5 seconds, and the measured gain was one step. A precise timer is written (`tools/xlaunchtime.py`) and the re-run is next.
- **A bigger target (12-25):** loading Python and Sugar is only about 2.7 of the 15 seconds an activity takes to open. Hermes will find out where the rest goes (D100).
- **smarty with the model running (12-25, 00:41 PST):** light load, 13 GB of memory available, disk still 96% full (clean-up is next).
- **v0.1 uses less memory than the original (12-24, K39):** idle at Home, about 23 MB less than OLPC 8.2 in total. That compares three runs of ours with one run of 8.2 on another XO-1.
- **Two people can type in the same Write document (12-24, N58; for v0.2):** on two virtual XOs, each side saw what the other typed. v0.1 doesn't have this. Real XOs are next (K30), once .118 is back from its trip.
- **v0.1 is out (12-24, 18:06 PST):** https://github.com/coreyfro/xweetx/releases/tag/v0.1. Every public file was downloaded again and matches its checksum.
