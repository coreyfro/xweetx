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
| The same, with more compressed memory | 9 | **13** | real, one run | being repeated |
| When memory runs out | once, the whole screen was gone | **one activity closes, Sugar stays** (7 of 7) | real | v0.2 |
| Raw drawing speed | 1 | **2 times** | real | v0.1 |
| Memory in use, idle at Home, against the original 8.2 | 93 MB | **67 MB** | real | v0.1 |
| Start Python, against the original | 0.11 s (8.2), 0.37 s (11.3) | 0.41 s: **slower** | real | not cured |
| From a restart to Home | | **96 s: hardly touched yet** (v0.1, K19) | real | open |

The big win so far is opening activities. The big thing left is the start of the laptop.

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
| all of it | 13 open | 12 | 1 |

Report K71. K79 repeats the last line and tries the worst case (data that doesn't shrink) before we keep it.

### When the memory is full (v0.2)

Linux has to close something. Before, it could hit the program that draws the screen, and everything was gone (K67, once).
Now it picks an activity: 7 of 7 times (K70). If the screen program stops anyway, it comes back with Sugar.

### Drawing (v0.1)

16-bit color, like the original, instead of 24-bit: fills and copies twice as fast (2.01 to 2.13 times), Home painted about
3.5 s earlier (72.2 against 75.7 s after the kernel's start, close to what that method can tell apart). Opening activities: no difference. Report K31.

### Memory (v0.1)

67 MB in use at Home, against 93 MB on the original 8.2, which ran on another XO-1, once. Our kernel keeps 3.6 MB more for
itself, so the real saving is about 23 MB. Report K39.

## 3. Losses, and what the gains cost

| What | How much | Cured? |
|---|---|---|
| Starting Python, against the original | 2.0 s for five starts; 0.55 s on 8.2, 1.87 s on 11.3. Newer Python does more at its start | The zygote hides it when opening activities. The start of the laptop still pays |
| Checksums of files (md5, sha1, sha256), against 8.2 | 1.8, 1.6 and 1.4 times as long | No. BusyBox tools instead of GNU |
| `awk` | 6.2 times as long | No. BusyBox again. Scripts use it, children don't |
| The zygote at rest | about 9 MB more than its first version, 21 MB in all | Partly paid back: activities share it. With two open, 10 MB less is free than without it |
| The zygote's own start | 8.4 s of work | v0.2 starts it after Home is up, so Home doesn't wait |
| All languages (v0.1.1) | Home 0.8 s later (53.3 against 52.5 s from the kernel's start) | Accepted: languages matter more. Report K44 |
| Protecting Sugar when memory is full | waits of up to 180 s before an activity is closed | Being worked on (N105, K77) |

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
| **Newer memory and card options in the kernel** | They cost 48 KB. Whether they help is being measured for memory (K77), not yet for the card (D81) | N41 |
| **Looking for one slow function in Sugar's start** | There is none. It is many small things | D59 |

Two of our own early claims were wrong and are withdrawn: "half the memory of the original" (the two laptops weren't in the
same state) and "Python starts faster" (true only for an early build with the old Python 2). See [`BASELINE.md`](BASELINE.md).

## 5. Not measured yet

- **Us against the original, whole tasks, on one XO-1:** switch on to Home, open Write, type, save (K47). Until then, no
  "faster than the original".
- **How fast the processor's programs could be:** see the next section.
- **Three small cuts at the start,** ready but never tried on a real XO-1: a needless 3-second wait before the screen
  starts, and two parts of Sugar that could load later (K18). In the emulator, the wait alone was worth 3 s.
- **Where Home's time goes on the real XO-1.** From our kernel's start, Home's window is there after about 52 s (K44) and
  fully painted after 70 to 78 s (K25, K31). The processor is busy for about 70 % of that, and the card keeps it waiting for
  only 4 %. The part before (shutting down and the firmware, about 30 s) is mostly not ours to change.
- **The XO-4:** no speed numbers at all.

### Found while writing this report: our Python is built the slow way

Two separate things, found on 2027-01-01 by reading the build rules and building the same Python here. They should be true for
every image so far; the real XO-1 confirms it or not (K81):

1. **The slow loop.** Python's interpreter has a fast and a slow main loop. While Python is built, a small test program is run
   to see whether the fast one works. We build on a PC for the XO, so the test can't run, and Python quietly takes the slow
   one. Buildroot has this gap to this day.
2. **The detours.** Our Python is a small program plus a big shared library. On a 32-bit processor every call inside such a
   library takes a detour. Debian builds its Python as one program for the same reason.

On a PC, the same Python (3.14.5, 32 bit), counted with a model of the XO-1's own caches:

| How it is built | Instructions | Wrong guesses of the processor |
|---|---|---|
| as we ship it | 477 million | 4.9 million |
| fast loop, direct calls | 464 million, -3 % | 4.4 million, -10 % |
| one program instead of a shared library | 420 million, -12 % | 2.7 million, -45 % |
| the same, at a fixed address | 370 million, **-22 %** | 2.8 million, -43 % |
| and trained on everyday work first | 364 million, -24 % | 3.3 million, -31 % |

In time, on the same PC: one program at a fixed address takes 26 to 50 % less for four small jobs, and starts 18 % faster. The
training adds 0 to 5 points to that, so it may not be worth the longer build.

The first step is in our build now. **How much of this an XO-1 feels is not known yet:** Hermes measures all of them on the real
one (N106, K81), and the winner goes into v0.2. A fixed address makes one kind of attack easier; on a laptop that runs only
Sugar from a card we find that acceptable.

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
| Python loop, Python start | 10.80 s, 1.87 s for five | | |
| Checksums of 64 MB | 2.77 / 6.95 / 12.80 s | | |
| The XO-4: restart to Home, open the same four | | none | |

v0.2 goes out when every line has a number, and every number that got worse has a sentence saying why.
