# Geode driver: what Sugar asks X to draw, and what the driver does with it (2026-12-23, architect)

The owner asked how much headroom there is in the Geode X driver, and whether it's worth chasing. This is the
no-hardware part of the answer (GEODE-PLAN G2/G3: D89 done here natively). Hardware still has to confirm it (K31,
K32).

## Method

1. **Traces.** Real Sugar 0.121 (Ubuntu 24.04's packages; ours is 0.122 on the XO) ran under Xvfb at 1200x900,
   once at depth 16 and once at depth 24. `xtrace` recorded every X request. A script clicked through the intro,
   then went Home, opened and closed the Frame, visited Neighborhood, did list view and back, hovered, opened a
   palette, went to the Journal and back. For contrast, `gtk3-widget-factory` was traced the same way; it
   animates spinners all the time.
   Scripts: `tools/geode/trace-sugar.sh`, `tools/geode/trace-gtk3.sh`.
2. **Model.** `tools/geode/geode-model.py` replays each trace through a line-by-line copy of two decision trees:
   - EXA's dispatch in xserver 21.1 (`exaComposite`'s solid-fill and copy shortcuts, the trapezoid mask path,
     the glyph cache's Add-to-mask path, `miCompositeRects`' opaque-Over-to-Src rule, the two-pass helper);
   - the driver's `lx_check_composite` (xf86-video-geode 2.18.2).

   For every request it says whether it becomes a solid fill, a hardware copy, a hardware composite, or a CPU
   fallback, and why.
3. **Memory.** Live pixmap bytes are tracked from CreatePixmap and FreePixmap. They're compared with the driver's
   video-memory map, computed from `lx_driver.c` and `lx_memory.c` and checked against K7's log.

## Findings

**1. Sugar's shell drawing is already fully accelerated, at both depths.**

| Sugar 0.121, scripted session | solid fill | hardware composite | CPU fallback |
|---|---|---|---|
| depth 16 | 814 | 457 (Composite 214, glyphs 119, trapezoid masks 124) | **0** |
| depth 24 | 822 | 460 | **0** |

Text, icons with transparency, anti-aliased shapes and fills all reach the 2D engine. The driver accepts exactly
the same operations at 16 as at 24: its format table has the 16-bit screen format (`r5g6b5`) as both source and
destination, so 16-bit loses no hardware blending. Trapezoid edges are always rasterised on the CPU, by EXA's
design at any depth; only the final blend goes to the engine.

**2. The fallbacks that exist are animation.** In the widget factory, 3,727 of 3,968 Composites fell back. Nearly
all came from its spinners:
- smooth rotation with bilinear filtering (1,225 frames x 2), which the engine can't do;
- a constant-transparency fade (an Over with a solid alpha mask, 1,225), which it could do: the LX engine has a
  constant-alpha blend mode (`CIMGP_CONSTANT_ALPHA`) that the driver never uses.

Static widget drawing fell back about 50 times in 300. I also tried treating bilinear as nearest for untransformed
sources, a common driver trick: it rescued nothing, because GTK set bilinear only on genuinely rotated sources.
Dropped.

**3. The real limit is video memory, and 16-bit relieves it.** The XO-1 firmware gives the display 16 MB. The
driver's map at 1200x900:

| | depth 24 (32 bpp) | depth 16 |
|---|---|---|
| command buffer + GP scratch | 3 MB | 3 MB |
| screen, reserved square for rotation (1200 x pitch) | 5.76 MB | 2.88 MB |
| cursor + blend scratch | 0.27 MB | 0.27 MB |
| **left for EXA pixmaps** | **7.60 MB** (K7's log: 7,597,056 B, exact match) | **10.48 MB** |
| Sugar's peak live pixmaps in the trace | **8.3 MB: doesn't fit** | **6.2 MB: fits** |

At 24-bit, at least one screen-sized buffer can't live in video memory. EXA then keeps it in system RAM, and every
accelerated draw that touches it first copies it across (about 4 MB a time). Sugar's zoom between views makes a new
screen-sized pixmap per frame (1114x814 up to 1200x900: 17 in the trace), so this happens during exactly the
transitions children see most. At 16-bit everything fits with room to spare. Screen copies are also the biggest
traffic by far: about 30 M pixels of CopyArea in the session, half the bytes at 16.

## Verdict for the owner

- **Coverage is not the bottleneck.** Sugar's shell has no Render fallbacks to fix.
- **16-bit is the big, free win.** It halves every byte the engine and CPU move, and it gets Sugar's working set
  into video memory, so the copy-to-RAM-and-back stops. K31 on .152 measures this; I expect transitions and
  scrolling to gain most, and static screens to look the same (the owner's look confirms that).
- **Worth coding, small:**
  1. Constant-alpha fades through the engine's constant-alpha mode. Only if K32's counters on real activities show
     fades. One pass for opaque sources, two passes through the blend scratch for transparent ones.
  2. A memory map that suits the XO-1. The 2 MB command buffer could be 512 KB, about 1.5 MB more for pixmaps.
     The rotation square could be reserved only when rotation is used, but tablet mode (Q3) needs rotation, so
     that one stays.
- **Not worth it:** smooth rotation or scaling in the engine (it has no filtering); hand-optimising paths Sugar
  doesn't use.

## Limits of this work

The model copies the code; it isn't the hardware. It covers Sugar's shell, not activities: Write, Paint, Read,
TurtleBlocks and Browse each need their own trace, done on our image in the VM. It counts operations, not time.
K32 (the diagnostic driver build on .152) is the check: if its counters disagree with the model, the model is
wrong.
