# Owner to-do

What only you can do, most important first. Claude keeps it current. Older version:
[`history/OWNER-TODO-2026-12-27.md`](history/OWNER-TODO-2026-12-27.md).

## Now

**This weekend: v0.1.1.** Not before Japanese and Arabic have been seen on a real XO-1 (K91, or you in step 4). Order: (1) look at a fresh card, below; (2) tell Claude "looks good"; (3) publish with Claude, click by click. The file swap
for v0.1 fits in the same half hour. The plan for v0.2.0: [`PLAN-v0.2.md`](PLAN-v0.2.md).

**New source file for the published v0.1 page: back to you.** Hermes's machine has no GitHub login that can edit releases. Your download is checked.

1. `sha256sum ~/Downloads/SHA256SUMS` must begin with `516a198b` (not there? `scp NAME@192.168.3.142:Build/Apps/buildroot/output/release-v0.1-upload-2/SHA256SUMS ~/Downloads/`, your
   name on smarty in place of NAME).
2. On <https://github.com/coreyfro/xweetx/releases/tag/v0.1>: the pencil (Edit). In the list of files, remove `xweetx-v0.1-source.tar` and `SHA256SUMS`, only these two.
3. Drag the two new files from Downloads into the box. Wait until both are through (2 GB), then **Update release**.
4. Tell Claude "swapped". Claude checks the page.

**One minute at the XO-4, with your ears.** The XO-4's own microphone hears its speaker since 01-01 (and nothing when the speaker is muted). Your ears are the last proof.
In Terminal: `espeak-ng -w /tmp/h.wav "hello from the XO 4"` and then `aplay /tmp/h.wav`. Tell Claude: heard it, or not.

**v0.1.1 is ready for your look (O24, about 20 minutes).** The update has passed on the real .152. The last check by machine passed on 01-01 (fresh start in
Spanish, and the update from v0.1, both on virtual XOs). The freshly written card has not been in a real XO yet: that is what you check.

1. Get the image from smarty (on your laptop, with your name on smarty in place of NAME):
   `scp NAME@192.168.3.142:Build/Apps/buildroot/output/release-v0.1.1/release-v0.1.1-upload-2/xweetx-v0.1.1-xo1-sd.img.xz ~/Downloads/`
2. Write it with balenaEtcher to a **spare** card of 4 GB or more. Not .152's own card.
3. Put it in an XO-1 and switch on. The first start takes a minute or two. Name, colours, Home.
4. My Settings, Language: **Japanese** first, restart when it asks, then **Arabic** the same way. Is Home in that language? No empty boxes in place of letters? Open Write
   and one more, type a few words. A photo of each Home is welcome.
5. Sound, in Terminal: `espeak-ng -w /tmp/hello.wav "hello" && aplay /tmp/hello.wav`
6. My Settings again: open Date & Time and Keyboard, back to English, then Shutdown from the menu.
7. Tell Claude "looks good" or what was odd. Then come the publishing steps, click by click, with the "whoops" for Sugar Labs and Facebook.

Used .152 for this? Put its own card back afterwards.

**XO-4 sound under the original system (your idea, about 10 minutes).** At the XO-4, our stick is in:

1. Shut down from Sugar's menu. Pull our USB stick. Switch on: the original starts.
2. **Your own test:** open Record, record yourself for a moment, play it back. Do you hear yourself?
3. When Home is up, plug our stick back in. Open Terminal, type `su` and Enter.
4. `python /run/media/*/XOBOOT/original-sound.py` (a tone for eight seconds, numbers on the screen)
5. Shut down from the menu, **leave the stick in**, switch on: our system starts again and Hermes fetches the numbers.
6. Tell Claude: did you hear yourself? Did you hear the tone?

**A second null-modem cable** (USB to serial) would help: today's is on the XO-4, so Hermes cannot restart the XO-1 when its network is gone.

## luthic joins (the owner, 01-01)

1. Clean the fans. Then ten minutes of heat measured while the model works (Claude gave the command). Before: 95 °C at 36 W.
2. Tell Claude the result and which Linux it runs. Then Claude writes the setup: first a place for virtual XOs, in a closed room of its own; agents get
   no login on the laptop itself. Until that is done, the old rule stands: agents never touch luthic.

## One word from you

- **Do you have an Arduino Mega?** The Butiá robot board is built around one.
- **Is .118 back from its trip?** Switch it on, on the same Wi-Fi as .152, and Hermes tests sharing between two real XOs (K30).

## The XO-4: ten minutes with your fingers (K58)

Hermes is finding out everything else by itself. When you are home, on the XO-4, in Terminal:

1. `su`, password `olpc`
2. `xo4-hands`
3. Do what it says. Enter starts a step, `s` skips it, `q` ends.
4. Tell Claude "hands done".

**Later, with the next card (N88):** one card for both XOs, with sound and a `reboot` that restarts. Claude tells you its name. Your USB stick stays as it is until then.

When the null modem isn't needed there any more, it goes back to .152 (for D112).

## To send, one at a time (agents never send)

Overview: [`../patches/upstream-drafts/README.md`](../patches/upstream-drafts/README.md). In plain words what each one repairs: [`EXPLAINED.md`](../patches/upstream-drafts/EXPLAINED.md).

1. **Linux, USB Ethernet:** one line, proven on your XO-1. Read it, then say "let's send the first one" and Claude walks you through it.
2. **Sugar, number 1:** three lines, on GitHub with the pencil.
3. **QEMU:** the bug report, after v0.1.1 (O26): `patches/upstream-drafts/other/qemu-bug-note-x87-store-across-pages.md`.

The rest waits for a test each; Claude tells you when.

## Small housekeeping

- Mark .152's card with tape, so the two SD cards can't be mixed up again.
- GitHub's support has the request to remove the old commits (sent 12-31). When they answer: tell Claude, who checks it; only then delete the `xweetx-old-history…` files on agent.

## Someday

- Which Raspberry Pi OS and CoderBot version should the robots run? (Decided: one robot and one XO per kid.)
- Compiled Sugar on a real XO (O7): one card to write. Not needed for v0.2.
