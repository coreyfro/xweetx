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

## When you have an hour: the XO-4 (O10)

Two USB sticks, both images ready on smarty since 12-16. Stick 1 (OLPC's own system) shows whether the XO-4 starts from USB
at all, and records its hardware. Stick 2 (ours) shows how far our kernel gets. Ask Claude for the steps when you sit down.

## To send, whenever you like (agents never send)

- **QEMU:** the bug report, after v0.1.1 (O26): `patches/upstream-drafts/qemu-bug-note-x87-store-across-pages.md`.
- **Kernel lists**, each with your Signed-off-by: USB Ethernet (`upstream/`), XO-1 touchpad (`0005`), XO-1 GPIO (`0007`), the ext4
  crash report. The last three are in `patches/upstream-drafts/`.
- **Sugar Labs' GitHub:** about 18 small fixes. The list with recipients: `patches/upstream-drafts/README.md`.

## Small housekeeping

- Mark .152's card with tape, so the two SD cards can't be mixed up again.
- GitHub: ask support to clear cached views of the old commits (Claude has the text).
- After v0.1.1: old builds on smarty can go. Claude checks the list first.

## Someday

- Which Raspberry Pi OS and CoderBot version should the robots run? (Decided: one robot and one XO per kid.)
- Compiled Sugar on a real XO (O7): one card to write. Not needed for v0.2.
- The XO-4 Sugar card (O3) waits for the two sticks.
