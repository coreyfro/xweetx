# X5 — Why the XO-4 kernel is silent: every Q7C07 assumption vs the Q7P01 reality

X5 (P0 DESK, A-74), 2026-12-15 ~17:45 PST, cron-1730. Desk-only audit: read of
`board/xo4/mmp3-olpc-xo-4.dts`, `board/xo4/linux.fragment`, `board/xo4/board.fragment`,
`boot/olpc.fth`, `workshop/history/HW-REPORT-2026-11-12-xo4.md`, `workshop/reports/wp17-b7-xo4-boot-gap-2026-12-14.md`,
`docs/M0-BOOT-TEST.md`, and `linux-6.18/arch/arm/mach-mmp/mmp3.c`. No card, no build, no source change.
Feeds X7 (the firmware-tree diff, blocked on O10) and the A-74 `ask` that follows this report.

## 1. What was observed (A-74; O2 row in TASKS.md)

On the bench XO-4 with the freshly flashed developer-unlocked firmware **Q7P01** (November recon was
**Q7C07**):

1. `dir ext:\boot` on our SD card: **"Can't open directory"** — Q7P01 cannot read the card (X6's subject).
2. The same image on a **USB stick**: the firmware auto-ran `/usb/disk:\boot\olpc.fth`, printed
   `BEETX: XO-4 (ARM) -- loading \boot\zimage.xo4` and loaded the kernel.
3. After that: **nothing**. Screen keeps the firmware's text; serial silent 3+ min; storage-LED
   heartbeat never started.
4. Earlier the same night, Q7P01 ran a *different* olpc.fth (an Android one, from internal storage)
   and hung loading its ramdisk — already one observed behavioral difference from Q7C07.

So the **Forth-side handover works on Q7P01**: our script was found, ran, took the XO-4 branch, printed,
and reached `boot`. The death is at or after the kernel-load jump, with zero output of any kind.

### What the silence triad proves — and does not

Per A-74's own guidance, applied strictly:

| Signal | Proves | Does NOT prove |
|---|---|---|
| Screen unchanged | simpledrm/fbcon never drew, **or drew somewhere else** (wrong base/stride/format) | that the kernel is dead |
| Serial silent | nothing on ttyUSB0 | much: that path needs the USB host stack + port power (gpio-148 assumption) + the adapter + our DTB + console registration — five independent failure points |
| No LED heartbeat | not proof of early death (A-74): the leds drivers probe late-ish | BUT: a kernel alive on **our** tree blinks within seconds of driver init; no blink **and** no screen ⇒ either it died before LEDS_GPIO probes, or our tree never reached it (no leds node in whatever tree it did get) |

The combination (no screen change + no heartbeat + no serial) points at **death before any output
device registers, or a tree the kernel never matched** — the same signature as Q7C07 attempt 1.

## 2. The mechanism that made Q7C07 silent before (context for every row below)

Two documented facts frame the whole audit:

* **Machine match** (`linux-6.18/arch/arm/mach-mmp/mmp3.c`, verified this run): the MMP3 DT machine
  matches on exactly one compatible string, `"marvell,mmp3"`. Our DTS root carries it
  (`"olpc,xo-4", "olpc,xo-cl4", "marvell,mmp3"`). The **stock firmware tree's root compatible is
  `olpc,xo-cl4` only** (M0 recon, Q7C07) — which matches no machine.
* **The 2026-11-14 root cause** (HW report): OFW's zImage loader copies only the range the zImage
  **header** declares; our appended DTB sat past that range and was dropped; the kernel found no
  appended tree, fell back to the firmware's own (unmatched) tree, and **stopped before it could
  print anything** — a silent hang, exactly tonight's signature. `scripts/zimage-dtb-fix.py` rewrote
  the header end field; `check-bootmedia.py` gates it. **But attempt 3 (the fixed kernel) has never
  been run on silicon** (B7 §"What is missing": item 1), and **Q7P01 is a different firmware build**
  than the one the fix was reasoned against — its loader's copy semantics (header fields at 0x28/0x2c,
  `linux-base` target, any size cap) are an assumption, not a measurement.

Also load-bearing: **all bootargs live in our chosen node** (`boot/olpc.fth` sets `ramdisk` and
`boot-file` to empty and says so explicitly). If our DTB does not arrive, the kernel runs with **no
bootargs at all** — no `console=`, no `root=`, no `maxcpus=1`, no `clk_ignore_unused`.

## 3. Assumption inventory

Source tags as in the DTS legend: **[OFW]** copied from the stock firmware tree (recon 2026-11-09,
FW Q7C07), **[RECON]** confirmed on the owner's XO-4 that day (stock 3.5 kernel GPIO owners),
rule = derived from OFW source reading. "Silences?" = can this assumption alone produce tonight's
total silence on Q7P01. Photo = settleable from the owner's `.properties` photos (A-74 names the
first two categories).

| # | Assumption (file:where) | Source | Q7C07 dependency | How it could kill or silence the boot on Q7P01 | Silences? | Photo? |
|---|---|---|---|---|---|---|
| A1 | **DRAM map**: `memory@0 reg = <0 0x7f800000>` — 2 GiB minus the top 8 MB (`[OFW] linux,usable-memory = 0x7f800000`) | dts:90-97 | OFW's usable-memory figure on Q7C07 | Q7P01 may reserve different top regions (dev firmware, different /fb-mem, extra reserved areas). Kernel then runs over memory OFW still uses → corruption; or our `reg` covers RAM Q7P01 does not hand out → early faults. Either can die before any print. | **yes** | **yes** |
| A2 | **Framebuffer base 0x7fc00000** = "top of DRAM − 4 MiB" rule (`framebuffer@7fc00000`) | dts:46-56 | initmmu.fth/addrs.fth allocation rule + 2 GiB DRAM on Q7C07 | If Q7P01 allocates the firmware fb elsewhere (different DRAM size seen, different /fb-mem, dev reservations), simpledrm maps a buffer the panel does not scan → fbcon draws into unused RAM, **panel keeps showing firmware text** — exactly the observation. Wrong base alone silences the screen but not the heartbeat. | screen yes; heartbeat no | **yes** |
| A3 | **Panel geometry/format**: 1200×900, `r5g6b5`, stride 2400 (16 bpp, lcd.fth) | dts:57-60 | lcd.fth panel setup on Q7C07 | Wrong format/stride garbles colors but still draws; wrong geometry mis-frames. Alone this cannot produce a frozen firmware screen — it rides with A2. | no (garbles only) | partly |
| A4 | **FB has no `clocks` property** + bootarg `clk_ignore_unused` keeps the firmware's display/USB clocks on | dts:61-66, dts:26 | our own choice, reasoned on Q7C07 | Only effective if our DTB arrives (A6). If Q7P01 powers down display/USB at handover differently, the clocks assumption changes meaning — but a dead clock would darken/blank the panel, not freeze firmware text. | no | no |
| A5 | **ramoops @0x7f700000, 1 MiB** "just below the firmware framebuffer area" is free for us | dts:75-88 | Q7C07 memory layout | If Q7P01 uses that megabyte (or moves its reserves), ramoops writes corrupt firmware/dev state — possible early crash, unlikely to be the *sole* cause. Also: if the kernel dies here, **the crash log we hoped to read is the thing that was corrupted** — or simply never written. | unlikely alone | yes (reserves) |
| A6 | **Appended-DTB handover**: Q7P01's zImage loader copies the header-declared range incl. the appended tree, to the same `linux-base`, with no size cap | board.fragment `APPENDED_ZIMAGE`; zimage-dtb-fix.py | the 2026-11-14 OFW-source analysis was against Q7C07-era openbios; attempt 3 never ran on silicon | **The prime suspect.** If Q7P01's loader drops the tree again (or loads the image differently), the kernel finds no appended tree → falls back to the firmware tree → see A7 → silent stop before any print. The fixed header is image-side verified only (check-bootmedia), never silicon-verified, and Q7P01 is a different build. | **yes — best fit** | no |
| A7 | **Machine match needs `marvell,mmp3`** in the root compatible; fallback to the firmware tree does not match (its root compatible was `olpc,xo-cl4` only) | mmp3.c:13-16; M0 recon | Q7C07's tree shape | If A6 happens on Q7P01: no machine match → the kernel stops before printing (documented Q7C07 mechanism). **Unknown for Q7P01**: its tree's root compatible is not yet known — the O10 dump (X7) settles it. If Q7P01's tree *does* carry `marvell,mmp3`, the fallback would match and behave very differently. | **yes (with A6)** | no |
| A8 | **Decompressor/load-address expectations**: kernel lands where the ARM decompressor expects; image intact in RAM | HW report §root cause; olpc.fth `boot` | OFW `linux-base` + copy semantics on Q7C07 | If Q7P01 loads at a different base, or the dev firmware's memory reservations overlap the load/copy region, the decompressor runs on garbage → **death before any output is possible** (no earlycon anywhere in our bootargs — first possible print is console registration, far later). Indistinguishable from A6/A7 from outside. | **yes** | partly (mem map) |
| A9 | **Bootargs live only in our chosen node** (`console=ttyUSB0`, `console=tty0`, `root=PARTUUID=4f4c5043-03`, `maxcpus=1`, `clk_ignore_unused`) | dts:26,44; olpc.fth:74-77 | — | Not independent: if the DTB arrives, fine; if not, the kernel has **no console and no root at all** — silent even in the scenario where it somehow matched a machine. Also means `maxcpus=1` (second-core ruling-out) and `clk_ignore_unused` are moot exactly when needed. | amplifier of A6/A7 | no |
| A10 | **LED heartbeat**: storage LED = gpio-10 (`[OFW]`), leds-gpio probes, `heartbeat` trigger starts | dts:120-131; fragment:74-82 | Q7C07 GPIO map; same board | Same silicon, so the GPIO map almost certainly holds — but the heartbeat only proves "kernel alive on our tree past driver init". Its absence is evidence **against a healthy headless kernel**, not proof of early death (A-74). | diagnostic, not cause | no |
| A11 | **USB chain for serial**: external port power gpio-148 (`[RECON]`), u2o EHCI behind GL850G hub, `PHY_MMP3_USB=y`; console rides ttyUSB0 | dts:137-148,224-231; fragment:30-33 | Q7C07 recon of GPIO owners | Serial silence needs this whole chain **and** our DTB (the regulator node lives in it). If the DTB never arrives, port power stays at whatever Q7P01 left it → adapter never enumerates → ttyUSB0 silent **even with a living kernel**. Do not read serial silence as kernel death. | no (weakens serial as evidence) | no |
| A12 | **SD slot**: power gpio-115 active-low, cd gpio-31, mmc1 @d4280000, clk-delay 15, no-1-8-v (`[OFW]`) | dts:150-158,233-243 | Q7C07 OFW tree | Irrelevant to tonight's stick boot past the load (root comes from the stick's USB storage); relevant to rootwait hangs **after** the console is up — which would still show text. Does not fit the observation. | no | no |
| A13 | **Peripheral maps**: lid/ebook 129/130, DCON i2c-gpio 167/168 + stat 100/101, load 142, irq 126, EC ssp3 + ack 113 + cmd 155, touch twsi4@0x50 irq 99, accel twsi6@0x19, wifi twsi1@0x1a + mmc2 | dts:99-118,177-199,245-258,365-431 | `[OFW]`/`[RECON]` on Q7C07 | Same board: near-certain to hold. None can silence the boot alone — probes are independent, failures only log (i2c-gpio timeouts are bounded at 1000 ms). The audio nodes (new, architect draft) are disabled-or-defer risk, not silence risk — and N12's audio question is parked behind X7 anyway. | no | no |
| A14 | **CPU/kernel-config assumptions**: PJ4B + NEON + VFP, `ARCH_MMP`/`MACH_MMP3_DT`, SMP/NR_CPUS=2, VMSPLIT_2G/HIGHMEM, fixed-regulator driver, SDHCI PXAV3 | fragment:1-60 | hardware identity, not firmware | Same silicon under Q7P01 — firmware version cannot change these. The only config-side hazard is downstream of A6 (without our tree, none of these device nodes exist to probe). | no | no |

## 4. Ranked hypotheses for "load → total silence" on Q7P01

**H1 — the appended DTB still does not reach the kernel (A6→A7→A9).** Best fit: identical signature
to Q7C07 attempt 1, a known mechanism, a fix that is image-verified but never silicon-verified, and a
*different firmware build* in between whose loader semantics nobody has measured. Consequence chain:
no appended tree → firmware tree (root compatible unknown on Q7P01; `olpc,xo-cl4`-only would match no
machine) → stop before print; or, if it somehow matches, no bootargs → no console, no root → headless
`rootwait`. Both branches produce exactly tonight's triad.

**H2 — kernel alive but headless (A2 + A11).** Requires the DTB to arrive but the fb base to be wrong
on Q7P01 (photo settles) and/or USB port power off. **Weakened by the absent heartbeat**: a living
kernel on our tree blinks gpio-10 within seconds of driver init. Keep alive only as a sub-case if the
heartbeat observation turns out shaky (LED visible? looked for minutes?).

**H3 — death in/before the decompressor on Q7P01 (A8).** Different load base, overlapping dev-firmware
reservations, or a loader that mangles the image. Produces the identical triad; indistinguishable from
H1 from outside. The earlier Android-ramdisk hang on this same machine is weak corroboration that
Q7P01's boot path behaves differently than Q7C07's.

**H4 — storage/root or second-core causes: effectively ruled out.** Both would show *text first*
(console up, then a rootwait panic or a core bring-up hang). No text was ever seen. `maxcpus=1` covers
the second core whenever our bootargs actually arrive.

## 5. What settles what (test plan — no new builds before these land)

| Test | Settles | Status |
|---|---|---|
| **T1 = O10 legacy stick** (stock 13.2.11 kernel via the stock handover, on Q7P01) — the decisive discriminator, already designed by A-75/X4 | If the stock kernel **prints**: Q7P01's handover + load path works for a known-good kernel → the fault is in **our** kernel/DTB (H1/H2) → X7's corrected tree and the no-appended-DTB test kernel become the next step. If it is **silent too**: the fault is the firmware/handover itself (H3-class) → escalate to the architect with the photos and the Android-hang data point. | owner action (O10), steps from the architect in chat |
| **T2 = X7's O10 dump** (`/proc/device-tree` tar + `dtc -I fs` from the stock OS on Q7P01) | A1, A2, A3, A5, A7: the Q7P01 tree's real memory reg, fb node, reserves, and **root compatible**; the full X7 diff list is §3 above | blocked on O10 |
| **T3 = the `.properties` photos** (A-74) | A1 + A2 (+ panel mode for A3) directly from the firmware side | **not in the repo** — the photos live in the owner/architect chat; the audit could not use them. Ask: please transcribe the two values (memory map, framebuffer base/format) into the O2/X7 record so X7 can diff against them, or confirm they match A1/A2. |
| **T4 = no-appended-DTB test kernel** (X7's proposal) | isolates the DTB handover from board assumptions: with the firmware's own tree the kernel must behave *differently* (match? bootargs? console?) — only interpretable once T2 reveals the Q7P01 tree's root compatible | propose under `ask` after this report (A-74); architect's call |

**Recommendation (for the `ask`):** build nothing new until T1 (O10) reports — it is the cheapest
decisive test, needs no build, and splits the hypothesis space in half. T2 arrives with the same stick
trip. Only then choose between the corrected-tree rebuild (if the Q7P01 tree differs from ours) and
the no-appended-DTB test kernel (if the handover is the suspect). This honors A-74's gate ("don't
build a new XO-4 kernel until X4 and X5 are reported") — X4 is built and preserved
(`a7b37ad5…`, smarty `output/sdimage-xo4-legacy-a7b37ad5/`), X5 is this report.

## 6. One-line answers to the three things A-74 asked of X5

1. **Every Q7C07 assumption in the DTS/fragment**: §3, rows A1–A14 (framebuffer base/format A2/A3,
   memory reg A1, ramoops A5, LED gpio A10, USB PHY/regulators A11, decompressor load address A8,
   plus the handover/machine-match/bootargs mechanism A6/A7/A9 that the task list did not name but
   the evidence points at hardest).
2. **How each could kill or silence the boot on Q7P01**: §3 column 5, ranked in §4 — the handover
   chain (A6/A7) fits tonight's signature best; the memory/fb assumptions (A1/A2) are the ones the
   owner's photos settle.
3. **The photos settle the first two**: flagged — they are not in the repo; request transcription (T3).