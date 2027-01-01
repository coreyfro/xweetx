# What we want to give back

Faults we found in other people's software, with fixes. **Only the owner sends**: under their name, after they have read it and can explain it. The AI team
prepares and tests, says so in every patch, and never sends or signs.

| Folder | What | State on 2026-12-29 |
|---|---|---|
| [`linux/`](linux/README.md) | Linux: 7 patches in 6 parcels, 1 report | 1 parcel ready, 4 after one more test each, the rest waits |
| [`sugar/`](sugar/README.md) | Sugar and activities: 11 small fixes | ready; 9 more need work |
| [`other/`](other/) | bug reports without code: QEMU, NetworkManager, PyGObject; one line for Buildroot (a faster Python) | QEMU is ready (O26); the others are short and need a last look |
| [`not-sending/`](not-sending/REJECTED.md) | wrong, already solved there, or not good enough, and why | |

**[`EXPLAINED.md`](EXPLAINED.md): the Linux faults in plain words.** Start there.

## Where to begin

1. **`linux/1-usb-ethernet-pegasus`**: one line, proven on a real XO-1. How to send it: [`linux/README.md`](linux/README.md).
2. **`sugar/1`**: three lines on GitHub, no mail program needed. It makes a module work that no longer loads at all.

Then one at a time.

## Rules for a new one

- One fault, one patch. The text says what one sees, why it happens, what the fix does, and what was tested on which machine. Short words. No names from our
  workshop (A-12, N34, K5).
- A comment in the code says what the code does now, not how we got there.
- Checked against the project's newest code on that day; shown to fail without the patch and to work with it.
- We send what we use: when a patch gets better on its way out, our own copy gets the same change, and is tested again.
- QEMU doesn't take code written with AI. A report only.

Older versions and their long notes: [`../../workshop/history/upstream-drafts-2026-12/`](../../workshop/history/upstream-drafts-2026-12/).
