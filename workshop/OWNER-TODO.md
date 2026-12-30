# Owner to-do

What only you can do, most important first. Claude keeps it current. Older version:
[`history/OWNER-TODO-2026-12-27.md`](history/OWNER-TODO-2026-12-27.md).

## Now

**v0.1.1 is ready for your look (O24, about 20 minutes).** The update has passed on the real .152. The freshly written card has not been in a real XO yet: that is what
you check.

1. Get the image from smarty (on your laptop, with your name on smarty in place of NAME):
   `scp NAME@192.168.3.142:Build/Apps/buildroot/output/release-v0.1.1-upload/xweetx-v0.1.1-xo1-sd.img.xz ~/Downloads/`
2. Write it with balenaEtcher to a **spare** card of 4 GB or more. Not .152's own card.
3. Put it in an XO-1 and switch on. The first start takes a minute or two. Name, colours, Home.
4. My Settings, Language: choose one, restart when it asks. Is Home in that language? Open Write and one more, type a few words.
5. Sound, in Terminal: `espeak-ng -w /tmp/hello.wav "hello" && aplay /tmp/hello.wav`
6. My Settings again: open Date & Time and Keyboard, back to English, then Shutdown from the menu.
7. Tell Claude "looks good" or what was odd. Then come the publishing steps, click by click, with the "whoops" for Sugar Labs and Facebook.

Used .152 for this? Put its own card back afterwards.

**No hurry: a look at the bench camera.** Since 12-28 its pictures are black: lens covered, or turned away? The films of the original against ours (K47) wait for it.

## One word from you

- **Do you have an Arduino Mega?** The Butiá robot board is built around one.
- **Is .118 back from its trip?** Switch it on, on the same Wi-Fi as .152, and Hermes tests sharing between two real XOs (K30).

## The XO-4: switch it off and on (since 12-29, 16:41 PST it hangs)

1. Hold the power button until its light goes out (up to ten seconds).
2. Press it once. It starts from your USB stick by itself; leave the stick and the null modem in.
3. Doesn't it react? Charger out, battery out, count to ten, both in again, press the button once.

A test of Claude's plan hung the chip. Nothing on the stick or on the XO-4 was changed by it.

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
- GitHub: ask support to clear cached views of the old commits (Claude has the text).

## Someday

- Which Raspberry Pi OS and CoderBot version should the robots run? (Decided: one robot and one XO per kid.)
- Compiled Sugar on a real XO (O7): one card to write. Not needed for v0.2.
