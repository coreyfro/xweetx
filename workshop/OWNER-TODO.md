# Owner to-do

What only you can do, most important first. Claude keeps it current. Older version:
[`history/OWNER-TODO-2026-12-27.md`](history/OWNER-TODO-2026-12-27.md).

## Now

**A look at .152** (the bench XO-1). It has had no network since at least 02:55 on 12-28, and v0.1.1 waits only for it. Is the screen on? If yes, unplug its USB
Ethernet and plug it back in: that cured it on 12-21. If no, switch it on. Hermes is also asking it over the null-modem cable now (A-342).

## When Claude says v0.1.1 is ready

1. Write one card, change the language in My Settings, open two activities, check the sound (O24, about 20 minutes).
2. Publish. Claude gives you each click and all the text.
3. Send Sugar Labs and the Facebook group the "whoops": the languages are in now.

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
