# N58(d) — Write sharing leg: two v02share VMs, content relay PROVEN both directions

cron-2100 run, 2026-12-24 ~20:55–21:50 PST. Sole worker (no `.hermes-live`).
Image under test: `sdimage-v02share-n58-8e76b0f1/` on smarty — `beetx-v02share-xo1.img`,
sha256 `8e76b0f12c6d6d5159b509205879ab1141b948d9cb905053874099630d0a31a2`, 2,017,460,224 B.
Preserved artifact; the harness copies it into work dirs, the original is never written.

**Verdict: N58(d) PASSES.** Shared editing works end-to-end on the v02share image: text typed
on one VM appears, glyph-for-glyph, on the other — in both directions, at pixel level. The N48
negative of 2026-12-23 ("local echo works on each side; the remote side never sees the text")
is overturned: the transport was healthy (N46/N48), and the content path now delivers.

## 1. Setup

| | VM A | VM B |
|---|---|---|
| mgmt SSH port | 2252 (qemu pid 517711) | 2253 (qemu pid 517649) |
| LAN socket | 4447 (shared bridge) | 4447 |
| guest kernel | 6.18.68-olpcmodern | 6.18.68-olpcmodern |
| Write Activity | pid 3628, VmRSS 67,976 kB | pid 3287, VmRSS 66,404 kB |
| Write aid | `d0686d927ade132978535df430c89ead959b6ef5` | same aid |

Harness: `~/n58-vmharness.sh` on smarty (n46 lineage; work dirs `n58-vm-a/b`). Both guests were
already up (~64 min) when this run resumed the mid-test N58(d); tools (`xo-xtest.py`,
`click_xy.py`, `d36-tree.py`, `atspi-states.py`, `tp-probe.py`, `d67-tools/session_env.py`)
were recopied from the live N46 guest and sha256-verified on both ends.

In-guest facts (both sides, read-only):

- `/usr/lib/abiword-3.0/plugins/collab.so` — **554,308 B** (the only module v02share adds over
  v02chat; `libdbus-glib-1.so.2.3.6`, 201,980 B, was already in the v02chat config per N58(a)).
- Telepathy tubes: `CHANNELS-FOUND=3` both sides; `MucTubesChannel1` and
  `DBusTubeChannel_1_9693492` present on both; `GetMembers = ['1','2']` on both.
- Write process: `python3 /usr/bin/sugar-activity3 AbiWordActivity.AbiWordActivity -b
  org.laptop.AbiWordActivity -a d0686d92…` (found via `collab.so` in `/proc/<pid>/maps`).

## 2. Method — vision-free pixel forensics

The vision backend is down (inference moved to luthic), there is no OCR on the Pi or smarty,
and the AbiWord canvas is a drawing area exposing **no** AT-SPI Text interface (three script
iterations confirmed: `get_text`/`get_editable_text`/`get_text_at_offset` all dead-end). So the
N48 06:30 protocol was executed with ImageMagick pixel forensics instead of vision:

1. controlled XTEST typing (unique marker strings), 12 s settle,
2. `screendump` baselines + a no-typing noise pair (+5 s) for the blink/caret floor,
3. full-frame `compare -metric AE` diffs with `-trim` bounding boxes,
4. per-line ink-mask extraction, glyph-cluster decomposition, and **shift-aligned IoU** of the
   dark-pixel masks between the two sides,
5. ASCII rendering of the diff regions to read the glyph shapes with no vision model.

## 3. Control run (21:09–21:10 PST): A types, B receives

- Baselines `ctl-A1` / `ctl-B1`; noise pair `ctl-A2` / `ctl-B2` (+5 s, no typing).
- **Noise floor:** A1vsA2 = **0 px**; B1vsB2 = **58 px** (2×13 box — caret blink).
- Typed **`zzqcharlie9xray`** on A (click 640,400 → type → Return), waited 12 s, post shots
  `ctl-A3` / `ctl-B3`.
- A1vsA3 = **1,503 px** (187×83 @ 171,308) — local echo on A: line 2 appeared (184 px wide,
  14 glyph clusters), caret moved to line 3.
- B1vsB3 = **1,396 px**; changed region **186×29 @ (38,114)** — a full text line appeared on B
  where none existed (signal ≈ 24–26× the noise floor).

**A→B relay PROVEN:** A's new line vs B's new line — same width (184 px), the **same 14 glyph
clusters at the same x positions**, shift-aligned **IoU = 0.9755** (dy=0, dx=0). ASCII glyph
read: `z z q c h a r l i e 9 x [ra] y` = **`zzqcharlie9xray`** (15 chars; one cluster merge).

**20:30 content also proven:** A's line 1 and B's pre-test line are the same string — both
119 px, identical 8-cluster structure, shift-aligned **IoU = 0.9936** (dy=1, dx=0). That line is
`zzqalpha1`, typed on A at 20:30 by the earlier partial run's driver (`/tmp/ta.sh`); it had
already relayed to B before this run started. **Correction (architect, A-258):** this section first said that B's 20:30 line `zzqbravo2` left no trace. It did: it is
line 2 on both sides in the baselines `ctl-A1` and `ctl-B1`, so B→A had already worked at 20:30. That makes
`zzqcharlie9xray` line 3 and `zzqdeltawhit3` line 4 of the document; read the line numbers in sections 3 and 4 that way.

## 4. B types, A receives (21:19 PST)

- Typed **`zzqdeltawhit3`** on B (click 640,300 → type → Return), waited 12 s: `ctl-B4`
  (local echo) and `ctl-A5`.
- A3vsA5 = **1,336 px**; changed region **164×56 @ (171,363)** — a new line appeared on A
  (line 3, below the relayed `zzqcharlie9xray`).
- B3vsB4 = 1,344 px total; ≈1,113 px of it is the text-line region (x=32..223, y=128..191),
  the rest is click-position artifacts + antialiasing (see §6).

**B→A relay PROVEN:** A's new line (163 px, 12 clusters) vs B's new line (161 px):
shift-aligned **IoU = 0.9276** (dy=0, dx=-2). ASCII glyph read:
`z z q d e l t [aw] w h i t 3` = **`zzqdeltawhit3`** (13 chars; cluster merges).

## 5. Size and memory (N58(d) report items)

- **Size added by v02share over v02chat:** `collab.so` **554,308 B** — the only new module
  (dbus-glib 201,980 B was already in the v02chat config, N58(a)).
- **Write memory with collab active** (shared doc open on both sides): VmRSS **67,976 kB** (A)
  and **66,404 kB** (B) — ~66 MB per side, measured via `/proc/<pid>/status` after the test.

## 6. Artifacts noted (none affects the verdict)

- Two ~20-px symmetric arrow-shaped marks on B at the XTEST click coordinates (640,300) and
  (640,400) in `ctl-B4` — one dark, one faint; cosmetic click-position artifacts, not text.
- AbiWord renders the insertion caret at paragraph height (a tall bar at the line's left
  margin) on A — a rendering quirk of this build; it polluted naive line-masks and is why the
  comparison uses shift-aligned IoU over tight ink bboxes.
- The canvas crop used early in the analysis (y≥130) clipped the relayed line on B (which sits
  at y≈117–137); all quoted numbers are from full-frame diffs.

## 7. Files

- This dir: `ctl-A1.png` (A baseline), `ctl-A3.png` (A after A-typing), `ctl-B1.png` (B
  baseline), `ctl-B3.png` (B after A-typing — the relayed line), `ctl-B4.png` (B local echo),
  `ctl-A5.png` (A after B-typing — the relayed line), `diff-B-full.png` (B1vsB3 changed
  pixels), `diff-BA.png` (A3vsA5 changed pixels).
- Raw PPMs on smarty: `~/n58-vm-a/shots/` (ctl-A1..A3, ctl-A5), `~/n58-vm-b/shots/`
  (ctl-B1..B4), plus the earlier 20:00-run shots (`n58-a-*`, `n58-b-*`).
- Driver scripts: smarty guests' `/tmp/ag.sh /tmp/ta.sh /tmp/bj3.sh /tmp/tb.sh /tmp/ev2.sh
  /tmp/evb2.sh` (20:00 run); this run's typing via `/root/tools/xo-xtest.py` on both guests.
- Noise/control diffs and all intermediate masks: Pi
  `~/.hermes/cache/scratch/n58/ctl/` (pruned with the scratch dir after 24 h).