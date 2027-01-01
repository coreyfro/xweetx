# Performance: what we gained, what we lost, what led nowhere

*First version, 2027-01-01, before v0.2. Living document: v0.2 is not released until section 6 is filled in.*

**What v0.2 is about** (the owner, 2027-01-01): get stock Sugar and Linux going as fast as possible, before we think about
writing new compatibility software in new languages.

How to read the numbers:

- **Real** means measured on a real XO-1. **Virtual** means in an emulator: good for comparing two versions, not for
  saying how long something takes on an XO. **Desk** means on a PC.
- Times are medians. "One run" means exactly that: a hint, not a result.
- Each number names the report in [`workshop/reports/`](../workshop/reports/) it comes from.
- Nothing here says "faster than the original OS" for whole tasks. That film hasn't been made yet (K47, section 5).

## 1. In one minute

| | Before | After | Where | In |
|---|---|---|---|---|
| Opening an activity | 13.6 s | **about 7.5 s** | real | v0.2 |
| Opening a fifth activity, memory nearly full | 274 s | **61 s** | real | v0.2 |
| Activities open before the trouble starts | 7 | **9** | real, 2 runs each | v0.2 |
| The same, with more compressed memory | 9 | **13** | real, 3 runs each | v0.2 |
| Python loads Sugar's own modules | 6.45 s | **4.6 s** | real, 2 times 5 rounds | v0.2 |
| Python loops, text, objects | 1 | **about 1.7 times as fast** | real, the same | v0.2 |
| When memory runs out | once, the whole screen was gone | **one activity closes, Sugar stays** (7 of 7) | real | v0.2 |
| Raw drawing speed | 1 | **2 times** | real | v0.1 |
| Memory in use, idle at Home, against the original 8.2 | 93 MB | **67 MB** | real | v0.1 |
| Start Python, against the original | 0.11 s (8.2), 0.37 s (11.3) | 0.41 s, **0.29 s in v0.2** | real | better than 11.3, not than 8.2 |
| From a restart to Home | | **96 s: hardly touched yet** (v0.1, K19) | real | open |

The big wins so far are opening activities and a faster Python. The big thing left is the start of the laptop: what the new
Python does for it is measured with the next image.

## 2. Gains

### Opening activities: the zygote (v0.2)

A "zygote" is a Python process that has already loaded everything activities share. Opening an activity makes a copy of it
instead of loading all of it again.

| Step | Calculate, Write, Paint, TurtleBlocks together | Report |
|---|---|---|
| Sugar as it comes | 13.59 s | K43, 40 launches |
| First version | 11.91 s | K43, 40 launches |
| Version 0.3: also loads the window toolkit | 7.97 s | K43, 40 launches |
| The small program that asks for the copy, in C instead of Python | 8.37 to 7.42 s | K42 C arm, 80 launches, another day |

Every launch with it was faster than every launch without. What it costs is in section 3.

### Many activities open at once (v0.2)

| | Without the zygote | With it | Report |
|---|---|---|---|
| Comfortable, no long waits | 7 open | 8 open | K72, 2 runs each |
| First failure or a wait of 3 minutes | with 7 open | with 9 open | K72, 2 runs each |
| Opening a fifth activity, nothing else using memory | 24.6 s | 15.4 s | K72, 3 runs each |
| The same, 50 MB taken away | 274.5 s | 60.6 s | K72, 3 runs each |
| Switching between open activities | 1.0 to 2.0 s | 0.9 to 2.2 s | K72: **no difference** |

### Compressed memory (zram)

Linux squeezes memory that isn't in use right now. Our data shrinks to less than half. We allowed it to grow:

| Size allowed | Trouble starts with | Comfortable | Runs |
|---|---|---|---|
| half of the memory (v0.1) | 9 open | 8 | 3 |
| three quarters | 12 open | 11 | 1 |
| all of it (**v0.2**) | 13 open | 11 to 12 | 3 |

Reports K71 and K79. With data that doesn't shrink, the worst case, it is as good or bad as before: one activity closed instead
of two. What it doesn't cure: once the trouble is there, single waits still reach three minutes (that is where our test gives
up waiting).

**Closing an activity sooner instead of waiting for minutes** (K77, two runs each, a kernel with Linux's newer way of choosing
what to squeeze, "MGLRU"). One of its settings says: if what was used in the last moment doesn't fit any more, close something.

| | Waits over 10 s | Longest wait | Linux closes the first activity with |
|---|---|---|---|
| our kernel (K71, K79; 3 runs) | 11 to 23 a run | 180 s | 13 open |
| the newer way, setting off | 15 and 16 | 180 s | 13 open |
| setting at 1000 milliseconds | **none** | **5.6 s** | 9 and 10 open |
| setting at 100 (K85) | **none** | 14.3 s, one first drawing | 9 and 9 open |
| setting at 300 (K85) | **none** | 14.6 s, one first drawing | 11 and **4** open |

The newer way alone changes nothing. The setting does what we hoped, but too early and by luck, whatever its value: once with four
activities open and three quarters of the compressed memory free. So it is a dead end, and v0.2 keeps the ordinary kernel.

But the recordings show when the waiting starts. In all five runs that filled everything (all of RAM compressed, no such setting), it
began only when the compressed memory was full **and** less than 20 MB was left, with 12 or 13 activities open. A program can watch
for exactly that and close one activity in time.
There is a well-known one, `earlyoom`, and on a real XO-1 it does just that (K87, two runs with sixteen starts each):

| | Waits over 10 s | Longest wait | First activity closed with |
|---|---|---|---|
| run 1 | **none**, but for one first drawing (14.6 s) | 7.1 s | 12 open |
| run 2 | **none**, but for one first drawing (14.2 s) | 6.0 s | 12 open |

It closed three activities a run, each time with the compressed memory 95 % full, and Linux itself never had to. Sugar, the screen
and the zygote were never touched. So it goes into v0.2 for both XOs.

One improvement comes with it: an activity saves its work when it leaves the screen, so a hidden one can be closed with little loss.
Our Sugar now tells Linux to spare the one on screen and to begin with those that were hidden the longest.

### When the memory is full (v0.2)

Linux has to close something. Before, it could hit the program that draws the screen, and everything was gone (K67, once).
Now it picks an activity: 7 of 7 times (K70). If the screen program stops anyway, it comes back with Sugar.

### A faster Python (v0.2)

Sugar is written in Python, so this helps everywhere. The same Python 3.14.5, built five ways, raced on the real XO-1 in turns,
five rounds, and all of it once more (K81). Both times agree within about two points. Less time than what we ship:

| How it is built | Loop | Objects | Text | Parsing | Starting | **Loading Sugar** |
|---|---|---|---|---|---|---|
| fast loop, direct calls inside the library | none, 4 to 6 % more | 3 % | 5 % | 2 % | 1 % | 2 to 3 % |
| one program instead of a shared library | 15 % | 17 % | 17 % | 10 % | 10 % | 10 % |
| the same, at a fixed address | 36 % | 35 % | 29 % | 21 % | 21 % | 19 % |
| **and trained on everyday work first** | **40 %** | **42 %** | **42 %** | **29 %** | **29 %** | **29 %** |

- **Why so much:** on a 32-bit PC processor, a shared library takes a detour for every call and every look at its own data.
  Debian builds its Python as one program for the same reason.
- **Training:** Python is built once with counters, runs some everyday work, and is built again with what the counters
  say. On a PC it added next to nothing; on the XO-1's old processor it is a third of the gain for loading Sugar.
- **What it costs:** two builds instead of one; the program is 0.7 MB smaller. At a fixed address, one kind of attack is
  easier; on a laptop that runs only Sugar from a card we accept that.
- **We were wrong about one thing:** the first version of this report blamed Python's slow main loop, which every Python built
  for another machine gets. That is true, and on the XO-1 it hardly matters.

### Drawing (v0.1)

16-bit color, like the original, instead of 24-bit: fills and copies twice as fast (2.01 to 2.13 times), Home painted about
3.5 s earlier (72.2 against 75.7 s after the kernel's start, close to what that method can tell apart). Opening activities: no difference. Report K31.

### Memory (v0.1)

67 MB in use at Home, against 93 MB on the original 8.2, which ran on another XO-1, once. Our kernel keeps 3.6 MB more for
itself, so the real saving is about 23 MB. Report K39.

## 3. Losses, and what the gains cost

| What | How much | Cured? |
|---|---|---|
| Starting Python, against the original | 2.0 s for five starts; 0.55 s on 8.2, 1.87 s on 11.3. Newer Python does more at its start | v0.2: 1.44 s. Better than 11.3, still slower than 8.2 |
| Checksums of files (md5, sha1, sha256), against 8.2 | 1.8, 1.6 and 1.4 times as long | No. BusyBox tools instead of GNU |
| `awk` | 6.2 times as long | No. BusyBox again. Scripts use it, children don't |
| The zygote at rest | about 9 MB more than its first version, 21 MB in all | Partly paid back: activities share it. With two open, 10 MB less is free than without it |
| The zygote's own start | 8.4 s of work | v0.2 starts it after Home is up, so Home doesn't wait |
| All languages (v0.1.1) | Home 0.8 s later (53.3 against 52.5 s from the kernel's start) | Accepted: languages matter more. Report K44 |
| Closing one activity in time when memory is full (`earlyoom`) | waits of up to 180 s before an activity is closed | **longest wait 7 s** (K87, real XO-1); in v0.2 |

A plain Python loop is faster than on the original (8.05 s against 10.25 and 10.80 s). That is the only speed test of
Python itself that we win.

## 4. Dead ends

Tried or worked out, then dropped. They cost time, so here is why, for whoever has the same idea.

| Idea | What we found | Report |
|---|---|---|
| **Sugar compiled to machine code** (Cython) | Nearly every module compiles. Opening activities: no faster (virtual, +0.2 %), and each activity needs 2 to 12 MB more. Only 6 to 8 % of the loading time is Sugar's own code at all | D5, D19, D1, D67 |
| **A newer kernel for speed** (7.3 instead of 6.18) | No difference: start to Home 97.5 against 96.5 s, all benchmarks equal. We want newer kernels for other reasons | K19 |
| **A compressed system partition** | The start waits for the card only 4 % of the time. At best 3 s saved, and the slow processor pays for unpacking | K25, [`design/COMPRESSED-ROOT.md`](design/COMPRESSED-ROOT.md) |
| **A faster SD card** | The XO-1's card reader ends at about 17 MB/s with all six cards we tried. A *bad* card does hurt: one stalled for 3 seconds at a time | K20, K22, D70 |
| **Warming up the card's files** | First start after writing a card: as fast as later ones (virtual) | D39 |
| **Smaller programs** (`-Os`) | System 12 % smaller. Whether it is faster was never measured on an XO. Python with link-time optimization on top: library 3 % smaller, the whole system 1.4 % bigger | B8, N5 |
| **A system service in Rust instead of C** | Works. It was a trial of the language, not of speed | N7 |
| **Speeding up the graphics driver** | In the recordings of Sugar's Home, nothing falls back to slow drawing. The limit was video memory, and 16-bit color cured that | [`design/GEODE-PLAN.md`](design/GEODE-PLAN.md) |
| **Newer memory and card options in the kernel** | They cost 48 KB. For memory, the newer way alone changes nothing (K77); one of its settings cures the waits but closes activities far too early (K77, K85). Not yet measured for the card (D81) | N41 |
| **Python's fast main loop alone** | We thought it was the big thing. On the real XO-1: nothing in a loop, 2 to 3 % for loading Sugar. It stays in, with the changes that do help | K81 |
| **Looking for one slow function in Sugar's start** | There is none. It is many small things | D59 |

Two of our own early claims were wrong and are withdrawn: "half the memory of the original" (the two laptops weren't in the
same state) and "Python starts faster" (true only for an early build with the old Python 2). See [`BASELINE.md`](BASELINE.md).

## 5. Not measured yet

- **Us against the original, whole tasks, on one XO-1:** switch on to Home, open Write, type, save (K47). Until then, no
  "faster than the original".
- **The new Python in a whole Sugar:** start to Home, opening activities, memory. Comes with the next image (N101, K80).
- **Three small cuts at the start,** ready but never tried on a real XO-1: a needless 3-second wait before the screen
  starts, and two parts of Sugar that could load later (K18). In the emulator, the wait alone was worth 3 s.
- **Where Home's time goes on the real XO-1.** From our kernel's start, Home's window is there after about 52 s (K44) and
  fully painted after 70 to 78 s (K25, K31). The processor is busy for about 70 % of that, and the card keeps it waiting for
  only 4 %. The part before (shutting down and the firmware, about 30 s) is mostly not ours to change.
- **The XO-4:** no speed numbers at all.

## 6. The table for v0.2

To be measured on the finished v0.2 card, by the same programs, on one and the same XO-1 (task K80). Three cold starts each,
at least ten launches of each activity.

| | Original (11.3) | v0.1.1 | v0.2 |
|---|---|---|---|
| Restart to Home | | | |
| Kernel start to Home's window | can't be measured the same way | 53.3 s | |
| Open Calculate, Write, Paint, TurtleBlocks | | | |
| Open Write, type, save, close, open again | | | |
| Memory in use, idle at Home | | | |
| Activities open without a long wait | | | |
| Python loop, Python start | 10.80 s, 1.87 s for five | 8.05 s, 2.0 s | |
| Checksums of 64 MB | 2.77 / 6.95 / 12.80 s | | |
| The XO-4: restart to Home, open the same four | | none | |

v0.2 goes out when every line has a number, and every number that got worse has a sentence saying why.
