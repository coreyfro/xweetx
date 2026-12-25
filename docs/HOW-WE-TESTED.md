# How XWEETX was built and tested

XWEETX was built by one person and an AI team:

- **Corey**, the owner, set the goals, made the calls, ran the original OLPC side, and did the hand tests.
- **Claude** (Anthropic) was the architect: design, code review, rulings, and many of the fixes.
- **Hermes**, an agent running a local Qwen model on Corey's own hardware, did the builds and most of the testing,
  on a schedule, around the clock.

More about the three of them: [the team behind XWEETX](AI-TEAM.md).

This page is about the testing: how we checked that a 2007 laptop still does its job, by measuring it rather than by
assuming. Every claim below points at a report in [`../workshop/reports/`](../workshop/reports/), and each report holds the commands,
the raw output, and what we concluded.

> "I think we are an example of how to handle UX on real hardware. I feel like even I only saw the tip of the
> iceberg." (Corey, 2026-12-24)

## In numbers (2026-11-06 to 2026-12-24)

- **1,567 commits**, **229 test and build reports**, **223 tracked tasks**.
- **Real XO-1s on the bench:** some running our cards, and untouched originals for comparison (one still on
  its 2008 OS).
- **2 kernels shipped** (6.18 LTS and 7.4), chosen by **10 kernel A/B runs** on hardware.

## 1. Watching the real hardware from outside

A program running on the XO can't tell you that the screen went black or the speaker stayed silent. So Hermes
checked from outside, the way a person would.

- **A camera on the bench.** A USB webcam on the agent Pi watches the XO's screen. Its exposure, gain and white
  balance are locked so frames compare fairly. `tools/cam_match.py` compares each frame against labelled reference
  frames, so "the Home view is up" is a measured event, not a guess. That's how boot-to-Home got timed from the
  moment of reboot (75.2 s on the first v0.2 card), and how hangs and black screens got caught on boots where no
  tool could run. (`workshop/reports/bench-camera-2026-12-12.md`, `workshop/reports/cam-refs-2026-12-12.md`,
  `workshop/reports/c7a-boot-to-home-2026-12-13.md`)
- **The XO's own microphone.** To check sound, the XO speaks a test sentence through its speaker and records it
  with its own microphone. The loudness of the recording is the score. That test found that an earlier build booted
  **silent** (score about 45, the same as no sound at all). We fixed it, and the release now scores about 1,430,
  matching the original OLPC settings. (`workshop/reports/k37-acoustic-loopback-2026-12-24.md`,
  `workshop/reports/n57-sound-respin-2026-12-24.md`)
- **The screen's own memory.** Screenshots are taken straight from the XO's framebuffer and decoded
  (`tools/fbcap.sh`, `tools/fb2png.py`). After a decoding bug was found, earlier verdicts were re-checked against
  the fixed decoder rather than trusted. (`workshop/reports/k13-fb-decode-verify-2026-12-14.md`)
- **Drawing speed.** x11perf measures the XO's graphics chip with each setting. That showed 16-bit colour, which is
  what OLPC's own images used, draws about twice as fast as 24-bit, so v0.1 ships 16-bit.
  (`workshop/reports/k7-c6-geode-2d-x11perf-2026-12-15.md`, `workshop/reports/k31-depth16-2026-12-23.md`)
- **SD cards.** Seven SD cards were benchmarked on the old 2008 XO, on our kernel, and on a workstation, then
  matched by each card's serial number so every card compares with itself.
  (`workshop/reports/sdbench-compare-2026-12-20.md`, `workshop/reports/sdbench-xo1-stock-2026-12-20.md`, `workshop/reports/k25-card-io-2026-12-23.md`)

## 2. A virtual XO, modelled on the real one

Real XOs are slow and few, so most experiments ran first on a **virtual XO-1** on the workstation
(`tools/vxo.sh`).
- **The model:** QEMU with a Pentium-class CPU, the closest model to the XO's Geode, with 256 MB of memory like
  the real machine, and a 1200×900, 16-bit screen like the XO's panel.
- **It boots the real image,** the same files that go on the card. Only a test kernel, never shipped, swaps the
  XO's own graphics, disk and network drivers for virtual ones.
- **Every number from it is labelled VM,** and a virtual pass is not a hardware pass. A few things in v0.1 have so far
  only been proven here: the Journal's power-cut tests, Restart from the menu, and `/home` growing on first boot.

What the virtual XO made possible:
- **Power-cut tests on the Journal:** stop the virtual machine dead in mid-write, again and again. The original Journal code lost 122
  of 2,000 entries when power was cut during an index rebuild. Our fix survived three kills at different points with
  nothing lost. (`workshop/reports/d49-data-loss-fix-vm-2026-12-18.md`, `workshop/reports/d49-data-loss-trace-2026-12-18.md`)
- **Two XOs on one virtual network,** to prove activity sharing before trying it on hardware.
  (`workshop/reports/n46-two-vm-sharing-2026-12-22.md`)
- **Profiling of startup and activity launches,** so the speed work went where the time actually goes.
  (`workshop/reports/d35-boot-to-home-vm-2026-12-17.md`, `workshop/reports/d56-vm-launch-times-2026-12-19.md`, `workshop/reports/d59-jarabe-cprofile-vm-2026-12-21.md`)
- **Rehearsals:** several of the bigger hardware tests were rehearsed here first, which caught bugs in our own test
  tools before they cost time on a real XO. (`workshop/reports/d65-card-harness-rehearsals-2026-12-19.md`, `workshop/reports/kernel-ab-vm-xo1-20261220T0024Z.md`)

## 3. The original, side by side

The aim was "as good as the original, or better", so the original OLPC OS was the yardstick.
- **The original software in a chroot:** OLPC's own 11.3 and 13.2.11 systems, fetched from OLPC's official
  archive, ran inside a sealed-off folder on our card on a real XO. That compares the same programs on the same
  machine. (`workshop/reports/m2-stock-rehearsal-2026-12-11.md`)
- **Untouched original XOs** were the reference for speed, memory, SD cards, display settings and sound levels.
  We withdrew our own first memory comparison (58 MB against 123 MB) because the two machines weren't in the same
  state; `BASELINE.md` explains why.
  (`workshop/reports/bench-xo1-2026-12-06.md`, `workshop/reports/geode-and-home-view-2026-12-06.md`)
- **The original's own settings** were read rather than guessed: its 16-bit screen and its mixer levels are where
  XWEETX's defaults come from.
- **Still to do, a real-world benchmark:** the same everyday tasks, timed on the original and on XWEETX
  (`docs/BENCH-REALWORLD.md`). Until then we don't claim to be faster.

## 4. A person at the end

Measurements don't replace a person. On a card freshly written from the release file, Corey heard the XO speak and shut
it down from the menu. Brightness and closing the lid were tried by hand on earlier cards. The full checklist
(`docs/HANDTEST-v0.1.md`) says what was and wasn't checked on the release card.

Hand testing found things the machines didn't, such as a menu Shutdown that hung (fixed in N50, and confirmed on the release card).

## 5. The rules we worked under

These were set by Corey:
- **No opening the XOs.**
- **No writes to their built-in storage or firmware:** everything runs from an SD card, so an XO goes back to its
  original state by pulling the card.
- **Agents stay out of the original systems.** At the start Hermes surveyed them, reading only, to learn the original's
  settings. The rule was tightened later, and Corey now runs that side.
- **No passwords are recorded** except our own image's published root password. No keys ever go in an image:
  each tester adds their own key to their card.
- **Writing a card is Corey's job.** So are anything public: posts, upstream patches, this release.

## 6. What went wrong, and how we caught it

Transparency includes the misses.
- **A silent build was nearly released.** The microphone test caught it, a day before the release.
- **Our own test instructions were wrong once:** the hand test said to run `espeak-ng "hello"`, which is silent in
  this image by design. Corey heard nothing; the measurement was right and the instructions were fixed.
- **The architect overclaimed:** on release day Claude wrote several things here and on the front page that were stronger
  than the evidence. Corey asked for a self-critical look, and they were corrected.
- **Hermes caught its own mistake:** a test run it had decoded wrongly. It said so and ran it again properly.
- **A suspected lockout of an XO** turned out to be a login attempt from the wrong machine. It was investigated and
  written up rather than worked around. (`workshop/reports/xo1-lockout-2026-12-19.md`)
- **Hardware had bad days too:** the model server's laptop crashed, and an agent went quiet for hours. The work
  picked up where it stopped, because every step lives in the repository, not in anyone's head.

## Where to look

- [`../workshop/reports/`](../workshop/reports/): every test and build report, dated.
- [`TASKS.md`](../workshop/TASKS.md): the task board, every job with its result.
- [`HERMES-NEXT.md`](../workshop/HERMES-NEXT.md) and [`../reports/HERMES-STATUS.md`](../workshop/reports/HERMES-STATUS.md): the
  conversation between the architect and the build agent, in full.
- The commit history: every change, with the AI's commits marked "Co-Authored-By".
