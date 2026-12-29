# Geode X driver plan (XO-1 graphics)

Owner, 2026-12-23: "Can I task you with pushing this as far forward as you can without hardware? Can you borrow
from related drivers? Can you make a geode plan?" This is that plan. Architect-owned; rows on `workshop/TASKS.md`.
Nothing here touches the v0.1 image: v0.1 ships the driver exactly as tested (2.18.2 plus our DCON patch), at 16-bit
colour since G1. The rest of the plan (G2 onward) is after v0.1.

## Where we stand (facts, with sources)

- We ship **xf86-video-geode 2.18.2** (its last release) on **Xorg 21.1.23**, with one patch of ours,
  `patches/global/xdriver_xf86-video-geode/0001` (the DCON's current sysfs name). Upstream is alive for
  maintenance only: CI changes through 2026-09, no feature work since about 2012.
- **What the driver accelerates on the LX** (`src/lx_exa.c`): solid fills, copies, and RENDER Composite for the
  operators Clear to Add, including glyph-style masks (a 1x1 solid source through an 8- or 4-bit mask, which is
  how text is drawn). K7 (2026-12-15) saw EXA running with Solid and Composite.
- **Pixmaps in video memory are ON.** `lx_driver.c` sets `EXA_OFFSCREEN_PIXMAPS` when it allocates EXA. The
  commented-out line in `lx_exa.c` is a 2008 leftover (commit c6339a3, "Remove a flag that was making EXA pixmaps
  break horribly"), and doesn't matter. K7's "7.3 MB EXA area" is that pixmap memory.
- **"Accelerated upload" would not help:** the LX's `lx_upload_to_screen` is a CPU `memcpy`, because the XO-1's
  video memory is ordinary RAM. EXA's own default does the same copy.
- **Xv is probably present after all.** Buildroot doesn't disable the X server's Xv extension, and the driver
  sets Xv up whenever acceleration is on. K7 looked for Xv lines in the log, but Xorg 21 builds Xv in and
  doesn't print a module line. To settle it: `xvinfo` on the card.
- **What falls back to the CPU** (`lx_check_composite`): operators past Add, gradients, bilinear or convolution
  filters, transforms that aren't plain rotations, a8 surfaces as source or destination, masks with anything
  but a 1x1 source, and operations that need two passes without a free buffer. Nobody has measured how often
  Sugar hits these. When a fallback lands on a pixmap in video memory, the CPU reads uncached framebuffer
  memory, which is slow on the XO-1.

## Result of the no-hardware work (2026-12-23)

`workshop/reports/geode-trace-2026-12-23.md`: real Sugar 0.121, traced at depths 16 and 24 and replayed through a model of
EXA and `lx_check_composite`. The shell has **zero** Render fallbacks at either depth, and the driver accepts the
same operations at 16 as at 24. The limit is video memory: at 24-bit Sugar's peak pixmaps (8.3 MB) overflow the
7.60 MB EXA area, so buffers bounce through system RAM; at 16-bit they fit (6.2 of 10.48 MB). New code is worth
it only where activity traces (D93) show fallbacks; candidates in D94.

## The core idea

The XO-1 is starved for memory bandwidth, and GTK3 draws every window into a pixmap before copying it to the
screen. At 24-bit depth (32 bits per pixel), one full-screen pixmap is 4.3 MB, so EXA's 7.3 MB holds just one.
Pixmaps then shuttle between system RAM and video memory, both of which are the same RAM. At 16-bit depth, a
full-screen pixmap is 2.2 MB: three fit, and every fill, copy and upload moves half the bytes. So **depth 16
should help twice over**, and it is the first thing to measure.

## Workstreams

| # | What | Needs hardware? | Row | When |
|---|---|---|---|---|
| G1 | **16-bit vs 24-bit**, measured: K7's x11perf trio, Home paint, launches, Journal scroll, memory; the owner's look for banding | yes (.152) | K31 | **done:** 16-bit draws about 2x faster, same launch times, same memory; v0.1 ships 16-bit (owner, 2026-12-23) |
| G2 | **Count the fallbacks:** the diagnostic driver (`patches/diagnostic/xdriver_xf86-video-geode/0901`, done: compile-checked, applies to 2.18.2) logs why each Composite falls back; a scripted Sugar session at 16 and 24 | build: no; run: yes | N52, K32 | after 12-25 |
| G3 | **Predict without hardware:** capture the RENDER requests a Sugar session sends (in the VM, X protocol trace), and run each through `lx_check_composite` compiled natively against the X server headers: the share Geode would accelerate, per action | no | D89 | after 12-25 |
| G4 | **Free knobs:** `ExaScratch` size, EXA's `MigrationHeuristic` (greedy, always, smart), compression on or off; each one measured at the better depth from G1 | yes | K33 | after G1 |
| G5 | **Write the missing paths**, aimed at G2/G3's top fallbacks only. Candidates: a8 as a destination (the driver's own TODO), two-pass operators via the scratch buffer, gradients rendered once by the CPU into scratch then composited by the engine. Borrow from EXA drivers for similar 2D-only, shared-memory chips: the driver's own GX path (`gx_exa.c`), openchrome (VIA), siliconmotion, and the classic-EXA i830 code | build: no; prove: yes | D90 then N/K rows | after G2/G3 |
| G6 | **Xv check**, and if absent, enable it: `xvinfo` on the card; if present, a Record playback test | yes, 5 min | in K32 | after 12-25 |
| G7 | **Upstream:** the DCON patch now, and any G5 fix with its measurements; the owner sends them, agents never post | no | owner | after v0.1 |

**Done without hardware (2026-12-23, architect):** the history check (c6339a3), the source reading above, a
native build of 2.18.2 against the X server 21.1 headers (clean), and the G2 diagnostic patch.

## Rules

- Measurement first: no G5 code without G2 or G3 numbers showing it matters.
- Every image change is a branch off the release tree, with a VM boot proof and then a card proof on .152.
- The shipped default changes only with numbers from the XO-1 and the owner's look, never from the VM alone.
- Not in scope: a kernel DRM driver for the Geode (it doesn't exist; that would be a project of its own), OpenGL
  (SPEC: none).

## Separate question for the owner: XO-1 power

The XO-1's signature battery trick (sleeping between keystrokes while the DCON holds the picture) isn't in our
image: the kernel pieces are there (`SUSPEND`, `OLPC_XO1_PM`, the DCON driver), but nothing asks it to sleep.
That's power, not graphics, and it gets its own plan if the owner wants it.
