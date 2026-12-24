# Real-world benchmark: the original OLPC OS vs ours, on one XO-1

**Why:** the owner (2026-12-21): "Why don't we official benchmark real world actions under both." Kernel and
card numbers say little about what a child feels. This times the things a child does, the same way on both
systems, on the same machine.

**Machine:** the owner's second XO-1 (.93). It boots the original OS from its internal flash (kernel 2.6.25,
the 2008 OLPC release) and ours from an SD card in the slot.
**Ours:** the v0.1 release image (`xweetx-v0.1-xo1-sd.img.xz`, image `c3031f8f`; until 2026-12-24 this said the N38
rehearsal image `659b96a3`) on a
**SanDisk Ultra 32 A1**, the card we recommend. Use another card only if that one is busy, and write down which.
Not the USB stick: v0.1 ships on SD, so that's what we time.

**Rules that keep it fair and safe**
- **The owner runs the original OS side.** Agents never log in to a stock XO, and nobody records its password.
- **Nothing gets written to the internal flash** beyond what the original OS does by itself while you use it.
  Results go on your phone, not on the XO.
- **The same tasks, not the same code.** The original OS has 2008 versions of the activities. Time what a child
  would do, and note when a task can't be done at all (that's a result too).
- **Same conditions:** same power (on the charger), same brightness, Wi-Fi as each system leaves it, first-boot
  setup already done on both. After each power-on, wait 60 s at the Home view before timing anything, so
  start-up jobs settle.

## How to time

Film the XO's screen with your phone (video), and read the times off the video afterwards. Start = the frame where
your finger presses (or the button goes down). End = the frame where the thing is **ready to use**:
- **Boot:** the Home view with the activity icons drawn.
- **Activity launch:** the activity's own toolbar and canvas drawn. The pulsing icon (splash) doesn't count.
- **Anything else:** the end point in the row below.

Do **three rounds** on each system. A round starts with a power-on. Medians are what get reported, so one odd
run doesn't matter. About 25 minutes per round, so plan on 2.5 hours for both systems.

## The short version (about an hour)

Three rounds on each system of rows **1, 2, 4, 5, 6, 7 and 15** only: boot, Write twice, Calculate, Paint, TurtleArt,
shut down. Film it all; the times can be read off later. That covers what people notice first, and it is enough to say
"faster", "slower" or "the same" for boot and launches. Between Write's two launches, just close it.

## One round (do the rows in this order)

| # | Action | End point |
|---|---|---|
| 1 | Press power, from off | Home view drawn (wait 60 s after it before row 2) |
| 2 | Launch **Write** (first time this boot) | toolbar and page drawn |
| 3 | Type "the quick brown fox", Stop (close) Write | Home view back |
| 4 | Launch **Write** again | toolbar and page drawn; close it |
| 5 | Launch **Calculate** | keypad drawn; close it |
| 6 | Launch **Paint** | canvas drawn; close it |
| 7 | Launch **TurtleArt** | palette and canvas drawn; close it |
| 8 | Launch **Record** | live camera picture showing; close it |
| 9 | Open the **Journal** | list of entries drawn |
| 10 | Resume the Write entry from row 3 | the text visible |
| 11 | Plug in the test stick; in the Journal open `test.pdf` with **Read** | page 1 drawn |
| 12 | In Read, jump to page 10 | page 10 drawn; close Read |
| 13 | Open Write, Paint and TurtleArt together (start each, leave it open). Then switch from TurtleArt to Write with the Frame | Write's page drawn |
| 14 | Open **Terminal** (or the original OS's Terminal) and type `free` | note the numbers (free + cached), then close everything |
| 15 | Shut down from the menu | power light off |

The test stick holds `test.pdf` (D83 makes it). A missing activity on either side: write "none" and go on.

## What to send back

Per system, per row: three times (seconds, one decimal place), plus the `free` numbers from row 14. Any
freeze, crash or failed launch, with the row number. A phone note in this shape is enough:
`stock r1: 1=…, 2=…, 3=… / r2: … / ours r1: …`

**What we'll report:** medians per row, ours vs the original, and what each difference comes from (the card or the
kernel, Python or the activity). Hermes also times the same rows on our side with its own tools (K29), as a check
on the stopwatch method.
