# Status: read this first when you're back

*Updated by Claude while you were away (from 2026-11-07). Newest entries at the top of each section.*

## For the owner (2026-12-24 ~01:35 PST — the v0.1 image is FINAL)

- **The final release folder is `output/release-v0.1-n57/` on smarty.** K37's acoustic
  loopback measured the n56 candidate (c53efd97) as SILENT at boot — the AC'97 codec comes
  up with PCM off/0 — while the stock playback values make sound. N57 adds
  `/etc/init.d/S40xo-mixer` (the five stock mixer csets at boot); gate vs c53efd97 =
  exactly that one file added; verified on .118 (clean boot → PCM on 28; loopback matches
  the audible runs). Reports: `workshop/reports/k37-acoustic-loopback-2026-12-24.md`,
  `workshop/reports/n57-sound-respin-2026-12-24.md`.
- **Write your card from `xweetx-v0.1-xo1-sd.img.xz`, sha256
  `21f14ad9f317b043ded83249de3daee8add822ee8fd1d4e48e98bc0efd21def4`** (84,990,236 bytes;
  round-trip-proven to image sha `c3031f8fa7d14eb82d5075e5e6e169a1d3025abd9106039fb3baa8977a52c8c9`).
- **The one line:** `xz -dc xweetx-v0.1-xo1-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress && sync`
  (`/dev/sdX` per `lsblk` — this erases the card).
- **Your morning-fallback ear test is not needed** (the note in "Done while you were away"):
  Hermes did not stay silent — K37 answered the sound question objectively tonight (booted
  state measured silent, stock values measured audible through the card's own microphone).
  If you still want to listen: use hand-test line 7a as it is now (`espeak-ng -w /tmp/h.wav "hello" && aplay /tmp/h.wav`); plain `espeak-ng "hello"` is silent by design.
- **Upload set + sizes + verification:** `workshop/reports/v0.1-upload-list.md` (4 files; nothing is
  uploaded or posted by agents). Image frozen well ahead of the 12:00 PST freeze — any later
  finding becomes a known-issue line, not a respin.

## When you're back
* **Getting Hermes going:** `workshop/HERMES-START.md` has setup commands, the build command and a ready-to-paste briefing.

* **The XO-1 (.152) hung on a reboot at 11:08 UTC (2026-12-11);** the owner power-cycled it at ~15:25. If it
  happens again, it's a finding for the v0.1 image (Hermes writes it up).
* **Hermes's engine (owner, 2026-12-11 ~07:30 UTC):** llama.cpp now runs with `--presence-penalty 1.0` against the
  repetition loops. Watch for its known side effect: slightly mangled repeats of names, paths or commands (one
  "Devmon" for "devmem" seen in a summary the same morning).

## Needs you (none blocking)
**Your full list, one place: [`workshop/OWNER-TODO.md`](OWNER-TODO.md).** Only its section 1 (the hand test) blocks v0.1.

* **When you're back (owner out since 2026-12-19):**
  (1) DONE 2026-12-20: v0.1 is in .152; K19 is next.
  (2) Optional, more XO-1s, each with agent's key: the zygote card (O17, K8) and the K18 test card (O18, K18) are
  built and checked. Hermes renamed their folders to `sdimage-v02zy-df34c341` and `sdimage-k18-ed871354`
  (named by image checksum, like the v0.1 card); write from those. The compiled-Sugar card (O7, K12) is
  rebuilt on today's code: write it from smarty `output/sdimage-v02cy-9962eecd/beetx-v02cy-xo1.img`
  (N34's respin); skip `fd404f6c` — superseded (kept until K12 as the pre-N18 baseline). The intermediate
  `92d4c290` is gone (owner's N27 cleanup, 2026-12-19); the respin supersedes it — same recipe, newer tree.
  (3) The hand test, any time, on the SanDisk Ultra 32 GB A1 (not .152's current no-name card).
  (4) Optional: run `tools/sdbench.py` (docs/SDBENCH.md) on the SanDisk Extreme PRO before it goes in a Pi, and the
  same cards on a stock XO.
* **XO-1 lockout, resolved (2026-12-19):** false alarm. Hermes had checked from smarty, whose key was never on
  the card. From agent it logs in fine; the XO-1 has been up since 2026-12-17 and the card is unchanged.
  Nothing needed from you.
* **Workshop network (2026-12-11, ~23:35 UTC Dec 10):** the Pi's wired link went dead (eth0 no carrier) and the Pi
  fell back to Wi-Fi; smarty isn't reachable from the Pi. Please check the Pi's Ethernet cable/switch. (SSH to the XO
  at 192.168.3.152 works again: the owner confirmed `uname -r` over key auth on 2026-12-11.)
0. **Side quest, whenever:** send the Pegasus fix upstream. `upstream/0001-...patch` is ready; `upstream/README.md`
   has the recipients and the steps. Only you can add the Signed-off-by.
1. Robot program, whenever: which Raspberry Pi OS release and CoderBot version? (Decided: **one robot and one XO per kid**.)
2. Optional: `/loop` with a standing instruction if you want work to continue while you're away.
4. **Agent-aware user bio** on your website: share the link when it's up. Then it goes into a `CLAUDE.md` in both
   repos (who you are, decisions, working style, safety rules) and informs anything written in your name.
5. **Email to libertas-dev@lists.infradead.org** (on hold until the bio exists): a short hello saying real XO-1s run
   libertas/libertas_tf on 6.18, so the driver has users. You send it; agents never post to the list. Claude drafts it
   on request; the WP-HW2 results follow in a second mail.

**Superseded 2026-12-06 (SPEC sections 1 and 8): modern Sugar (0.122+, Python 3 / GTK3, no OpenGL) is XWEETX's
target; 0.96.3 is frozen as the yardstick and fallback; the native EFL shell is parked.** Decided on 2026-11-07
(SPEC sections 3, 9, 10, 11): Sugar 0.96.3 as XWEETX v1 (superseded above); XWEETX/Desktop sessions
switched in use ("Switch to XWEETX"); **v0.1 = proof of concept, no app sharing** (collaboration in v0.2/0.3,
required for v1); XIOX (WP-15), ordinary downloads only; NX transport in **secure** (SSH) and **open**
(direct TCP, **"xoom mode!"**) modes, chosen per bookmark; default secure, CoderBot preset defaults to xoom mode.

3. Optional: OK to open a pinned "Platform support" issue in https://github.com/coreyfro/xiox? RISC-V/POWER: parked unless asked.

## Done while you were away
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
- **v0.1 is ready to publish (12-24, A-255):** the source file was remade without your email address and every check passed. The image is the same one you tested.
- **Your email address is out of the repo's history (12-24, A-254):** every commit and file, all 11 branches. Commit ids changed; the ones quoted in our documents were updated. The source file for the release is being remade to match.
- **Last full check of v0.1 (12-24, A-252):** the image stays as it is. Fixed around it: two missing source archives, the work-space size (about 2 GB on a 4 GB card, not 3.7), a checksum command that failed for normal downloads, and a missing note that SSH is on with a public password.
- **v0.1 is closed for the agents (12-24, your word; A-251):** the only step left is you publishing. Hermes is on v0.2: sharing first, then the XO's own keys, then one v0.2 test image.
- **v0.1 can be rebuilt from the public instructions (12-24, W2 done):** Hermes followed `docs/BUILDING.md` from scratch on smarty, fixed two problems on the way, and got a matching system. That rebuilt image hasn't been booted yet.
- **Invitations work between two virtual XOs (12-24, N59):** the invitation was waiting in the Frame, and Join opened the same Calculate on both.
- **Release files re-checked after the power cut (12-24):** all OK, ready to publish.
- **The invitation mystery is solved — it works (12-24 PM, N59):** the reason nothing showed on the second
  virtual XO was that everyone was looking at the wrong place. Sugar keeps an unaccepted invitation as a small
  red Calculate icon in the **Frame's** top tray (the panel you get with F6) and leaves it there — this one
  waited about six hours. Hermes opened the Frame, clicked the icon, a Join/Decline dialog appeared, and Join
  launched Calculate with the invited activity id; both XOs then showed two members in the room. Nothing was
  broken and no code changed — the earlier "never shows" wording is corrected in the evidence files. This also
  closes the last open thread of the sharing investigation (N48). Evidence:
  `workshop/reports/n59-evidence-20261224/cron1300-framecheck/`.
- **The rebuild rehearsal finished, through the power cut (12-24 PM, W2):** smarty kept power during the cut,
  so the from-scratch build had actually completed before the report died with the Pi. Per the recovery note,
  the partial artifacts were moved aside, the kernel source re-extracted fresh, and everything rebuilt clean:
  kernel tarball and SD-image checksums verify, the no-secret-keys gate passes, the no-SSE scan passes (634
  ELF files), and the rebuilt image matches the preserved v0.1 on every identity check — kernel configs
  byte-identical, `S40xo-mixer`, `xo-kernel.conf` and `os-release` identical; only build timestamps/ids and the
  known shadow re-salt differ. The release files themselves were re-verified intact right after the cut
  (`sha256sum -c` 3/3, the `.xz` matches `21f14ad9…def4` exactly) — publishing tonight is safe. Remaining W2
  tail (queued, not urgent): the small `build.sh` exit-code fix + the matching doc paragraph shortening.
- **Power cut (12-24):** Hermes's last push before it was 9:25 AM Pacific. Everything pushed is safe on GitHub. A-249 has Hermes check the release files first, then pick up the rebuild and the sharing tests.
- **Speed against the original OS (12-24):** the public page quoted two gains from the early Python 2 build; the v0.1 candidate doesn't show them against both old releases, so `docs/WHATS-INSIDE.md` now gives the newer, mixed numbers. Boot and launches were never timed on the original; `docs/BENCH-REALWORLD.md` has a one-hour version of that test.
- **Rebuilding v0.1 from the public instructions (12-24, W2):** the scripts that cut the release are now in `tools/release/`, and a from-scratch build following `docs/BUILDING.md` to the letter is running on smarty, in its own folder. It has already found and fixed one confusing step. *(Update 12-24 PM: rehearsal complete — see the entry above.)*
- **Invitations (12-24, N48):** an invitation reaches the other virtual XO but never shows on its screen. N59 looks for why (v0.2). *(Update 12-24 PM: resolved — it does show, in the Frame's tray; see the entry above.)*
- **Sharing, the honest picture (12-24, N48):** on two virtual XOs, Chat works both ways. Write joins, but typed text doesn't cross, most likely because our AbiWord is built without its sharing plugin. Adding it is N58, for v0.2. v0.1 never promised sharing, so nothing changes for the release.
- **Write can be joined too (12-24, N48):** on two virtual XOs, one joined the other's Write from the Neighborhood. Both pages were blank, so typing together is still to be shown.
- **Sharing, one step closer (12-24, N48):** on two virtual XOs, one joined the other's Chat the way a child would: Neighborhood, click the bubble, Join. A message came through. Write and invitations are next, then two real XOs.
- **New front page (12-24, A-243):** the README now invites people to dust off their XO: three steps, five things to try, and a form to show it off. The technical half is in `docs/WHATS-INSIDE.md`. I also corrected claims of mine that went further than the evidence, and the release page and posts now say the XO must be unlocked and the card 4 GB or more.
- **Every document now describes the frozen v0.1 (12-24, A-242):**
  - **The front page:** v0.1 out, the modern Sugar photo, the activity list.
  - **The build guide:** the real v0.1 recipe, the `v02chat` flavour plus the 7.4 kernel.
  - **The hand test:** a results table, your check included.
  - **The spec:** an "As shipped in v0.1" section and milestone results; the QoL, graphics, compressed-root and boot docs carry their v0.1 status.
  - **Your release notes** moved to `workshop/`; the public text is the release page.
  - **Hermes's W2:** commit the release-cutting scripts and re-run the build guide from scratch, after the release.
- **The repo has a tidy front (12-24, A-241):** the top level and `docs/` are the product; everything the AI team works from (the task board, the mailbox, status, 229 reports, history) is now in `workshop/`, in the open, with its own README. The front page now offers the v0.1 download instead of saying there are no images, and links to how-we-tested. Hermes updates its schedule's paths (W1, with your approval).
- **Correction (12-24):** "no AI credits" was my mistake, not your rule; you've wanted it transparent since 12-06. The release page now has a "How it was built" section, and every post credits the AI team: Claude as architect, Hermes on a local Qwen model doing builds and bench tests. Since you made `coreyfro/xweetx` public, the drafts link there, and the release goes there too.
- **Your check on the final card passed (12-24):** Shutdown from the menu powers off, and you heard "hello". **R1 is done: v0.1 is `c3031f8f`.** Left: the releases repo address (for the links), the upload, the posts.
- **v0.1 is FINAL: image `c3031f8f`, files in `output/release-v0.1-n57/`** (12-24, 01:40 PST). K37 found the n56 image silent at boot: the PCM channel was off. It measured that through the XO's own microphone: booted 40–47 vs stock values 1428, with the silence floor at 46. N57 adds one boot script that sets OLPC's stock mixer values; it's the only file changed vs `c53efd97`, and on .118 after a clean boot it measures 1426. **R1: approved**, pending your 10-minute check on the final card (A-236).
- **Release timing (owner, 12-23):** release late 12-24 Pacific; the owner spends 12-24 on the posts. The image freezes at 12-24 noon PST: the sound test (K37) and, only if needed, the one-file sound fix (N57) land before then. After that, anything found becomes a known-issue line. The drafts now mention 16-bit and no longer claim Chat speech or sharing.
- **v0.1 is now 16-bit: candidate `c53efd97`** (Hermes back, 12-23 evening, N56). Checked file by file against `60f43006`: only the 16-bit file and the fallback note changed, and the kernels are byte-identical. Release files re-cut in `output/release-v0.1-n56/`; the release notes say "16-bit colour, as on OLPC's own images". Next, K36 on .118 proves it boots at 16. Hermes also fixed a small build-script bug, a doubled OS name on repeat runs.
- **luthic is back and serves Hermes's model again; smarty is free for builds** (owner, 12-23 evening; A-233). The 16-bit respin only reruns the last build steps, so it should take minutes.
- **Why Hermes went quiet (2026-12-23, no push after 10:36 PST):** most likely the laptop. Hermes's model has been served from luthic since 12-17, and the owner reports luthic crashed. Fix: restart the model server on luthic (or move it to smarty), then restart Hermes with the prompt in `workshop/HERMES-START.md` section 5.
- **Your call: v0.1 goes 16-bit; kernels stay as tested** (6.18 default + 7.4). I added the 16-bit file to the build, the same one you and K31 ran. Hermes respins as N56; only that file may differ from `60f43006`. Write the N56 image for the final hand-test card.
- **16-bit vs 24-bit measured (K31).** At 16-bit the XO-1 draws about **2× faster** and reaches Home about 3.5 s sooner; activities launch equally fast. v0.1 ships 24-bit as built; v0.2 will make 16-bit the XO-1 default (N55).
- **v0.1 final candidate: `60f43006`** (12-23 morning). It has both fixes: sound on at boot and TurtleBlocks programs run. Checked file by file against the last image: only TurtleBlocks' three files changed. The release files on smarty are re-cut in `output/release-v0.1-n54/`. Your hand test on `651d816f` still counts; if you haven't written a card yet, write `60f43006`.
- **TurtleBlocks is fixed and in the v0.1 candidate: image `60f43006` (N54, 12-23).** The bug (Python 3.14 removed something the activity uses) was proven on .152 first, then rebuilt, then checked file by file against the previous candidate: the ONLY code change is the three TurtleBlocks files it patches — all nine activities now work. Release files re-cut into `output/release-v0.1-n54/` (write your hand-test card from there, or from the preserved image `output/sdimage-v02chat-60f43006/beetx-v02chat-xo1.img` — byte-identical, round-trip proven). Detail: `workshop/reports/n54-tb-astconstant-respin-2026-12-23.md`.
- **Second v0.1 bug — FIXED (see the entry above): TurtleBlocks opens but no program runs** (Python 3.14 removed something it uses; upstream has the same bug). Hermes found it measuring animation; the fix was proven on .152 and shipped in N54 (`60f43006`). Your hand test moves to the new image; the fix changes only TurtleBlocks' own files.
- **The sound fix is built: image `651d816f` is the v0.1 candidate** (12-23, early). It differs from the last one only in the mute fix (checked file by file). You can write your hand-test card from it now; the release files get re-cut from it next.
- **One v0.1 bug found and fixed: every boot started with the sound muted** (Sugar restores the volume but not the mute switch). The fix is committed; Hermes rebuilds the image (N53) and re-cuts the release files. **Wait for the new image before writing your hand-test card.** New hand-test line 7a checks it.
- **v0.1 is built and the release files are ready (12-22 night).** The rebuild (N37) caught and fixed one wrong kernel piece before any card was written; /home now grows to fill the card by itself (VM-proven); the release files (image, source, parts list, checksums) sit on smarty in `output/release-v0.1/`, unsigned as you decided. Next: your hand test on that exact image.
- **The v0.1 rebuild (N37) is running** (started 5:37 PM PST 12-22, about an hour): the Shutdown fix (VM-proven), multicast, the boot-message fix, `LICENSES.txt` on the card, and the /home grow (merged cleanly; its first-boot check runs on the new image before you write a card). Then your hand test, with new lines 8a/8b for Shutdown and Restart.
- **16-bit display works on a real XO (your test, 12-23).** Hermes measures it against 24-bit (K31); the Geode plan is in `docs/GEODE-PLAN.md`.
- **K28 passed (2026-12-22, with you at the bench):** 7.4 booted twice on .152, Sugar's Home screen came up, the old display fault is gone (proven at register level), and it rebooted cleanly back to 6.18 every time. With your .93 run (lid and brightness keys), 7.4 is v0.1's second kernel. The Shutdown fix (N50) is built and in its VM proof; the v0.1 rebuild (N37) follows, tonight if all goes well.
- **You found a v0.1 bug (2026-12-22):** Sugar's own Shutdown and Restart buttons don't finish: they hang on 6.18 as well as 7.4, so it's our image, not the new kernel. Hermes fixes it first (N50); the fix goes into the v0.1 rebuild, and the hand test gains Shutdown and Restart lines. Also from your .93 session: 7.4 reaches Sugar's Home screen, survives a lid close, and the brightness keys work.
- **Write shares too (N46 done):** Alpha shared Write with the normal button, and Bravo joined. Caveat: Bravo's side was started by a test script, so next comes joining the way a child does, by clicking the shared icon in the Neighborhood view (N48), then a table of which activities share (N49).
- **Sharing works between two VMs:** Alpha shared a Chat, Bravo joined, and messages went both ways, all through the normal Sugar buttons (N46). The fix was the test VMs' network routing; nothing changed in the image. Next: a second shared activity (Write's Share button didn't open in the test; Memorize is the fallback), then the multicast kernel option for real Wi-Fi (N47), then your two XOs (K30, after O22).
- **Zygote image rebuilt on the rehearsal tip (N45):** `output/sdimage-v02zy-6dbfc87f/` boots to Home in the VM; your optional zygote card (O17) now points at it.
- **Sharing, first results (N46):** two VMs of our image find each other and see each other's shared Chat, but joining it doesn't complete yet. Two likely causes, both quick to test: the test VMs send room traffic out the wrong network card, and our kernel has IP multicast switched off (`CONFIG_IP_MULTICAST`, which sharing needs on real Wi-Fi). Hermes tests the first now; turning multicast on is row N47.
- **Activity sharing is the v0.2 headline (your call, 2026-12-22):** the sharing software is already in v0.1, but nobody has shown two XOs sharing yet. Plan: Hermes writes the design (D85: how XOs find each other, what's exposed on the network, which activities share), proves it between two VMs (N46), then on .152 and your second XO-1 (K30). Your part is O22: put the second XO on our image and the same Wi-Fi, after the VM proof.
- **Kernel options priced (N41) and backup kernel ready (N42), 2026-12-21 evening:** turning on all six modern options our lean kernel leaves off (better low-memory handling, memory-pressure signals, exFAT, two disk schedulers, write throttling) costs only 24 KB of kernel and 48 KB of memory. So after v0.1 the question is only whether they help, which a card trial will show (N43 builds that image). The 7.3.10 backup kernel for v0.1 is built and reaches Home in the VM, so the rebuild never waits on a kernel.
- **/home auto-grow tested (N39, 2026-12-21):** in a VM with a 4 GB card, the first boot grew /home from 256 MB to 2.2 GB in 1 second, never tried again, and Sugar reached Home. So if you want it in v0.1, it is ready; your call (OWNER-TODO §1).
- **Real-world benchmark designed (2026-12-21):** `docs/BENCH-REALWORLD.md` has 15 everyday actions (boot, six activity launches, Journal, a PDF in Read, switching, memory, shutdown), three rounds each on the original OS and on ours, on your second XO-1, timed from phone video. Hermes prepares the test PDF and the tool that turns your times into a table (D83), then writes the report (D84) and cross-checks our side with its own timing (K29).
- **Seven cards on Linux 7.4 on your XO-1 (your run, 2026-12-21):** sequential reads are stuck at 18 MB/s, so the slot is confirmed as the limit (each request is capped at 64 KB). But small reads got 20-35 % faster than on the 2008 kernel, and that is the kind of speed you feel. The new A2 card is no better than A1 on the XO. Card advice unchanged. Bonus: the first real-hardware run of our 7.4 kernel, an hour of heavy I/O, no errors. Report: `workshop/reports/sdbench-xo1-74-2026-12-21.md`.
- **Wi-Fi password box (D75b, 2026-12-21):** Hermes tested the "network saved, but no password stored" case. The box closed itself at 111 s, like the never-joined case. So your line-2 failure is still unexplained. It happened on the same image, but on your second XO and your network, so what you clicked is the missing piece. The rebuild (N37) now waits only on the 7.4 bench test (K28).
- **.152 solved (Hermes, 2026-12-21 noon):** it never went down. It came back on 6.18 after the 7.3 test at 01:46 AM, then its USB Ethernet dropped 579 times overnight and lost its address, until your replug. So the 7.3 fix did not cause a hang; that worry is closed, and the 7.3 test (K27) is done. Hermes also found its serial logger had died, and restarted it. Ask: reseat or replace that adapter or cable. Next: D75b now; K28 (7.4) when you can be at the bench.
- **A2 card (you ordered one, 2026-12-21):** none of our six cards is A2 (read from each card's own register). O20 is your benchmark run when it arrives; D80 has Hermes decode card classes in the compare table, check whether Linux can use an A2 card's cache on the XO-1's controller, and write a fair test that runs on our new kernel.
- **.152 is up (you, 2026-12-21 ~20:00 UTC; addendum ~20:15):** it was never off; only its USB Ethernet had dropped, and your replug fixed it. Hermes now checks serial before calling a card down, and digs out why the Ethernet dropped. A-178 tells Hermes to probe it first, read the serial log from 01:40 PST to find out whether the 7.3 test reboot really hung or its own probes were wrong, then run D75b. K28 waits for you at the bench.
- **SanDisk Extreme PRO on smarty (your run, 2026-12-21):** best of all six cards on smarty: 62 MB/s sequential writes (next best 34), reads level with the Samsung EVO, and the steadiest small writes (865 per second, worst 9.6 ms). Same verdict as on the XO-1: best card, but the XO-1 only gets a little of it. Advice unchanged; the card is free for the Pi. Report: `workshop/reports/sdbench-smarty-2026-12-20.md`.
- **SanDisk Extreme PRO on the XO-1 (your run, 2026-12-21):** the best card we've measured on the XO-1, but only just: the most small files written per second (555), the fastest sequential writes (12.1 MB/s) and much the steadiest (worst write 7 ms). The SanDisk Ultra A1 is close enough that it isn't worth buying Extreme PROs for XOs. `workshop/reports/sdbench-xo1-stock-2026-12-20.md`.
- **7.3 fix works at the hardware level (K27, 2026-12-21 night):** with the fixed kernel, the display chip's "show live picture" signal stayed on for 25 minutes through boot, Sugar and Home, and there was no warning from the fix. But when Hermes rebooted .152 back to 6.18 afterwards, it never came back. That may be caused by the fix (the lid switch and power-event wiring now actually work on 7.3), so we're treating it as a suspect. Needs you: look at .152 before power-cycling it (see your list), then a screen check and a watched reboot when you're at the bench.
- **7.3 black screen: root cause found, and it's a Linux bug (2026-12-21):** since kernel 7.1, the XO-1's GPIO driver (the part that switches the computer's signal pins on and off) has a mistake: its helper functions use an empty copy of the driver's settings, so they write to the wrong hardware addresses. Our display driver's "show live picture" switch never gets through, so the screen stays on its first frame. It also affects the lid switch on 7.x. I wrote the fix (patch 0003 for the 7.x kernel). Hermes builds and tests it on .152 (K27), then it goes into the respin. That's another kernel email for you after v0.1 (to linux-gpio). Your XO at .93 can be powered off now.
- **7.3 black screen, cause found at the hardware level (2026-12-21):** on your XO, the wire that tells the display chip to show live pictures is switched off. With it off, the chip keeps showing one old frame. On .152 under 6.18 it's on. Our driver switches it on at boot, and something later switches it off. Next: Hermes finds the moment it happens on .152 under 7.3. Tonight, with you watching, it flips that one bit back on at your XO, and Sugar should appear.
- **Double-click fix works (D74, 2026-12-21):** in a VM with the XO-1's 256 MB, Hermes reproduced your freeze (8 clicks, 8 copies, X killed), then proved the fix: 8 fast clicks start one copy and X survives. It goes into the respin. The follow-up check on the exact thing you did — double-clicking the activity icon in the Journal list — is DONE (evening of 12-20): double-clicking the icon twice starts exactly one copy and X survives, on both a fresh entry and one that already has an id. It also fixed a wrong claim in Hermes's own earlier report: in the Journal list, the small activity icon at the start of a row is what launches on a click (clicking the rest of the row does not) — your gesture was exactly that icon, and it is now proven fixed.
- **The 7.3 black screen, first answer (2026-12-20 evening):** Hermes read your XO at .93 directly. Sugar had drawn its whole desktop into the XO's screen memory, so nothing is hung: the panel just isn't showing that memory. The suspect is the display controller chip (the DCON) holding an old frame. Next: Hermes reads the display hardware's settings (read-only), then tonight you watch the XO while it tries three quick steps. It also found Sugar sometimes starts before X is ready and dies; that's an easy fix (D76) and goes into the respin.
- **You're at work (from ~21:35 UTC 2026-12-20).** Hermes works on what needs no hands or eyes: the 7.3 capture on your XO at .93, D75 and D74, then the .152 7.3 leg. Anything that needs you (a look at a screen, a power-cycle) goes in one list for tonight.
- **Hand test line 9 FAILED (2026-12-20 evening):** 7.3.9 on your second XO-1 gave a black screen that updates only when you switch back to X's VT. That blocks v0.1, because 7.x is first-class. Hermes diagnoses it on .152 (K26) and will ask you for a 30-second look at .152's screen. Its fix joins the respin (N37). K19 couldn't have caught this: its 7.3 checks read the framebuffer, not the panel.
- **Your hand test, first half (2026-12-20):** Terminal, Wi-Fi join, brightness keys and passive mode PASS. Two FAILs, both being fixed: double-clicking a Journal entry quickly launched 4-5 copies and froze the XO (D74), and the Wi-Fi password dialog didn't close by itself (D75). Then a respin (N37) and you recheck those two lines. Lines 5, 6, 9 and 10 can be done on the card you have now. Record: `workshop/reports/o14-handtest-2026-12-20.md`.
- **IT WORKS on a second XO-1 (owner, 2026-12-20 ~20:10 UTC):** a v0.1 card on another XO-1: trackpad, brightness keys, backlight at 0 (passive mode) and WPA Wi-Fi all working. That also points the dead-keys finding on .152 at an unfinished first-boot setup, not a bug (A-158/A-159).
- **K19 run 1, the real card, 2026-12-20:** both v0.1 kernels boot on .152's new card, and 6.18 and 7.3.9 are equal on health and speed (to SSH 19.7 s against 19.6 s). The serial cable caught every boot. Hermes finishes the remaining K19 runs, then it's your hand test. Also: a compressed root would be 2.3x (lz4) to 3.6x (zstd) smaller (D69). And the ext4 bug Hermes found reproduces on both kernels; a draft report is in `patches/upstream-drafts/`, being checked against the newest kernels before you decide whether to send it.
- **Your stock-XO card run (6 cards), 2026-12-20:** on the XO-1, reads are the same on every card (about 17 MB/s and 1 ms; the XO sets the pace). Small writes differ up to 15x. The Patriot, .152's old card, was the worst by far (86 small writes a second against 300-626), which explains a lot of the sluggishness. Best: SanDisk Ultra 32 A1 (now in .152) and Kingston Canvas Select Plus 32 A1. Report: `workshop/reports/sdbench-xo1-stock-2026-12-20.md`.
- **The v0.1 card is in .152 (owner, 2026-12-20 ~17:10 UTC).** Hermes checks the serial console the right way (the first check was the architect's mistake: the serial port has no login prompt by design), then starts the kernel test K19. Then it's your hand test.
- **smarty's crashes, solved (owner, 2026-12-20):** the Dec 19 "power loss" was one of smarty's occasional crashes. Hermes investigated and found a corrupted zram config left over from an old attempt to switch to a swap file; the owner fixed it. The near-identical luthic never crashed, which pointed at the config. Hermes's D71 kernel crash is a different thing: it happened inside the virtual XO's own kernel, so A-152 stands.
- **K22, why .152's card stalls (Hermes, read-only), 2026-12-20:** the 3-second stalls are mostly in the 28 GB of the card that no partition uses, so the running system rarely hits them. But two spots inside the system partition stall on every read (K23 finds which files). Side finding: **every v0.1 card's /home is only 256 MB**, whatever the card size. The release notes now say how to grow it by hand (known issue 7), and D71 builds the automatic first-boot grow for v0.2.
- **Your smarty sdbench run (5 microSD cards), 2026-12-20:** none of them stalls (worst read 14 ms, against 3.2 s on .152's card). For reads on the XO-1 they should land within about 20 % of each other, because the XO's own overhead dominates. They differ on writes: the SanDisk Ultra 32 A1 is the best all-round, and the Kingston had a 110 ms write and a slow pause after writes (one run; repeat it). No order needed. Analysis: `workshop/reports/sdbench-smarty-2026-12-20.md`. The script now wipes the old partition table first.
- **K20 SD card profile (Hermes, read-only on .152), 2026-12-20:** the XO-1's reader is fine: DMA, high-speed mode, 17.1 MB/s sequential (the bus tops out near 20). .152's current card is the problem: under random reads it stalls for about 3.2 s at a time, back to back, so it was busy 98 % of the test. It's a no-name card (CID date "2003", blank name). Don't order cards yet: your A1 cards are the right kind; K21 and your `tools/sdbench.py` runs (docs/SDBENCH.md) rank them. K22 is finding out why the card stalls; D69 sizes a compressed root filesystem (we don't compress it today). Hermes's R1 evidence pack (D68, `workshop/reports/r1-evidence-v0.1.md`) is done.
- **Memory with work open (D58, VM, 2026-12-20):** with Write, Read (a PDF) and Terminal open at once, the XO-1
  barely starts swapping (half a megabyte, at the third activity); idle use is 62 MiB, well under the 150 MB budget.
- **Card tests rehearsed in the VM (D65, 2026-12-20):** the zygote (K8) and K18 card tests ran end to end on copies
  of their cards, and Hermes fixed four harness problems on the way. Removing the 3-second wait at X start shows up
  as expected (3.0 s down to 0.02 s in the VM). Hermes came back on its own after your Pi restart.
- **Both v0.1 kernels compared in the VM (D62 done, 2026-12-19):** no difference that matters. To Sugar's Home
  view: 17.7 s on 6.18.68, 17.5 s on 7.3.9 (within noise); same memory; the Journal survives a kill on both.
  On the exact v0.1 image, 7.3.9 reaches the login prompt 0.4 s later. The card benchmark (K19) decides.
- **Both v0.1 kernels timed on the exact v0.1 image (D62 part 1, VM, 2026-12-19):** boot to the login prompt is
  11.25 s on 6.18.68 and 11.63 s on 7.3.9 (+0.38 s); the kernels themselves take the same time, and memory at
  login is the same. The Sugar-side comparison (part 2) is next; your card benchmark has the final say.
- **The zygote measured (D57, VM, 2026-12-19):** preloading Sugar once and forking activities from it starts
  every activity about 0.6 s sooner (-12 %) for 8.4 MiB more memory at Home; still well inside the 150 MB
  budget. It's a v0.2 candidate; the card test (K8) has the final say.
- **The two-kernel v0.1 image is built and VM-proven (N31 done, 2026-12-19):**
  `sdimage-v02chat-199f048b` on smarty (checksum verified; preserved dir = the O16 write
  source). Carries 6.18.68 (default boot) and 7.3.9 (hold O at power-on, or
  `xo-kernel use 73d61`), plus the Journal fixes (built from main after A-126 landed).
  Both kernels were booted in QEMU from the shipped image bytes (VM): `uname -r` correct
  on each; first-boot tidy preserves the ship state (bzalt = k73d61); the guard spares a
  first-class O-key boot (no trial armed, no rescue reboot) while still trying a
  non-first-class kernel; `use 73d61` / `use 618` flip the slots with sha verification.
  **Write this image (199f048b), not 3866c50c or edcc9629** — both stay preserved until
  R1 (A-131). Docs re-pointed: `workshop/RELEASE-v0.1.md` (incl. the new Two-kernels section)
  and `docs/HANDTEST-v0.1.md` (new 7.x section). Full record:
  `workshop/reports/n31-two-kernel-image-2026-12-19.md`. One thing only you can prove: the VM can't hold the O key,
  so holding O to boot 7.3.9 gets its proof from your hand test (the 7.x section).
- **The Journal fixes are proven on the shipped image (N30 done, 2026-12-19):** Hermes verified all three
  datastore patches are really in the built image's code (markers in the shipped .pyc, with a pre-patch
  control), then ran the cut-power test: killed the datastore mid-rebuild at 100 entries, hard-stopped,
  rebooted — all 2000 seeded entries survived, the Journal index rebuilt in full, nothing quarantined or
  lost, and the third patch's behaviour held (zero wasted metadata write-backs). The image is preserved as
  `sdimage-v02chat-3866c50c` (checksum verified). Next: the two-kernel build (N31) — that image is the one
  you'll write. Details: `workshop/reports/n30-vm-proof-2026-12-19.md`.
- **Kernels for v0.1 settled (D61, 2026-12-19):** 6.18.68 (the newest LTS point release; we were on .66) as the
  default and 7.3.9 (the newest stable) as the second kernel. 7.4 isn't final yet (rc7) and isn't declared LTS,
  so v0.1 doesn't wait for it; it gets its own bench when it lands. The 7.3.9 build with our display driver is
  green, and the v0.1 rebuild (N30) is running on smarty.
- **Kernel policy written into SPEC 6 in your words (2026-12-19):** the primary kernel is the newest LTS (6.18
  now), always on its newest point release; the newest stable is always tested and shipped too; from the next LTS
  on, images carry two LTS kernels plus the newest stable; 6.18 is the oldest we support.
- **Your call, 2026-12-19: v0.1 ships the current 7.x stable kernel as a first-class citizen.** The card will
  carry 6.18 LTS (default) and the newest 7.x (7.4 if it is out); hold O at power-on to boot 7.x. Both get the
  same tests: VM side by side (D62) and the real-XO benchmark (K19) after you write the card. Write the N31
  image, not N30's.
- **Your call, 2026-12-19: v0.1 gets the Journal fixes.** Hermes rebuilds v0.1 with them first (N30): a fresh
  build, the usual checks, a cut-power test in the VM, then the docs point at the new image. Write that card
  instead of `edcc9629` (which stays as the fallback). Your cleanup worked: smarty has 285 GB free.
- **smarty has room again (N29, 2026-12-19):** /home went from 25 GB free (98 %) to 124 GB free (87 %), past the
  100 GB target. Hermes deleted ~104 GB of old models in `~/models-deactivated` and ~4 GB of its own scratch;
  every item is listed in `workshop/reports/n29-smarty-cleanup-2026-12-18.md`. Builds can run again. Optional, when you
  like: three folder deletes Hermes's approval setting blocked (a 74 GB old model folder, the N27 image dirs,
  six old build trees) would free ~190 GB more; the commands are in that report.
- **The Journal data-loss bug is fixed in the VM (D49, 2026-12-19):** power cuts at three points during a
  2000-entry rebuild lost no entries (before the fix, one lost 122). The cause was that Sugar never flushed the
  entry files to disk. The fix is staged, not in v0.1. Hermes's quiet spell last evening was the push wall
  again, not a stall. Also new: Labyrinth is packaged for v0.3; Distance is parked and TamTam is out (GTK2).
- **A data-loss bug found in stock Sugar (D47, 2026-12-18):** if an XO loses power while the Journal is
  rebuilding its index, the next rebuild deletes the half-written entries (122 of 2000 in the VM test). Hermes
  also made the rebuild 2.5x faster (staged, not in v0.1). The fix for the deletion is now Hermes's top task
  (D49). My advice: ship v0.1 on `edcc9629` with this listed as a known issue, since OLPC's own images had it
  too; say if you'd rather wait for the fix.
- **Memory and Journal checks, in the VM (2026-12-18):** at Home, idle, Sugar uses well under the SPEC's 150 MB
  limit with no swap (D44). Switching views takes about half a second (D46). A big Journal (2000 entries) rebuilds
  its index in about 20 s on an idle VM, and half of that is saving after every entry; Hermes is testing a safer,
  batched save (D47) and checking whether the shell freezes for a few seconds early in that rebuild (D48).
- **The first-boot intro is now skippable in VM measurement boots (D40, 2026-12-18):** a new `VXO_SEED_INTRO=1`
  option on `tools/vxo.sh` pre-seeds the intro as done (the intro's own end state — nick/colour/age stored where jarabe
  stores them + an owner keypair), so measurement boots land straight on Home. Proven over five VM boots: the AT-SPI
  tree shows zero intro needles, the screenshot is the Home view with no wizard, and the D35 boot-chain numbers are
  unchanged (first jarabe window ≈14.5 s). The ~12–30 s first-boot wizard detour that blocked the D36 Journal-open
  measurement is gone; D41 (Journal open time) is unblocked. Harness only — no built image changes.
- **Overnight, VM performance work (2026-12-18):** the `sleep 3` removal is proven in the VM (the startup scripts drop
  from 5.4 s to 2.3 s; staged for after v0.1, D38). A first boot is no slower than later boots (D39), so Sugar's
  ~7 s start is CPU, not disk. The Journal with 200 entries indexes in about 10 s and search returns in under 3 s
  (D36). Next: skip the intro wizard in VM tests, time the Journal opening, and break down Sugar's 7 s.
- **The `sleep 3` out of boot, proven in the VM (D38, 2026-12-18):** the change is staged but in NO built image —
  v0.1 stays frozen at `edcc9629`, and the one-line enable happens only after R1. In three VM boots the boot script
  chain dropped ~3.1 s (5.4 s → 2.3 s), the first Sugar window still paints — now at ~11.5 s instead of ~14.6 s — and
  the session's wait-for-X-socket loop was shown doing its job. On the real card the gain will be under 3 s (single
  core: Xorg init now overlaps other start-up work); the card number is a later row. Report
  `workshop/reports/d38-s40xorg-no-sleep-3-2026-12-18.md`.
- **Boot time measured, in the VM (D35, 2026-12-18):** the first Sugar window appears at about 14.6 s after the kernel
  starts and the Home view at about 28-31 s. The biggest cost is Sugar's Python start-up (about 7 s). The cheapest
  win is a needless `sleep 3` in the Xorg start script; Hermes will remove it after v0.1 (D38), not in your card.
- **Hermes is back; the v0.1 card is ready (2026-12-18):** N26 built clean as `edcc9629` (smarty
  `output/sdimage-v02chat-edcc9629/`, checksum verified) with both fixes, and K17 proved them on the live card:
  16 F9 presses walk the backlight 15 to 0, one F10 brings it back, and the pad runs as a mouse. Your turn: write
  `edcc9629` (O16) and run `docs/HANDTEST-v0.1.md`. Hermes's silence was partly a push wall: Hermes 1.0's cron
  approval mode blocks `git push`; allow it for cron runs if you can. D28 (K8's memory script) and D19 (compiled
  Sugar census: +17.9 MB) also done.
- **Why Hermes went quiet (2026-12-17):** its model service stopped answering after 09:41 UTC. Gufo now serves
  `qwen4-35b-a3b` on luthic (tested from agent ~20:15 UTC: answers at ~73 tokens/s). Still to do on agent: point
  Hermes (now v1.0.x) at `http://luthic:8080/v1`, model `qwen4-35b-a3b`, provider custom/OpenAI-compatible; then
  `hermes cron run c38d63fa6241` and send the restart prompt. N25 is done (`d3b9ebb7`, PASS); N26 builds FRESH.
- **Hermes went quiet overnight (no push since 09:41 UTC), so I made both v0.1 fixes in the tree myself (~13:00
  UTC):** sugar patch 0009 makes the sun keys (F9/F10) change brightness (tested headless), and `boot/olpc.fth` no
  longer sets the touchpad to GlideSensor. What's left is the N26 build on smarty, which needs Hermes. If it is
  still quiet when you read this, start a fresh chat with the briefing in `workshop/HERMES-START.md` section 5 and
  point it at A-105.
- **v0.1 hand test failed, both causes found (O14/O15, 2026-12-17 ~10:00 UTC):** the pad moved no pointer and the
  sun keys did nothing. Your probe showed the pad (in the "GlideSensor" mode our images set) sends touches but no
  position, and the sun keys send F9/F10, which modern Sugar ignores. Mouse mode moved the pointer live. Overnight
  (A-104): Hermes writes the F9/F10 patch (D29), builds the v0.1 respin N26, and proves both fixes on the card by
  script (K17). In the morning: write N26's card (O16) and re-run `docs/HANDTEST-v0.1.md`. `ceca82e3` is dropped.
- **Import cost measured on the XO-1 (D1, 2026-12-16):** a 7 s sugar3 import is 51% GTK introspection setup, 34%
  stdlib, 15% Sugar's own code, 6% bytecode loading. Compiled Sugar can win ~1 s at most; the zygote (fork activities
  from a preloaded Python) reaches the big half, so it now leads the performance work (D21, then K8 on the card).
- **v0.1 candidate is now `ceca82e3` (N24):** `c1ddc867` + root password "olpc"; all probes and no-keys PASS.
- **O12 done (2026-12-16 ~19:15 UTC):** the `c1ddc867` card with the agent key is in the XO-1. Hermes runs the
  scripted card session (K14, Read re-test, K16, D1 cProfile) next; R1 follows.
- **v0.1 is XO-1 only (owner, 2026-12-16).** O4 and R2 are done; the XO-4 moves to v0.2 and its rows drop to P2.
  The v0.1 path: O12 (card + `sshkeys.pub`) -> K14 (scripted in advance by D17) -> R1 on `c1ddc867`. Compiled Sugar
  so far is sugar3 only (58 modules; image `92d4c290`, N18 dropped the 845 KiB of bytecode twins); the shell (jarabe)
  is next (D19 census, N19 build), and the payoff is unmeasured until D1's cProfile half runs on the card.
- **Activity survey + conformance suite (D11 + D6, 2026-12-16 ~15:00 UTC).** D11 (`workshop/reports/d11-activity-survey-v03-2026-12-16.md`):
  15 of the 21 not-in-image activities need nothing beyond v02chat → Tier-1 wave (Speak, Record, Log, Measure,
  ImageViewer, Portfolio, Abacus, Physics, Pippy, Chart, Clock + Jukebox after a card verify); Browse/Words/Moon/Scratch
  blocked on the XO-1 (WebKit2/SSE2, moved repo, gone). D6: `tools/test-activity-conformance.py` reproduces the toolkit's
  `ActivityBundle` rules rule-for-rule, proves itself with 17 negative/positive controls, passes 9/9 installed + 9/9
  source-trees + 19/20 candidates (tamtam's template FAIL expected) and adds porting notes: distance/labyrinth carry stale
  py2 exec labels (relabel to sugar-activity3), jukebox has comma-mimes, Terminal ships an empty `mime_types =`.
  Reports: `workshop/reports/d6-wp12-conformance-2026-12-16.md`. Session-bus conformance half stays card-lane (WP-12 part 2).
- **Compiled Sugar: the first image exists (N6, 2026-12-16 ~13:50 UTC).** `fd404f6c…` (smarty
  `output/sdimage-v02cy-fd404f6c/`) is the XO-1 candidate with Sugar's toolkit compiled to native code (58 modules,
  Cython), +10 MB. It is untested on the XO: the speed A/B (K12) needs it on a card (O7, after v0.1). Also done:
  the XIOX renderer installer runs in a container on the Pi (D7).
- **Next XO-1 card: `c1ddc867…` (N17, 2026-12-16 ~11:10 UTC):** the `6241db12` fixes plus the file-type database, so
  Read can open PDFs (it couldn't: K15). Write it from smarty `output/sdimage-v02chat-c1ddc867/` and **copy
  `sshkeys.pub` onto it** (the last card had none, so Hermes couldn't reach it). `6241db12` is never tested.
- **K15 Read half done; found a v0.1 image defect (2026-12-16 ~01:50 PST, cron-0100):** opened a real PDF (built locally,
  added to the Journal with the A-79 `sugar3.datastore` recipe) in Read from the Journal — **Read fails to render any
  document.** Root cause: the image is **missing shared-mime-info** (`/usr/share/mime` is empty — no magic/mime.cache),
  so Evince/GIO can't identify file types (a PDF is guessed as text/plain and rejected); the PDF renderer itself
  (Poppler) is verified working when called directly. This hits Read (one of the nine v0.1 activities) and anything
  relying on mime sniffing, and the N15 candidate (`6241db12…`) does **not** fix it. **Flagged for the architect: add
  shared-mime-info to the image; re-verify on the new card at the K14 re-test.** Report
  `workshop/reports/k15-read-pdf-validation-2026-12-16.md` + evidence dir.
- **XO-1 smoke test done; three Sugar/activity fixes queued in one rebuild (2026-12-16 ~08:00 UTC):**
  - Terminal crashed at start-up: a function removed in Python 3.12 (patch 0002).
  - The Wi-Fi password box still stayed up after NetworkManager gave up: NM 1.52 never sends its "give up" message on
    a timeout (checked in its source), so Sugar now closes the box itself at 110 s (sugar3 0007, 48 unit checks pass).
  - Resuming a Journal entry while it was still starting crashed the Sugar shell; that is why Memorize seemed
    broken (sugar3 0008).
  **Built: `6241db12…`** (N15, smarty `output/sdimage-v02chat-6241db12/`, all postchecks pass). The owner writes
  that card (O11), then Hermes re-tests (K14).
  Already passing on the current card: 6 of 9 activities, TurtleBlocks copy/paste, tap-to-click, Wi-Fi join, resume.
- **XO-1 resume works end to end (K10, 2026-12-16 ~00:40 UTC):** double-clicking a Calculate entry in the Journal
  reopened it with its saved history restored. Only the full smoke test (K11) is left before the XO-1 v0.1
  decision (R1).
- **XO-4 diagnosis (X5, X6):** the lead suspect is that this firmware's loader doesn't hand our built-in hardware
  description to the kernel. The SD card's failure is on the firmware's side; USB sticks work. The legacy stick
  (O10) settles both.
- **XO-4 first boot under way (2026-12-15 ~21:00 UTC):** `beetx-v01-xo4.img` (`40355d84…`) written and powered on with
  the serial capture running. **Our card was never booted:** the screen photo at `ok boot` shows the firmware
  (Q7P01: the owner had just flashed the developer-unlocked firmware; the November recon was on Q7C07) running a different olpc.fth (an Android one) from
  `sdhci@d4281000`, which hung loading its ramdisk. The firmware can't read the SD card (`dir ext:\boot` fails). From a USB stick our boot script runs
  (`BEETX: XO-4 (ARM)`) and hands over to our kernel, but nothing shows on screen or serial after that (2026-12-15 ~21:58 UTC). No LED heartbeat either: our kernel
  doesn't visibly run. Next: a stick of the official OLPC 13.2.11 XO-4 release
  (`a7b37ad5…`, built by Hermes, X4) to check the firmware handover and copy out the firmware's own hardware
  description (owner task O10), then a corrected kernel (X7).
- **XO-1 card `adeb4552…` written by the owner (~20:00 UTC):** Hermes's identity check passed; resume tests (K10) running.
- **Graphics test done (K7, 2026-12-15 ~19:00 UTC):** the XO-1's geode driver does use 2D acceleration (EXA), but
  offers no Xv video overlay. Over 3 runs each, window copies are ~1.28x faster than the plain framebuffer driver;
  filled rectangles and image uploads are slower. The two drivers ran at different colour depths as shipped (24 vs
  16 bit), so those two numbers mostly reflect bytes moved, not acceleration. Report:
  `workshop/reports/k7-c6-geode-2d-x11perf-2026-12-15.md`. The card was restored to its normal state without a reboot.
- **Tonight's cards, step by step:** given in chat 2026-12-15 ~19:15 UTC. The XO-4 Sugar card may now follow the
  first boot the same night if that boot reaches a login (board O3).
- **Your decision on keys (2026-12-15 ~18:10 UTC, A-70):** agents may put their own public key on a test card's
  boot partition to keep testing; images and the repo never carry keys. The .152 key stays. Hermes is adding a
  build check that fails any SD image containing a key, and checking the five preserved images against it.
- **Tonight: ONE XO-1 card, the final candidate `adeb4552…`** (2026-12-15 ~15:55 UTC, A-68). It holds everything:
  the Journal fix, Read's database, the TurtleBlocks paste fix, `nmcli`/`nmtui`, the Wi-Fi password-box fix, the
  touchpad kernel fix and tap-to-click. It's on smarty in `output/sdimage-v02chat-adeb4552/`. Write it into .152,
  install agent's key, try tapping, and tell us whether the pointer feels as good as before. If anything is off,
  the older `43701aae…` is preserved in `output/sdimage-v02chat-43701aae/`. The XO-4 first boot is unchanged
  (`40355d84…`, capture script running before power-on).
- **Tap-to-click is found and fixed, pending your finger** (2026-12-15 ~13:55 UTC, K5). The kernel fix works
  on the real touchpad. Tapping also needs the pad switched to its "GlideSensor" mode plus one X setting, and
  Hermes proved both live on the XO. Both go into one final candidate image (N4), along with the Wi-Fi
  password-box fix and everything else since. You write that one card (O5), tap, and tell us whether the pointer
  feels as good as before; if not, the mode change comes out again.
- **Sugar's own Wi-Fi join works** (2026-12-15 ~10:00 UTC, K4). Picking a network in the Neighborhood view and
  typing its password connects, as long as the password goes in within 2 minutes. Past that, NetworkManager gives
  up, but Sugar leaves the password box open, so a slow typist's password goes nowhere. Sugar never handles the
  "cancelled" message; the fix is queued (D13), then the next candidate build (N8). Also: the optimised Python
  library build worked with the proper fix (3% smaller, nothing shipped).
- **The "striped screen" captures were our bug, and TurtleBlocks clicks work after all** (2026-12-15 ~05:00 UTC,
  A-61). Since 12-13, the tool that photographs the XO's screen read it in the wrong colour format (16-bit instead
  of X's 32-bit), so every capture looked striped. Re-read correctly, the old captures are crisp. They show that
  TurtleBlocks' "Load example" click did open the sample chooser, so the "toolbar doesn't respond" finding was
  wrong. Tools fixed; Hermes re-checks the affected results next. Also overnight: the next XO-1 candidate image
  built green (`7b31ad27…`, with the TurtleBlocks paste fix, nmcli/nmtui and the faster Python startup); the XO-4
  one is building. Your write images are preserved.
- **Hermes has a full day of work queued (2026-12-15 ~03:20 UTC, Instruction 44).** You asked to keep it moving while
  you're at work. Nothing in the new queue waits on your card writes. Hermes first copies the two images you'll
  write (`43701aae…` and `06491f01…`) into preserved folders, then builds the next images (TurtleBlocks paste fix,
  nmcli/nmtui, faster Python startup). On the XO in .152 it runs the queued checks: Chat, the Python saving,
  tap-to-click, Sugar's Wi-Fi join, and the boot and graphics profiles. Desk work: the v0.1 notes, the first
  compiled-Sugar experiment on the Pi, and the activity survey. When you write a card, Hermes switches to it.
  **The order lives in `workshop/TASKS.md`:** every task has a priority (P0 = v0.1 can't ship without it, down to P3)
  and the tasks it needs. Your own steps are in the same table (O1-O7). `tools/next-task.py` prints what is ready
  next in each lane, so a stall on one task moves work to the next ready one.
- **TurtleBlocks copy/paste is broken upstream; the fix is queued** (2026-12-14 ~19:55 UTC, A-58). Hermes found that
  pasting into TurtleBlocks silently does nothing. Cause: two GTK2-era clipboard calls in turtleart-activity v220
  (upstream's own GNOME launcher does it right). The patch is small and goes into the *next* build, not the card
  you write tomorrow. Chat opens and closes fine, but its message box doesn't appear. One bounded check is queued
  for the next card run. Chat's real test, sharing between two XOs, needs a second XO on the bench: your call.
- **XO-4 Sugar image rebuilt with the Journal fix — new sha `06491f01…`** (2026-12-14 ~19:10 UTC, A-57):
  supersedes `ea9f4e59…`. Built incrementally from `sugar3-dirclean`; the double-click fix is verified in
  the build tree AND in the image itself. Tomorrow's first boot stays the smaller `40355d84…` B12a image;
  this is the second-card image. Checklist owner line updated.
- **The XO-1 card to write is now `43701aae…`** (2026-12-14 ~15:50 UTC): `beetx-v02chat-xo1.img` on smarty in
  `output/sdimage-v02chat/`, with Read's SQLite fix and the Journal-reopen fix (both checked in the image). It
  supersedes `c89aaf11…`. A virtual-machine boot of the XO-4 Sugar system got through to Sugar's session launcher. The
  XO-4 serial capture script is ready for tomorrow (`tools/capture-xo4-serial.py`, named in the checklist). Hermes
  was quiet for ~2.5 h this morning but is back; nothing was lost.
- **Morning (2026-12-14 ~15:00 UTC).** Memorize now speaks: the audio device goes from closed to running while it
  talks. The XO-4 Sugar card image is ready (`beetx-v02-xo4.img`, sha256 `ea9f4e59…`, smarty
  `output/sdimage-xo4v02/`); still boot the smaller `40355d84…` image first. I fixed the Journal-reopen patch (a GTK2
  call that broke reopening entries). The XO-1 image with that fix and Read's SQLite fix is building now; when it's
  green, it's the card to write. The 05:27 mystery on smarty was Hermes's own build under the wrong name. Builds now
  launch from a script that's printed first.
- **Overnight, v0.1 (2026-12-14, to ~13:00 UTC).** **XO-1:** the smoke test on your new card passed 8 of 9 activities.
  Read fails because Python was built without its SQLite module; that's fixed, and a rebuilt card image follows. The
  simulated clicks work again on a fresh boot. **XO-4:** a card image is ready (`beetx-v01-xo4.img`, sha256
  `40355d84…`, on smarty in `output/sdimage-xo4/`), with the new sound support in its kernel. The first-boot steps
  for you are in `workshop/XO4-BOOT-CHECKLIST.md`: you write the card, and the screen plus the USB-serial console tell us
  how far it gets. XO-4 Sugar is building. **Found and queued:** smarty's Buildroot copy carries uncommitted local
  fixes that the builds depend on. They become patches in our repo so v0.1 rebuilds from a fresh checkout.
  **Size-optimised build:** -11.7% rootfs, -25% libpython (to be measured for speed later).
- **v0.2 clicks (2026-12-14, ~09:40 UTC): the touchpad buttons work, tapping doesn't.** You checked by hand. Hermes's
  "dead clicks" are its own injected test clicks failing, not a v0.2 fault, so it is fixing its test tooling (A-47) and
  then resumes the Wi-Fi dialog test. Tap-to-click is a separate small item: Hermes checks whether the stock OS turns it
  on and proposes matching that. Both evening reboots of the XO were Hermes's own test reboots, not a fault. **The card
  to write is the Chat + audio image:** `beetx-v02chat-xo1.img`, sha256 `c89aaf11…` (on smarty,
  `output/sdimage-v02chat/`). The stock XO is at .118 and runs OLPC OS 8.2; Hermes can log in.
- **Chat stack builds (2026-12-14 ~05:50 UTC):** telepathy-gabble 0.16.7 (the Jabber/XMPP side of collaboration) is
  in the `v02chat` build, all build checks green, +1.5 MiB. Three snags, each fixed once: voice calls turned off (Chat
  is text), one build step run under smarty's emulator, and a check that now reads the file instead of trusting it
  exists. Next: the same build plus the Memorize audio fix as its own card image. If it's ready before you write
  `7ede85f4…`, write that one instead (same nine activities, plus Chat and audio). The stock XO wasn't reachable at
  .65; it needs your key install (and perhaps its address) when you're home.
- **v0.2 nine-activity build green (2026-12-14 ~02:30 UTC):** Write, Terminal and Read plus the Read/Terminal/Journal
  fixes; image `7ede85f4…` (SHA256SUMS beside it), rootfs +99 MiB against v0.1, still fits 2 GB. The next card to
  write. On the current v0.2 card: **boot to home view 75.2 s** (v0.1: 77.5 s). Memorize is silent: the image lacks
  GStreamer's `autoaudiosink`, which Sugar's speech asks for; the next v02 build adds the autodetect plugin. The
  Chat collaboration stack (telepathy-gabble) is building on smarty.
- **v0.2 preview rebuilt: now with Write and the three bug fixes — nine activities (2026-12-13
  ~17:49 PST).** sha256 `7ede85f424323d42c4322d101846742192c1596e9520bdc`
  (`output/sdimage-v02/beetx-v02pre-xo1.img`; SHA256SUMS beside it re-verified to match).
  AbiWord/Write joins Terminal and Read, and the three fixes approved from the card preview ride
  along (Read start, Terminal close, Journal reopen); every build check green, including probes
  that load each stack's libraries. Rootfs +99.0 MiB against v0.1; same ~1.88 GiB geometry, fits
  the 2 GB card. **This is the one to write**; it supersedes the a951e26f build below. Detail:
  workshop/reports/v02-a37-write-rebuild-green-2026-12-13.md.
- **Write builds (2026-12-14 ~01:05 UTC), on the eighth attempt.** AbiWord 3.0.8 (GTK 3) with the libgsf/wv/goffice
  stack and the Write activity. Seven walls, each a small understood fix (GCC 14 and new-glib strictness in old C/C++,
  autotools drift, one plugin that can't build under GTK, dropped). Folded into `v02` with A-37's three fixes (Read,
  Terminal close, Journal reopen); the next v02 build carries all of it, nine activities.
- **v0.2 preview on the XO (2026-12-13 ~21:00 UTC).** The owner wrote and booted the card (kernel built today, 10:46
  PST). First results: the six v0.1 activities open and close; syslog runs; an HTTPS fetch with certificate checks
  works (v0.1 couldn't); Journal saves with thumbnails; the speech element loads. Three bugs, all fixes approved for the
  next v02 build: Read fails at start (a Python 2 import left in `sugar3/network.py`); Terminal opens but won't close
  (an unguarded `/proc` read); Journal reopen (the title-edit bug, D9). Sugar's Wi-Fi join test is under way with
  logging on. Write (AbiWord) is on its fourth build attempt on smarty.
- **Terminal and Read build clean (2026-12-13).** Terminal (VTE 0.66 on musl, three attempts) and Read (Evince
  plus libhandy, two attempts) each built in their own output directory with every check green; the v0.1 and v0.2
  images are untouched. They join the image once tested on a card. Next on smarty: Write (AbiWord).
- **Hardening costs measured (`workshop/reports/wp19-hardening-d5-2026-12-13.md`, corrected the same day).** PIE and full
  RELRO are on: 8-15% code size for PIE; a few KB per binary for RELRO, plus ~25,600 relocations bound at every
  start of the core stack. The stack protector is **available on musl but off**; FORTIFY needs glibc. The trade-off
  is the owner's, once the performance pass has the start-up cost in seconds.
- **v0.2 preview, third build: now with Terminal and Read (2026-12-13 ~19:30 UTC).** sha256
  `a951e26f7d1bc20ea5e9258a6bbf4f6ca3e1fed119d8243b879bc97d29e4b40b` (`output/sdimage-v02/beetx-v02pre-xo1.img`),
  every check green, including new probes that load Terminal's and Read's libraries. Rootfs +44.9 MiB against v0.1;
  the image is still ~1.88 GiB and fits a 2 GB card. (Superseded as the write source by the
  nine-activity rebuild above; still the image on the card in .152.)
- **v0.2 preview rebuilt (2026-12-13 ~10:00 UTC), now with speech:** sha256 `237c3821…` (SHA256SUMS beside it in
  `output/sdimage-v02/`), all checks green. Adds espeak-ng 1.52 and Sugar's GStreamer speech plugin (Memorize can
  talk), crond off, the GConf leftover dropped. +25.4 MiB, mostly espeak-ng's voice data for every language. This
  is the one to write to a card; it replaces the 04:50 build below.
- **v0.2 preview built (2026-12-13 ~04:50 UTC)** on smarty: `output/sdimage-v02/beetx-v02pre-xo1.img`, sha256
  `3a832c80…feff9a1` (SHA256SUMS beside it), every build check green. Same 2 GB card layout; +1.5 MiB for the four
  fixes (Sugar's `res_init`, syslog at boot, TLS via Python `ssl` + CA certificates, libXtst pinned). The v0.1
  image is untouched. Needs the owner to write it to a spare card.
- **Structural audit done (C2):** stock 11.3 (883) and 13.2.11 against v0.1 at idle. One gap needed for v0.1 (TLS,
  fixed in the v0.2 preview); about 13 "later" (Journal backup, power policy, keyring, fonts and input methods for
  other languages, a non-root user model...), about 10 "never". `workshop/reports/structural-audit-2026-12-12.md`; the v0.1
  notes' "What is NOT in v0.1" section is filled from it.
- **Sugar's ad-hoc network at boot, explained:** a Sugar setting, on by default, joins an ad-hoc network 60 s after
  start when no known network is around. That's how XOs find each other in a classroom without an access point, so
  the image keeps it. Only the bench card turns it off.
- **v0.1 joined the owner's home Wi-Fi (2026-12-13 ~02:00 UTC), then forgot it.** A saved system connection, no Sugar
  UI: signal 100/100, an address from the home router, 30/30 pings to the gateway (0% loss, ~0.6 ms), DNS works. It
  joined at boot by itself in 2 of 4 tries; the other 2 needed a manual activate (v0.2 item). Every cycle ended with the
  connection deleted and no password left on the XO, verified three ways. **v0.1 has no secure-web (TLS) client at
  all**: no Python `ssl`, no curl/openssl, and busybox wget is HTTP-only. That is a v0.1 gap; the v0.2 preview adds
  it. Sugar's own Wi-Fi dialog still stalls after taking the password; written up for v0.2 and closed for v0.1.
- **v0.1 joins WPA2 Wi-Fi (2026-12-12 ~22:40 UTC).** Through a NetworkManager keyfile, with no Sugar UI: the XO joined
  the test hotspot at boot by itself, signal -46 dBm, 291/300 pings. The radio is cleared. The Sugar Neighborhood join
  is next, then the owner's home AP. The Pi is off the home Wi-Fi (owner's call); eth0 is its only uplink. v0.2 list:
  Sugar activates an ad-hoc network at session start even with autoconnect off; no libXtst in the image.
- **Wi-Fi on v0.1, first try (2026-12-12 ~18:10-19:40 UTC): not working yet, the radio isn't the cause.** Sugar's
  Neighborhood dialog works up to the password, but NetworkManager then sat waiting for the key (state 60, NEED_AUTH):
  the password never reached it. The same radio, driver and firmware joined WPA2 on the earlier build (step 2), so the
  "firmware FAIL" verdict is withdrawn (A-21). A driver reload during the run wedged the chip until a reboot; reloads
  are now banned. Next: repeat step 2's keyfile join on v0.1, then the Sugar join with the key's flags recorded. The
  home AP waits for that. The v0.1 notes for the group are drafted (`workshop/V01-NOTES.md`), revisions in A-22.
- **v0.1 boots (2026-12-12 ~15:00 UTC).** The owner wrote the v0.1 image to a second SD card and booted the XO-1 from
  it: it reached Sugar's first-run screen on its own, with no chroot; Hermes walked the intro to the **home view**.
  Verified on the running system: geode at **1200x900, 16 bpp** (the owner's preferred depth, first try), one Sugar
  session, the kernel's MSR/IOPL/DEVMEM options, olpc_dcon and zram up, all six activities installed.
  **Smoke test passed (~17:15 UTC):** reboot to home view 77.5 s on camera (the old chroot path took ~104 s), all six
  activities open and close, Paint's Journal round trip works. Next: Wi-Fi on v0.1, then an audit of what the
  original OS runs at idle that v0.1 doesn't (Instruction 42), and a draft of v0.1 notes for the owner. Hermes's smoke
  test (filmed boot, one Sugar, depth, six activities, Journal round trip) is next; SSH may first need the owner to put
  `sshkeys.pub` on the card's boot partition.
- **The v0.1 image is built (Instruction 41, 2026-12-12 ~11:14 UTC).** One SD image (`beetx-v01-xo1.img`, 2.0 GB,
  sha256 `c936fdf0…7257a9`, on smarty under `buildroot/output/sdimage-v01/`): modern Sugar as the image's own system,
  one Sugar session, geode by default (fbdev shipped as an inactive fallback), the 6.18 kernel with MSR/IOPL/DEVMEM
  verified in its config. **Needs the owner:** write it to a second SD card (raw dd is theirs). Then Hermes smoke-tests
  it on camera. Also done: the launch-command re-measure (3 boots: Calculate ~17/23 s, Paint ~17.5/23 s, home 29-33 s,
  camera reboot-to-home ~104 s); Wi-Fi (36) has started now that the Pi has Ethernet.
- **Stock comparisons ready to fire (Instruction 39 done, 2026-12-12 ~01:25 UTC).** Both original OS versions
  (11.3.0 build 883 and 13.2.11) reached their home views in a chroot on .152; the run script
  (`tools/m2_stock_run.sh`, launching with `sugar-launch`) dry-ran cleanly and `workshop/M2-STOCK-CHECKLIST.md` lists the
  owner's steps (~25-35 min per XO). The chroot timings (~37-40 s for Calculate/Paint) are rehearsal numbers on our
  kernel, not results. The card is back as 38 left it. **Camera (40):** found and working; framing accepted; frames
  stay off the repo until the owner approves a cropped still.
- **Bench camera queued (Instruction 40, 2026-12-12).** The owner put a webcam on the Pi, aimed at .152. Hermes
  builds a capture tool and a frame matcher, validates it against one filmed reboot, and the M2 checklist then times
  power-on to home view by camera on every OS, with nothing installed on the stock XO. Frames stay on the Pi, out of
  the repo; capture only during runs. Queue: 39 → 40 → 36.
- **Stock comparison prep under way (Instruction 39, 2026-12-11 ~20:05 UTC).** Both original OLPC OS trees are
  fetched, checksum-verified and mounted from the USB drive on .152 as chroots: `stock113` (OLPC OS 11.3.0 build
  883, 983 MB) and `stock1311` (13.2.11, Fedora 18, 1.3 GB). Next: run our tools inside them and start stock Sugar.
  **No power cycle needed:** the "display anomaly" was a misreading. 1200x900 is the panel's native mode, the DCON
  log line is expected since kernel 6.13, and the screen was the resting old Sugar's first-run name/colour wizard.
- **Geode works on the XO-1 (2026-12-10, ~21:30 UTC).** On the `devmem` trial kernel (6.18.66 with iopl and
  `/dev/mem`), the geode X driver comes all the way up: 1200x900, the DCON detected, EXA acceleration with its
  offscreen memory, Xorg at 8.6 MB. Modern Sugar (attempt 23) draws its home view under it with correct colours and
  no artifacts. Both trial kernels (6.18 `devmem`, 7.3 `dm73`) are on the card. **The v0.1 gate numbers are in: modern Sugar under geode on Linux 6.18 and 7.3
  (2026-12-11, ~16:30 UTC; medians of 3 boots each).** Start to home view 31 s on both; Calculate's window by ~13 s,
  on screen by ~19 s, on both; Paint the same (19-20 s on screen); memory available at idle 158 MB (6.18) vs 162 MB
  (7.3), next to no swap on either; reboot to SSH 54 s vs 62 s (7.3 is ~8 s slower to boot, as on 2026-12-06).
  Same compute speed. So for Sugar, the two kernels perform the same; 7.3 boots a little slower and has ~3 MB more
  free. Running one Sugar instead of two halves cold launch time (Calculate 24 s with the card's second Sugar,
  13 s without), so the v0.1 image runs one. Still to come in Instruction 38: fbdev launch times on 6.18, putting the
  card back to normal, and the report. Report: `workshop/reports/kernel-73-vs-618-geode-2026-12-11.md`. **Solved (2026-12-11, ~02:30 UTC):** the activities that "never drew" were
  a measuring problem. Taking a screenshot every 2 s starved the 433 MHz CPU. Without that loop, Calculate opens in
  29.3 s under geode and 29.5 s under fbdev (one run each; it was 25.1 s on the release kernel), and draws fully under
  both. Next (Instruction 38): 6.18 against 7.3 under geode, three boots each, with launch times; that is the v0.1
  gate. Reports: `workshop/reports/geode-iopl-2026-12-08.md`, `workshop/reports/lean-control-geode-redo-2026-12-11.md`.
- **The geode X driver gets much further (2026-12-10, ~18:00 UTC).** On a trial kernel with iopl, geode loads,
  takes over from fbdev and reaches screen setup; then it stops for want of `/dev/mem`, which the kernel didn't have.
  That's now on in the XO-1 kernel config (with system RAM still off-limits), and Instruction 37 retries geode on
  6.18, then measures modern Sugar on 6.18 against 7.3, both under geode: the numbers you want for v0.1. The card is
  back on the release kernel and fbdev meanwhile.
- **Activities wave 1 done on the XO-1 (2026-12-10, ~17:00 UTC).** On .152 with attempt 22, five of six work and
  resume from the Journal: Calculate, Paint, Maze, Turtle Blocks and Chat (offline, as v0.1 intends). Launch to the
  activity's own window takes 25-36 s and to its first drawn screen 38-55 s; each uses 39-60 MB. Maze restores
  the maze but not the player's position; that is how upstream saves it. Memorize still failed: the image's Python
  had no zlib. That is fixed in our tree (zlib and decimal on, checked by the build probe). **Update ~19:20 UTC:**
  attempt 23 built clean, and all six activities launch on it: Memorize draws its 4x4 board (37.9 s), and Calculate
  is unchanged at 25.1 s. Geode on both kernels is next. Report:
  `workshop/reports/activities-wave1-attempt22-2026-12-10.md`. Photos of the home view, Chat and the BEETX console:
  `docs/photos/2026-12-10/`.
- **The first activities run on the XO-1 (2026-12-10, ~06:00 UTC).** On .152 with attempt 21, Paint, Maze and Chat
  launch from the home view, do their job, and save to the Journal when stopped (Chat offline, as v0.1 intends).
  Calculate, Memorize and Turtle Blocks failed, each for a reason I confirmed in its source and fixed in our tree:
  Calculate used parts of Python removed in 3.14, Memorize assumed a speech engine, and Turtle Blocks needs a settings
  tool Buildroot leaves out of the image. Hermes builds attempt 22 with the fixes, then repeats all six, this time
  resuming each from the Journal. Its launch times (under 1.3 s) look like the launcher placeholder, not the
  activity, so they're being measured again.
- **M2b, memory and swap: PASS (2026-12-10, ~02:45 UTC).** Hermes measured attempt 20's modern Sugar on .152 by the
  protocol: cold boot, home view, 10 untouched minutes. With the card's own old Sugar stopped first (it starts at
  boot and was running underneath ours), modern Sugar uses **64.1 MiB** at idle (63.8 and 64.4 MiB on the two clean
  boots) against M2b's 150 MB limit and SPEC's XO-1 target of 100 MB, with **no swap at all**. With the old Sugar
  still running it was 84.3 MiB. Start to home view: about 40 s. Report: `workshop/reports/m2b-attempt20-2026-12-10.md`.
  Still open for M2b: activity launch times against stock (Write isn't packaged yet), a run on the `geode` X driver,
  and Arabic/Devanagari text with an input method. The clean figure rests on two boots, not three; the next
  measurement, on a card that boots straight into modern Sugar, uses three.
- **The first six activities are packaged (2026-12-10):** Calculate, Chat, Maze, Memorize, Paint and Turtle Blocks,
  each from its Sugar Labs release tag, installed the way Sugar installs a bundle (translations and bytecode compiled).
  Hermes builds them as attempt 21 after the M2b measurements, then launches, saves and resumes each on .152. Still to
  package for v0.1: Terminal, Read, Write and Etoys, each needing a large library we don't build yet.
- **Modern Sugar's home view on the XO-1 (2026-12-09, ~23:00 UTC):** attempt 20 (built from scratch in 36 min)
  starts Sugar 0.122 on .152. The first-run screen appears once, and after a restart Sugar goes straight to the home
  view with the profile kept (`workshop/reports/evidence/attempt20/`). Idle at the home view: Sugar's shell 59 MB, the Journal
  service 25 MB, 115 MB of memory still available. Next: the M2b measurements by the protocol (3 cold boots), and the
  reference activities, which the image doesn't have yet.
- **Why Sugar crashed on attempt 19 (2026-12-09, ~21:50 UTC), and the fix:** Sugar's and the window manager's
  settings definitions (GSettings schemas) were missing from the image. Buildroot deletes them and compiles only the
  ones in its staging area; my earlier fix ran too late to help. A new step in `external.mk` saves them first, and
  the build's probe now fails if any of the 17 that Sugar needs at startup is missing. Hermes builds attempt 20 from
  scratch (~40 min), then the first-run test on .152.
- **Attempt 19 passes every check (2026-12-09, 19:00 UTC):** OpenSSL now plain C; 498 files, 0 SSE, 0 3DNow!; the
  import probe passes; ssh-keygen makes an ed25519 key under emulation without SSE. Hermes has full license on .152
  (your OK) and is loading it for the first-run test: the intro, then a restart toward the home view.
- **v0.1 narrowed (your OK, 2026-12-09):** the community POC is the XO-1 and XO-4 on one SD card running modern
  Sugar with the 10 reference activities (each launches, saves to the Journal, resumes) and Wi-Fi. Desktop switching,
  DCON outdoor mode and XIOX move to v0.2 (SPEC section 10).
- **Your direction, recorded (2026-12-09):** the XO-1 is the king of our x86 platform; the XO-1 and XO-4 are the
  targets and every other model is a stretch goal. New milestone **M2c** and work package **WP-19**: an in-depth XO-1
  performance pass, every change measured on .152 and kept only if it wins. **Order (your call):** Sugar's activities
  working first, then v0.1 as a proof of concept for the OLPC community (you share it), then the performance pass. Any change
  that weakens security hardening (PIE, RELRO, stack protector) comes to you with its numbers first.
- **Your decision, recorded (2026-12-09):** one root image per model on the SD card is fine, and the XO-1 keeps 3DNow!
  where it gives real gains (XO-4 keeps NEON). SPEC section 1 and 4, WP-17 (rewritten), README and the briefing now
  say so; `check-elf.sh` lists 3DNow! but no longer fails on it. GCC emits almost none on its own, so any gain will come
  from packages with their own 3DNow! code, each enabled only after a measurement on .152.
- **Attempt 18 failed the XO-1 instruction check (2026-12-09, ~17:22 UTC), fixed for attempt 19:** OpenSSL, new in the
  image for `ssh-keygen`, came with 6518 SSE instructions, which the XO-1 can't run. Hermes caught it at the gate and
  asked before rebuilding. OpenSSL is now built as plain C (`no-asm` in `external.mk`), like GnuTLS and Python's
  BLAKE2 before it. Instruction 27: attempt 19 (a quick incremental build), then the first-run test on .152.
- **Modern Sugar draws on the XO-1 (2026-12-09):** with the missing Python libraries copied in by hand, Sugar 0.122
  showed its first-run screen (name and colour) on the XO-1, the first modern Sugar screen on this hardware.
  Two first-run fixes are queued into attempt 18 (Instruction 23):
  - The identity key is now made as ed25519, because OpenSSH 10 has no DSA.
  - Settings are saved without dconf, using GLib's keyfile backend.
- **Modern Sugar gets to the last step before the home view (2026-12-09):** on the XO-1, attempt 15's shell ran up
  to brightness setup. Its three startup blockers are now fixed in the recipes, not by hand:
  - GSettings schemas are compiled at post-build.
  - libsugarext is linked to the event-controller library: a toolkit patch for an upstream underlinking bug.
  - Brightness works without polkit: a Sugar patch writes sysfs directly. No new daemon on the 256 MB machine.

  Attempt 16 carries those fixes. Two more Python libraries were missing: dateutil, and gwebsockets, which now has
  its own recipe. Attempt 18 adds both; then come the home-view screenshot and its measurements (Instruction 22).
- **The asyncio patch works on the XO-1 (2026-12-08):** a GTK window's time to first draw went from 5.94 s to
  4.55 s (-1.39 s, -23%) and memory from 34.3 to 31.3 MB, median of 3 alternating runs on the same build
  (`workshop/reports/apps-asyncio-patch-2026-12-08.md`). The "before" side reproduces the unpatched build's 5.94 s of
  2026-12-07 exactly. What's left: importing Gtk itself, 2.4 s. Attempt 15 (with the Sugar startup fixes) is building.
- **What modern Sugar needs to start (2026-12-08):** on real hardware the 0.122 shell needs libraries our QEMU test
  never loaded. The agent found Soup 3.0 and Rsvg 2.0 (fixed in 8714d05). The architect added the other two as new
  recipes, GtkSource 3.0 (View Source, Pippy) and Xkl 1.0 (keyboard layouts). A Sugar patch makes View Help (WebKit,
  impossible without SSE2), View Source and the keyboard module load only when used. The build's import test now
  loads all 13 GI libraries the shell needs. Next: attempt 15.
- **Why the X geode driver crashes (2026-12-08, from the source):** our XO-1 kernel had `CONFIG_X86_IOPL_IOPERM`
  off, so user space can't use I/O ports, and the driver reads the CS5536 GPIO (DDC) and VSA registers with
  `in`/`out`. The first one faults, which Xorg reports as "Segmentation fault at address 0x0". Both logged crashes
  stop at such a read; the Xorg log confirms it (`xf86EnableIO: ... Function not implemented`, then the crash). Fix in `board/xo1/linux.fragment`; the agent tests it as a trial kernel (Instruction 18
  item 4). Payoff if it works: 2D acceleration (EXA) instead of fbdev, for both Sugars. fbdev stays the default
  until then.
- **The XO-1 runs the clean classic build (2026-12-08):** a new card made by hand on smarty (`docs/SDCARD-BY-HAND.md`)
  boots .152 with kernel 6.18.66, `olpc`/`avahi` in a 644 `/etc/passwd`, SSH by key. The old card is the fallback.
  `tools/xo-image-check.sh` on it: **33/33 PASS** (classic Sugar imports, the libffi closure, olpc on the system bus,
  clean dmesg; `workshop/reports/xo1-image-check-2026-12-08.md`). Modern attempt 13 builds clean and passes the import probe.
- **Why modern Sugar starts slowly (2026-12-08, desk work):** PyGObject's C module imports all of asyncio at load time
  (~1.8 s on the Geode) only to cache two names used by async GIO calls; a lazy-import patch is drafted. The Gtk
  import itself (~2.2 s) is the other big cost. `workshop/reports/apps-import-cost-2026-12-08.md`.
- **Clean classic XO-1 build from the checked-in config (2026-12-08, Hermes on smarty):** `tools/build.sh classic`,
  kernel 6.18.66 with the Pegasus fix, `olpc`/`avahi` in `/etc/passwd` at 644, check-elf strict PASS. Flash steps
  (partition 2 + the kernel on XOBOOT) are in `workshop/reports/HERMES-STATUS.md`. smarty now builds in dedicated mode
  (inference on luthic). The modern home view failed on a stale Python build (no `xml`); `tools/build.sh` now
  refuses a changed config without `FRESH=1` and probes the modern imports; attempt 13 is next.
- **Sugar's Neighborhood path works on BEETX (2026-12-07, Hermes systems on .152):** MC5 connects Sugar's account
  through Salut and Avahi (C.2). Three causes on the way, each fixed in our tree or on the card: Salut made every
  GLib critical fatal (patch), the account looked fine but Salut couldn't reach Avahi, because the card had no `olpc`
  user, and its `/etc/passwd` was mode 600, so the system bus (running as `dbus`) dropped every non-root client.
  `xo-sugar-chroot start` now repairs both on older cards; current images already create `olpc`.
- **GTK 3 runs on the XO-1 (2026-12-07, Hermes apps on .152):** two blockers fixed in our tree and proven on the
  hardware. The image had no fonts (now DejaVu). And libffi wrote `endbr32`, an instruction the Geode can't run, into
  every Python callback trampoline (`patches/global/libffi/0002-...`; still unfixed upstream, a candidate for you to
  send later). A one-line ctypes test crashes on the old tree and prints `7` on the new one, and no ELF in the image
  has `endbr32`/`nopl`/`nopw`. **But** a hello-window takes 5.9 s to first draw against classic's 1.3 s (34 MB
  against 23 MB). Apps is breaking that down now, alongside the Sugar 0.122 recipes (Instruction 9).
- **The modern stack builds for the XO-1 (2026-12-07, Hermes apps on smarty):** Python 3.14, PyGObject 3.54.5 with
  cairo, pycairo 1.29.0 and GTK 3.24.51 import and run under QEMU on a CPU without SSE (`-cpu pentium2`); no OpenGL
  library in the image; the X server built without GLX. Seven build stops on the way, each fixed in our tree: memory
  (Buildroot's job limit, which never reached ninja), PyGObject's cairo half, the X server reading `gl-none` as real
  OpenGL, smarty's C23 compiler against Python 2.7, and CPython's SSE-only BLAKE2 code. Next: the XO-1 itself
  (a small GTK 3 window against GTK 2, from the `modern` tree on .152's drive).
- **Telepathy on the XO-1 (2026-12-07, Hermes systems):** Mission Control runs on .152; Salut's crash loop was GLib
  2.86 turning a harmless "source already removed" into a fatal critical. Fixed in the recipe; C.2 re-test next.
- **The docs follow the new direction (2026-12-07):** README, SPEC (sections 1, 3, 8, 9, 10, 12), BUILDING,
  CONTRIBUTING and the docs index now say: one build for every XO with the XO-1 as the design target, then Sugar
  compatibility, then performance; modern Sugar first, classic frozen, the EFL shell parked; no OpenGL anywhere. No
  public announcement until the modern track is further along.
- **Modern track, first results (2026-12-06/07):** GTK 3.24 runs without OpenGL (`gl-none`, `GDK_GL=disable`); the
  Python 3 / PyGObject-with-cairo / GTK3 stack cross-builds for the XO-1 on smarty (after the GnuTLS SSE fix and
  patch 0002's pycairo half). Both Sugars share .152's one USB drive as two trees (`XO_SUGAR_TREE`). The other
  XO-1s are locked; OLPC's unlock firmware is behind a wiki password (the owner is asking OLPC's admins).
- **Sugar on the XO-1's own screen (2026-12-06, owner's photo):** the physical panel shows Sugar's first-run colour
  page (`workshop/reports/sugar-first-run-xo1-photo-2026-12-06.jpg`). This settles Hermes's open question about panel
  scan-out: X on fbdev reaches the panel through the DCON. The photo is now the README picture.
- **Pegasus fix verified on the XO-1 (2026-12-06, Hermes `4769fd7`):** 6.18.60, 6.18.66+fix and 7.3.4+fix all boot with the
  Pegasus dongle working, 0 receive errors. **Linux 7.3.4 now fully works on the XO-1** (network and touchpad). Ready for
  you: send the fix upstream (I'll prepare the mail), and approve moving the release kernel to 6.18.66.
- **Two agents (2026-12-06):** a second Hermes for applications (both run on the Pi 5, each with its own model on a Strix Halo;
  building side by side in separate folders), now on the modern Sugar track, running Sugar on the
  XO-1 from a USB drive in a chroot (`xo-sugar-chroot`), the card untouched. A lock on the XO-1 (`xo-lock`) keeps it
  from colliding with the systems agent's kernel reboots. Tested end to end in QEMU with a virtual USB drive:
  `workshop/reports/sugar-chroot-qemu-xo1-2026-12-06.png`. Manual and briefing: `workshop/HERMES-APPS-START.md`.
- **XO-1 Ethernet bug: proven and fixed (2026-12-06).** Hermes's two-dongle run (Apple adapter for access, Pegasus under
  test) showed it exactly: the unpatched 6.18.66 drops every Pegasus frame, the test patch logged "length field 68 +
  offset 2 > received 68", and with that the network works. The chip's length counts its own 2-byte header; a recent
  upstream check (`efee699f6de0`, also in 6.18.63+) adds it again. The one-line fix is in
  `patches/linux-xo1/0001-...pegasus...patch` in upstream format and builds on 6.18.66. Not fixed upstream yet. Next:
  Hermes verifies the fix on the XO-1 (WP-11), then **you send it to netdev** (I'll prepare the mail; you add your
  Signed-off-by), and the release kernel can move to 6.18.66.
- **Why Linux 7.x has no network on the XO-1 (2026-12-05, likely):** Hermes's re-trial captured k73's own
  diagnostics: the USB Ethernet adapter comes up but receives nothing. A receive-length check added to its driver
  (pegasus) in 7.3.y, and **backported to 6.18.63**, probably drops every frame from our adapter's chip (ADM8513).
  So it isn't really "7.x": our next routine LTS update would have broken the XO-1's Ethernet too. A test patch and a
  control kernel are ready for one more A/B run (WP-11 "Next run"); if confirmed, we fix it for all kernels and
  you can send the fix upstream.
- **Hermes on 2026-12-05:** k73 rebuilt with the touchpad patch (touchpad works on 7.3); Sugar starts in QEMU on the
  Pi too (`workshop/reports/sugar-qemu-xo1-pi.png`), after Hermes found and fixed a stale gnome-python build. That package
  now fails loudly instead of building without its GConf binding.
- **Hermes's first unattended kernel A/B run on the XO-1 (2026-11-15, `workshop/reports/kernel-ab-xo1-20261115T2202Z.md`):**
  k618d BOOTED with a full smoke pass; k73 (Linux 7.3.4) reached userspace but never answered SSH, and the guard
  brought the XO-1 back on k618d by itself. So the firmware's one-shot flag and the guard work on real hardware.
  Why k73 has no network is unknown: trial boots now save their own diagnostics to the card (2026-12-05), so the
  next run will say. That k73 also predates the touchpad patch.
- **New Hermes briefing (2026-12-05):** `workshop/HERMES-START.md` section 5, for a fresh chat.
- **Sugar 0.96 starts on our XO-1 stack (2026-11-15, in QEMU):** `workshop/reports/sugar-qemu-xo1-2026-11-15.png` is its
  first-run colour page at the XO-1's 1200x900. Getting there took the first real *run* of the stack (it had only been
  built before), and it found nine things a hardware M2 would have tripped over one by one: no window manager
  (metacity, now packaged), no `sugar/__init__.py` (sugar-base, a missing Sugar module), four missing Python 2
  modules, no SVG loader (every Sugar icon is an SVG), no scalable fonts (the shell crashed on text sizes), a
  metacity key removed from current GNOME schemas, and a build-host bug that only passed on the Pi by luck. All fixed
  and pushed. `scripts/qemu-sugar-xo1.sh` repeats the test on any build (Hermes can run it on the Pi).
  The tenth find mattered most: the Journal's search library (Xapian) was built with SSE, which the XO-1's
  processor doesn't have, so the Journal would have crashed on the real machine. Fixed; the whole XO-1 image now
  passes the no-SSE check (426 files).
- **XO-1 "came back on the old kernel" explained (2026-11-14, from the source, needs one look to confirm):** that boot
  used an old `olpc.fth` *and* an old kernel while Linux mounted the card, so the firmware almost certainly loaded
  them from **another device**, most likely the Nov-10/11 boot stick left in a USB port (it has exactly that command
  line and kernel, and it points root at the card). **When you're next at the XO-1: is the USB stick plugged in?**
  Pull it and reboot. Hermes can confirm it without you: the firmware records what it booted in
  `/proc/device-tree/chosen/bootpath` (WP-11 step 0). `xo-kernel` now shows that path and refuses to switch kernels
  when it names a USB or NAND device; `kernel-ab.sh` stops early on it too (52 switcher checks pass).
- **XO-4 restart and power-off (2026-11-14):** mainline has no restart method for the XO-4's chip and its power-off
  can't work. Two kernel patches (`patches/linux-xo4/`) fix both the way the firmware does it: the EC power-cycle
  command, plus a watchdog reset as the fallback so `panic=10` reboots work too. Compile-tested, in the release
  build from now on; untested on hardware.
- **XO-1 touchpad on Linux 7.x (2026-11-14):** 7.3 removed the HGPK touchpad driver; we now carry it
  (`patches/linux-xo1-7/`, ported to 7.3's psmouse changes). `k73` rebuilt with it: links cleanly, no config
  options lost against 6.18 anymore.
- **XO-4 blocker found (2026-11-14), from the Open Firmware source:** the firmware loads only the range the zImage
  header declares, so our appended device tree was never loaded; the kernel fell back to the firmware's tree, matched
  no machine and stopped silently. Fixed with `scripts/zimage-dtb-fix.py`, now applied by every build path and checked
  by `check-bootmedia.py`. The XO-4's next boot (attempt 3) should show kernel text.
- **Unattended kernel trials (WP-11, 2026-11-14):** Linux arms the firmware's own one-shot alternate-boot flag
  (CMOS byte 0x82, confirmed in the Open Firmware source), so a test kernel boots once and the next boot is back
  on the normal kernel, even if the test kernel panics (XO-1: auto-reboot) or boots unreachable (guard reboots
  after 15 min). Only a hard hang needs a power cycle, no keys. Tested: 43 switcher checks under sh and the XO's
  BusyBox, the full harness against a simulated XO (good, panicking, hung and missing kernels). XO-1 kernel gains
  /dev/port. Hermes can roll it out over SSH, without a card swap (WP-11 steps 1-6).
- **Kernel A/B track (WP-11, 2026-11-13):** several kernels per card, switched without touching the card. The O key
  boots the safe release kernel; `xo-kernel` switches on the XO; `scripts/build-alt-kernel.sh` builds any kernel
  source for either board; `tools/kernel-ab.sh` reboots through them and writes a comparison report. Tested: the
  switcher (23 checks, also under the XO's BusyBox), the harness against a simulated XO including a kernel that
  never boots, and a real Linux 7.3.4 build for the XO-1.
- **2026-11-13: the whole Sugar stack builds for the XO-1** (Hermes, `SUGAR-XO1-EXIT=0`; about 20 fixes, commits
  `f6ca468`..`a040cb6`, reviewed). The XO-4 kernel for attempt 2 is on the card (sha256-verified).
  Corrected in review: the XO-1 console goes to **both** `ttyS0` (internal UART) and `ttyUSB0` (our null-modem cable;
  Hermes had replaced it with ttyS0 only); WP-HW4's kernel path is `/boot/boot/zimage.xo4` on the XO-1, sent with an
  SSH pipe (Dropbear has no scp). New rules 8 (identity check in every remote write: the ".118 ghost" was the Pi
  itself) and 9 (SSH keys go in `\sshkeys.pub`; `authorized_keys` is rebuilt at boot). Still to confirm: PyGTK built
  with its GIO types (`grep 'PyImport_ImportModule("gio")'` in the built `gdk.c`).
- **M1 on the XO-1 CLOSED (2026-11-12):** the d3e953f card boots from the slot, syncs network time on its own,
  and survives `reboot`. Next: XO-4 first boot (WP-HW4, the same card; needs the null-modem cable), and Hermes's
  Sugar build (WP-07 step 4) on the kept XO-1 build directory.
- **XO-4 prepared for its first boot (WP-HW4, 2026-11-12):** device tree now reserves a crash-log RAM area
  (ramoops) and **disables the internal eMMC** (rule 1, after the XO-1 NAND incident; `check-parity.sh` enforces
  it); no MTD drivers in the XO-4 kernel. DTB compiles; kconfig clean. Known gap: mainline has no restart handler
  for the XO-4, so `reboot` will likely halt; fix after first boot (EC power-cycle command). Needs the null-modem cable.
- **WP-07 step 4 (Sugar on the targets) started by Hermes, 2026-11-11.** Two fixes so far: `librsvg-legacy` for
  libxml2 2.15 (Hermes's patch, verified), and the Python 2 header check (`olpc-python2.mk`), confirmed by a local
  XO-1 build of `python2-pygobject`: headers found, 32-bit `_gobject.so`/`_glib.so` installed. Known noise, harmless:
  Python 2's `lib2to3` grammar files fail to pre-build (2to3 only), and pygobject's code generator skips one GIO call.
- **2026-11-11, XO-1 didn't come back from `reboot`:** our kernel lacked `CONFIG_X86_REBOOTFIXUPS` (the CS5536 warm
  reset; the stock kernel has it), so reboot stalls. Fixed. A full comparison against the stock XO-1 kernel config
  found nothing else urgent (timer/preemption choices are M6 tuning). `build-both.sh` gained `KEEP_BUILD=1` so the
  Sugar build (WP-07 step 4) can follow incrementally. Owner recovery: hold the power button ~5 s, then power on.
- **2026-11-11, Hermes WP-HW3 round 3: M1 accepted** (8 GB card, SD slot, key-only SSH, DCON released the
  firmware-frozen display, no NAND driver). DNS gap fixed in the image: `/etc/resolv.conf` now points at
  NetworkManager's file, and a dispatcher hook makes chrony re-resolve when the network comes up.
  The XO-1 now boots from SD by default (owner's firmware setting).
- **2026-11-11:** M1 done on the XO-1 (`workshop/history/HW-REPORT-2026-11-11-m1.md`): booted from the SD slot, Ethernet,
  key-only SSH, display driver. NAND incident (our `cafe_nand` wrote a stray bad-block table) checked and closed:
  the firmware and the stock OS still use the original tables. Fixes: no internal-flash driver in the XO-1 kernel;
  chrony time sync on both XOs (the XO-1 booted in 2013), cross-built and checked for SSE. Next: Hermes rebuilds
  from `main`, rewrites the card, runs the M1 checks over SSH; then the XO-4's first boot.
- **M1 on the XO-1 (2026-11-11): booted from the SD slot**, all services up (dbus, network, Xorg, NetworkManager,
  crond, sshd). Owner at the keyboard. **Incident:** 8191 "Bad eraseblock" warnings at boot came from `cafe_nand`,
  the internal-NAND driver we had built as a module: it couldn't read the stock bad-block table, rescanned, and is
  allowed to *write* a new table to the NAND. Whether it wrote is being checked (`dmesg`: "Bad block table written"
  vs "No space left to write bad block table"). Fixed: MTD is now off in the XO-1 kernel and `check-parity.sh`
  refuses `MTD_NAND_CAFE`. On cards already written: `echo "blacklist cafe_nand" > /etc/modprobe.d/no-nand.conf`.
- **Owner decisions (2026-11-11):** `docs/SPEC.md` is the one spec; the lifecycle plan moved into it as section 12
  (the Docs page is now a readable copy). **v1's date is TBD**: the release train runs regardless and v1 rides
  whichever release is ready. Dev/release image switch: explained, owner to decide.
- **Second-pass review (2026-11-10), details in `workshop/history/HW-REPORT-2026-11-10.md`:** the Open Firmware source
  confirms the 8.3-names finding, but shows the "XO-1 can't read its SD slot" conclusion was **not** established:
  the firmware miscounted clusters on our old FAT16 boot partition and parsed it as FAT32. The corrected card will
  probably boot straight from the slot; WP-HW3 now tests **slot first, stick as fallback**. Also fixed before the
  first boot: `olpc_dcon` now loads on the XO-1 and releases a firmware-frozen screen; key-only SSH via
  `\sshkeys.pub` on the boot partition (there was no way to log in remotely); USB keyboards/mice enabled;
  `check-kconfig.sh` now fails properly. Verified: both kernels' configs clean, XO-1 kernel and the DCON module
  for both boards compile, both media images pass `check-bootmedia.py`.
- **M0 on the XO-1 done (2026-11-10, `workshop/history/HW-REPORT-2026-11-10.md`):** `olpc.fth` works on the real XO-1. Two
  firmware limits found and fixed: it can't read cards in its own SD slot (Linux can), and it can't read FAT long
  file names. The XO-1 now starts from a **USB boot stick** (`ok boot u:\boot\olpc.fth`) built by `mk-sdimage.sh`,
  with Linux on the card in the slot. Boot partition forced FAT32; kernels renamed `bzimage.xo1` / `zimage.xo4`.
  New `scripts/check-bootmedia.py` verifies cards, sticks and images. Next: **WP-HW3** (rebuild from scratch,
  write stick + card, first Linux boot on the XO-1).
- **M0 on the XO-1, first finding (2026-11-10):** the card's boot partition was FAT16 labelled as FAT32; the XO-1
  firmware read garbage. Fixed (`genimage-sd.cfg` forces FAT32; verified with Buildroot's genimage + mtools).
  Needs only `scripts/mk-sdimage.sh` and a card rewrite, or the one-line `sfdisk` relabel (docs/M0-BOOT-TEST.md).
- **Spec doc + lifecycle plan (2026-11-09):** https://claude.ai/artifact/7VENcXpnytitAJGak8S1Ps (as-built spec plus a
  draft lifecycle: 3-month patch drops, a month-12 feature drop, a new base release every 24 months aligned
  with Buildroot LTS (owner decision 2026-11-09), A/B updates, signing, end of life). For review tonight.
  - **Correction:** Buildroot 2026.02 is **not** an LTS release and is already out of support (LTS = `YYYY.02` of odd
    years, 3 years each; 2025.02 to March 2028, next 2027.02). Fine for development; the first release rebases onto
    2027.02 LTS. SPEC fixed. Also fixed: olpc.fth header (XO-1 needs a manual boot), WP-07 title, lost WP-08 heading.
- **WP-HW2 written, modules in (2026-11-09): XO-1 Wi-Fi soft-MAC for WPA3/PMF.** The XO-1 kernel now builds
  `mac80211`, `libertas_tf` and `libertas_tf_usb` as modules, and the image ships `lbtf_usb.bin`. A blacklist in
  `/etc/modprobe.d/olpc-wifi.conf` keeps the experimental driver from loading by itself, so default behaviour
  is unchanged. The swap is `modprobe -r usb8xxx libertas; modprobe libertas_tf_usb`; a reboot reverts.
  Verified: kconfig clean on both boards; XO-1 kernel + all four Wi-Fi modules and XO-4 zImage + DTB + mwifiex
  modules cross-compile; resident XO-1 kernel unchanged
  (mac80211's CCM/GCM are modules). The Geode AES engine outranks the software AES, so CCMP should use it.
  - **Found on the way, a latent boot bug on both XOs:** the Wi-Fi drivers were built in, but their firmware is
    on the SD root fs and the kernel has no fallback loader. A built-in driver can ask for the firmware before
    the root fs is mounted and leave Wi-Fi dead until reboot. Both are modules now (`libertas`/`usb8xxx` on the
    XO-1, `mwifiex` on the XO-4); udev loads them after the root fs is up.
  - **Firmware reverse engineering is pinned** as PARKED-01 at the end of WORKPACKAGES.md, revisited after WP-HW2.
  - Hermes's 10:57Z SD image (BUILD-REPORT-2026-11-09, PASS) predates this. **Use it for M0/M1 now** (boot, wired
    Ethernet): don't wait. The rebuild for WP-HW2 (`build-both.sh` again: new kernel modules + `lbtf_usb.bin`) can
    run while the card is tested.
- **Audit of our kernels against the real XOs (2026-11-09) found three boot-breakers before any hardware boot:**
  1. **XO-4: no fixed-regulator driver.** The DTS powers the SD slot, Wi-Fi and USB through fixed regulators; without
     the driver the SD controller waits forever, so the root fs on the card never appears (boot hangs at rootwait).
  2. **XO-4: no keyboard or touchpad driver** (the stock board config enables none). The real XO-4 has an AT keyboard
     and a **Sentelic** touchpad behind the security processor. Added atkbd + psmouse with Sentelic support.
  3. **XO-1's USB-Ethernet adapter (SMC2208) needs `pegasus`**, which we didn't build. Added, plus three other
     common cheap-adapter drivers, for both XOs.
  Also: GPIO keys (lid/tablet switches), the storage LED, and the XO-4 DTS now uses the **real values** from the recon
  (framebuffer 0x7fc00000 from the firmware source, tablet switch gpio 130, DCON irq 126, USB port power gpio 148).
  **Verified:** both kernels cross-compile with the fixes (6.18); the compiled XO-4 DTB has the framebuffer at
  0x7fc00000, tablet switch on gpio 130 and the always-on USB power regulator.
  **For Hermes before the first hardware boot:** the 05:21 SD image predates these fixes. Rebuild the kernels first:
  `make O=output/xo1 linux-reconfigure` and `make O=output/xo4 linux-reconfigure`, then `scripts/build-both.sh`
  (regenerates both images and the SD image), then write the card.
- **WP-07 step 2 PASS (Hermes, 2026-11-09):** Python 2.7, GTK2 and GConf build on both boards after two architect fixes
  (cairo needs libpng for its SVG surface; GCC 14 leniency for the recipes revived from Buildroot 2021). check-elf PASS,
  QEMU 9/9 on both, Python 2 smoke tests identical on both. Roots: 106 MB (XO-1), 81 MB (XO-4). New SD image 05:21 UTC.
- **WP-HW1 PASS (Hermes):** recon of both real XOs is in `workshop/recon/2026-11-09/`; serial link to the XO-1 works.
  XO-4 has security off (`ww`), XO-1 has a developer key: both can boot our SD card.
- **XIOX front-end engine works end to end in secure mode (2026-11-08, XIOX repo `frontends/common/`).**
  Python 2.7/3 library: SSH control + tunnel (Dropbear-compatible), nxproxy, DevTools, tuning, embedding the
  remote page into the activity's page area. Tested through a real SSH server with the restricted key:
  page shown, navigation and mono mode work, cleanup is complete, and attacks with the key fail. 3/3, three
  runs in a row. **Security fixes along the way:** a client could have run any program on the render host
  (`--chromium`) or smuggled Chromium flags in as a URL; both closed and tested. **Installer note:** new
  render accounts must be unlocked with password field `*`, or sshd refuses key logins.
- **XIOX render host works end to end (2026-11-08, in the XIOX repo).** `xiox-render` launches nxagent + Chromium
  sized to the page area and prints the session JSON. A test playing the front end connects nxproxy to a 16-bit
  screen and **checks the page's pixels on the client side, through NX**: 3/3 pass. Lessons are recorded in
  XIOX `renderer/README.md`.
- The Journal conformance suite also **compiles under Python 2.7.18**, so it runs as-is on our 0.96 build.
- **WP-12 part 2: Journal conformance suite** (`tools/conformance/`, 2026-11-08). 19 checks of the datastore D-Bus
  interface, on-disk layout v6 included. **19/19 pass against a real Sugar 0.122 datastore** run in this container,
  and it fails cleanly with no datastore (exit 1). The same file runs under Python 2 for our 0.96 build on the XOs.
- **WP-07 step 3: recipes for the whole Sugar 0.96.3 stack (2026-11-08).** 20 packages, from PyCairo and PyGObject
  to the Sugar shell, resolve together in Buildroot 2026.02.3. Every source was downloaded and checksummed.
  Decisions recorded in SPEC section 3: C librsvg 2.40 instead of the Rust one (speed on the Geode; trusted
  SVGs only), no GTK3 for now (Buildroot's needs Rust + GL), sugar-artwork patched so three missing build tools
  are optional. **Next: Hermes builds it for real (WP-07 step 4).**
- **XIOX split finished (2026-11-08):** XIOX lives in https://github.com/coreyfro/xiox. xweetx dropped
  `renderer/`, and SPEC section 11 and WP-15 are now pointers. They can be merged back into one project later.
- **XO-4 QEMU boot test: PASS** (`scripts/qemu-test-xo4.sh`, 2026-11-08): real XO-4 root filesystem on QEMU `virt`,
  Cortex-A15 (superset of the PJ4B: ARMv7, NEON, VFPv3), 2 GB, 2 cores. 9/9 services OK, no illegal instructions,
  no ENOSYS, iwd not started, LABEL mounts fail only for lack of SD partitions. Test-only kernel = real XO-4 config
  + `board/xo4/qemu-test.fragment` (virt board, PL011 serial, virtio). Both images now pass a userspace boot test.
- **First Hermes build on the Pi 5 (2026-11-08): PASS** (`workshop/history/BUILD-REPORT-2026-11-07.md`, reviewed by the architect).
  Fresh build: XO-1 1 h 29 m, XO-4 1 h 29 m, SD image OK. QEMU test PASS: 9/9 services, no illegal instructions,
  no ENOSYS. **All four QEMU-found fixes are now verified in a real build** (zram swap checked inside the guest).
  * Review note: the kernel lines missing from the serial capture are from `loglevel=6` hiding INFO messages,
    not QEMU buffering. Cosmetic either way.
  * Hermes fixed my `qemu-test-xo1.sh` bug (relative compiler path; kconfig runs from the build dir).
- **XO-4 image built** (2026-11-07 19:53 UTC): `zImage.mmp3-olpc-xo-4` 6.7 MB (6.18.60 with our device tree
  appended), `rootfs.ext4` 1.5 GB, SD8787 Wi-Fi firmware, `olpc_dcon.ko`. Not booted on hardware yet.
  * Binary scan: all 234 ELF files are ARMv7 (230 with VFPv3, 4 with no FP). Nothing targets a newer CPU than the PJ4B.
- **Combined SD image built:** `olpc-modern-sd.img` (3.6 GB), MBR disk ID `0x4f4c5043`, all partitions 4 MiB-aligned:
  p1 FAT32 `\boot\{olpc.fth,bzimage.xo1,zimage.xo4}` · p2 `xo1-root` · p3 `xo4-root` · p4 `xo-home`.
  `mk-sdimage.sh` needed three fixes: genimage's `/home` mountpoint dir, Buildroot host tools on PATH,
  and boot files one level too deep.
  * **Still to do before a hardware test:** rebuild the XO-1 image (3 of the 4 QEMU-found fixes land then)
    and an XO-4 QEMU boot test.
- **XO-4 build fixes (babysitter, 2026-11-07):**
  - GLib failed (`Dependency "mount" not found`): adding util-linux `mount` enabled libmount after util-linux had
    already been built. Fixed with `util-linux-dirclean libglib2-dirclean`.
  - Kernel device tree failed (`mmp3.dtsi: No such file or directory`): Buildroot copies a custom `.dts` to the
    top-level `arch/arm/boot/dts/`, but MMP3 lives in `marvell/` since Linux 6.5. Now included as
    `<arm/marvell/mmp3.dtsi>` (via the kernel's include-prefixes, so it works wherever the file is copied).
- **XO-1 image boot-tested in QEMU** (`scripts/qemu-test-xo1.sh`): real root filesystem, test-only kernel,
  SSE-less `pentium2` CPU, 256 MB. **Found and fixed 4 bugs that would have hit the real XO-1:**
  1. **udev failed with ENOSYS:** the lean (allnoconfig) kernel dropped the 32-bit-time syscalls,
     which musl still uses. Fixed with `CONFIG_COMPAT_32BIT_TIME=y` and verified in QEMU (0 errors).
  2. **zram swap never started:** BusyBox `swapon` has no `-p`. The script now falls back.
  3. **`/boot` and `/home` would not mount:** BusyBox `mount` can't resolve `LABEL=`. Now uses util-linux `mount`.
  4. **iwd and NetworkManager both started** and would fight over the Wi-Fi. iwd is no longer started at boot.
  * After fix 1: every service starts (udev, D-Bus, NetworkManager, Xorg, dropbear) with no illegal
    instructions on an SSE-less CPU. Fixes 2-4 take effect at the next image build.
  * Note: QEMU's `pentium` model lacks CMOV, which the real Geode LX has (kernel `X86_CMOV` includes
    `MGEODE_LX`). Use `pentium2`, as the script does.
- **XO-1 image built** (2026-11-07 15:24 UTC): `bzImage` 5.2 MB (6.18.60, lean config), `rootfs.ext4` 1.5 GB,
  Libertas Wi-Fi firmware, `olpc_dcon.ko`. Base system only, no Sugar yet. Not booted on hardware yet.
  - **No-SSE check passed:** all 236 ELF files were disassembled. The only SSE code is in libgcc's
    `_Float16`/`bfloat16` helpers, and no binary on the image imports them. So nothing on the XO-1 image
    should hit an illegal instruction on the SSE-less Geode.
- **Python 2.7.18 (host) builds and runs** with GCC 13 (`hashlib` md5 and `zlib` OK). GTK2 2.24.33 and GConf 3.2.6
  recipes revived and resolving in Buildroot 2026.02 (renamed or rewired around three 2026 legacy markers).
- **Raspberry Pi 5 side of the robot client** (`tools/pi5/`, untested, no Pi here):
  - `setup-hotspot.sh`: XO-1-compatible hotspot (2.4 GHz, WPA2-CCMP, PMF off, power save off).
  - `setup-x2go-kiosk.sh`: a `robot` account, X2Go server and a 1200x900 Chromium kiosk on the
    CoderBot UI. Logins are key-only (`add-xo-key.sh`).
  - All packages confirmed in Debian 12 and 13 (Raspberry Pi OS base). The same versions are the
    targets for the XO side (WP-09): nx-libs 3.5.99.27, python-x2go 0.6.1.4, pyhoca-cli 0.6.1.3.
- **WP-04 serial broker ready for the null-modem cable** (`tools/xo_serial_broker.py` + `xo_serial_client.py`):
  - At the firmware prompt every word is checked against an allowlist, so flashing, security and
    memory-poke words can't get through even inside an expression; the M0 test commands are allowed.
  - At a Linux shell it blocks writes to the internal eMMC/NAND and firmware updates (best effort).
  - Timestamped log of everything, including refusals. Survives the cable being unplugged and replugged.
  - 9 tests (policy + end-to-end on a fake serial port) pass, plus a daemon/socket end-to-end run.
  - To start it tomorrow: `tools/xo_serial_broker.py --port /dev/ttyUSB0 --log-dir serial-logs`
- **Project pushed to GitHub:** https://github.com/coreyfro/xweetx (branch `main`). Every commit from
  now on gets pushed there.
- **WP-05 DCON driver ported to 6.18** (`package/olpc-dcon/`), for both XOs:
  - backlight `dcon-bl` (0-15, 0 = off), `monochrome` sunlight mode, DCON `sleep` via the EC;
  - same sysfs paths as the old driver (`/sys/devices/platform/dcon/...`), so OLPC tools keep working;
  - `freeze` is experimental and off by default (`enable_freeze=1`);
  - compiles cleanly for both XOs with extra warnings on, and every kernel symbol it uses
    is exported by 6.18. **Not tried on hardware yet.**
  - Added to the shared package list.
- **WP-12 activity interface spec v0.1** (`docs/ACTIVITY-INTERFACE.md`), extracted from the
  Sugar 0.94 and 0.122 sources. Findings:
  - 0.122 is a strict superset of 0.94, so one core can serve old and new activities.
  - The Journal on-disk format (layout v6) is unchanged, so a shared `/home` works across versions.
  - **New blocker found:** upstream Sugar 0.94 uses NetworkManager 0.8's API, which was removed in 2011.
    Its Wi-Fi code must be backported from Sugar 0.96 or later. Added to WP-07.
  - Two dead dependencies for 0.94: **hippo-canvas** and **python-wnck**. Both have to be packaged from
    old sources.

## In progress
- **Hermes, Instruction 43: the deep queue** (2026-12-13), in three lanes that run side by side; stuck items are
  marked and skipped:
  - **XO:** close out Wi-Fi with the home-network join; the audit of what stock runs that v0.1 doesn't; Journal
    round trips for all six activities; launch-cost and boot-phase profiles; the geode driver's acceleration.
  - **Builds on smarty:** a v0.2 preview (fixes found this week), then a speech voice for Memorize; Terminal, Read,
    Write and the Chat collaboration stack; the XO-4 build; an `-Os` size test; the Rust pilot; Etoys.
  - **Desk:** draft fixes for Sugar's ad-hoc network and password-dialog bugs; XO-4 groundwork; the cost of the
    hardening defaults; activity conformance tests; XIOX's renderer launcher in a container; upstream patch drafts.

## Queued
- **For you, when they're ready:** write the v0.2 preview to a card; the XO-4 serial cable for its first boot.
- **After v0.1 (pinned by you):** the draw benchmark (PARKED-00), the Apple IIe emulator (PARKED-00b), then the XO-1
  performance pass (WP-19), which the profiles above feed.
