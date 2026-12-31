# N49 Calculate — JOINED, and the shared state moves both ways (2026-12-31 ~08:15 PST)

**This unblocks the whole N49 table.** The join blocker of 06:54/06:56 is resolved:
the architect's hover technique (A-434 §3) worked on the **first attempt**.

## What was done, in order

1. **Baseline** of B's Neighborhood under F1 (`0757` baseline, mesh view). Alpha's person
   icon at **(882,102)**, the shared Calculate badge beneath it at **(882,143)** — found by
   pixel-clustering on Alpha's own mDNS colours `#CC0000` / `#FCE94F`, **not** by vision
   (vision placed Alpha ~200 px off, again). The standalone keypad at (717,315) is the old
   04:40 room — left alone, per A-434 §4.
2. **Hover, no click** (A-434 §3): moved the pointer to (882,142), moved away to (400,400),
   then back, waited 3 s, screendump. **The palette opened by itself** — shot grew
   9 954 → 15 142 bytes; dark palette bbox x 891–1072, y 151–257, with a divider and two
   rows. This confirms `palettewindow.py`: pointer rest → `MouseSpeedDetector(200,5)` →
   `_mouse_slow_cb` → `_palette_do_popup()`. No click was sent, so nothing toggled it shut.
3. **One click on "Join"**: the Join row sat at y 224–240, bright pixels x 901–952 →
   clicked **(926,232)**. B's Calculate launched: **pid 4680** with
   `-a 30793f70caa69d9c5d1473a2bbd3b5c6b60f7559` (the room id in argv). The window shows the
   shared session ("All equations" pane). Shot grew to 47 197 bytes.
4. **Channel walk on both** (saved `0758`/`0759` walks): both A and B hold
   `DBusTubeChannel_2_299038835` with `TargetID=30793f70…`. A's copy is `Requested=True`,
   `TargetHandle=2`; B's is `Requested=0` — the tube is established between them. A also still
   holds the old room's channel (`5e006b38…`, the 04:40 share) alongside the new one.
5. **Members**: the old-style Telepathy `Group` methods (`GetMembers`,
   `GetLocalPendingMembers`, …) return **UnknownMethod on this build** — the Salut tube
   channel declares the `Group`/`Tube` interfaces but does not implement those methods. So the
   member list cannot be read that way; the tube's presence on both sides plus the live state
   sync below is the join proof. (Recorded, not chased — measurement only.)
6. **`2+3` and `=` on A** (A-429 §3 / A-434 §6): cleared the entry (Vaciar), then clicked the
   on-screen keypad **2 (202,648) → + (476,528) → 3 (339,648) → = (613,755)**. A's list shows
   the red row **`2+3` = 5**, no error.
   - Note: the first attempt typed `2+3` by keyboard and pressed the `=` **key**, which appended
     a stray `=`; committing `2+3=` gave "Error at '2', position: 0 / Error de procesamiento".
     The clean on-screen-keypad `2+3` + `=` button evaluated fine. The parse error was the
     stray `=`, not a sync fault.
7. **Look at B**: B's list shows the red row **`2+3` = 5** — **A's equation arrived on B.**
8. **The other way round**: clicked B's keypad **4 (65,528) → + (476,528) → 5 (202,528) →
   = (613,755)** → B's list shows the blue row **`4+5` = 9**. **A's list now shows BOTH**:
   red `2+3`=5 and blue `4+5`=9. B's list shows both too (blue `4+5`=9, red `2+3`=5).

## The finding

**Calculate's shared state moves, in both directions, colour-coded by owner.**

| machine | equations pane |
|---|---|
| A (Alpha, sharing, red `#CC0000`) | red `2+3`=5 (own) + blue `4+5`=9 (from B) |
| B (Bravo, joining, blue) | blue `4+5`=9 (own) + red `2+3`=5 (from A) |

Each equation renders in the colour of the participant who typed it, on **both** screens.
This is exactly what A-429 §3 asked for ("B must show it in the list on the right. Then the
other way round.") — and it is now shown.

## Columns of the N49 Calculate row now measured

1. Share button exists — **yes** (06:43 share flow).
2. B sees it in the Neighborhood — **yes** (Alpha + Calculate badge under F1).
3. Join completes — **yes** (hover technique; B's Calculate opened with the room id).
4. Members + tube — **tube yes** on both sides; member list not readable via the old Group
   methods on this build (UnknownMethod) — recorded.
5. Shared state moves — **yes, both ways** (`2+3`=5 A→B; `4+5`=9 B→A).

## Method notes for the next activities (Memorize, Read, TurtleBlocks)

- **Hover, don't click, the shared icon** — rest the pointer ~200 ms+ and the palette opens;
  then one click on "Join". (A-434 §3, confirmed.)
- **Find icons by pixel colour, not vision.** Alpha's colours `#CC0000`/`#FCE94F` cluster
  tightly; vision was ~200 px off again.
- **Screens are 1280x800 depth 24** (not the 1200x900 `tools/xgrab.py` assumes). Guest grabber
  `/tmp/xgrab-vm.py` reads geometry via `XGetGeometry`.
- **D-Bus probes must run as `olpc`** from a world-readable path (`/tmp/…`, chmod 644 — the
  root umask is 077), with the live bus address read from `/proc/<jarabe-pid>/environ`
  (`/root/session.env` is stale on B). Root is refused by the session bus policy.
- **Keypad coordinates (Calculate, both VMs, same window position):**
  Vaciar (613,408); row2 7(65,408) 8(202,408) 9(339,408); row3 4(65,528) 5(202,528) 6(339,528)
  +(476,528) −(613,528) ((750,528); row4 1(65,648) 2(202,648) 3(339,648) ×(476,648) ÷(613,648)
  )(750,648); row5 0(134,755) .(339,755) =(613,755). Entry box x 24–801, y 180–252.
- **Room id** for this session: `30793f70caa69d9c5d1473a2bbd3b5c6b60f7559` (A's share).

## Files

- `0758-n49-b-walk-joined.txt`, `0759-n49-a-walk-joined.txt` — channel walks after join.
- `0759-n49-b-group.txt` — Group/Tube interface probe (UnknownMethod on the old methods).
- `0800-n49-b-hover-palette-open.png` — the palette opened by hover alone.
- `0810-n49-b-joined-calculate-window.png` — B's Calculate window after the Join click.
- `0812-n49-a-after-2plus3-equal.png` — A after `2+3` `=`.
- `0813-n49-b-shows-a-equation-235.png` — B showing A's `2+3`=5.
- `0815-n49-a-panel-both-equations.png`, `0815-n49-b-panel-both-equations.png` — both panes
  with both equations, colour-coded.