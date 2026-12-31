# N49 — Memorize: hover-join WORKS; board renders EMPTY on B (reproduces 12-30)

Run of 2026-12-31, ~08:50–09:26 PST, agent (Pi 5) → smarty → VM pair.
Guests: **A** = port 2246 (jarabe pid 5067, already sharing Calculate room `30793f70…` from the 08:15 test), **B** = port 2247 (jarabe pid 4680, joined to Calculate).
Method: the proven **hover-join** technique (A-434 §3). Screenshots via `/tmp/n49-shot.sh` on smarty; input via `/tmp/xtest-run.sh` (BusyBox `sh`, `move X Y` + `click`); AT-SPI via `/tmp/atspi-run.sh`.

> Note on file names: the later `n49-mem-*-09xx/10xx.png` labels ran ahead of the real
> clock during the session (VMs are UTC, agent PST). The **file sequence** below is the
> authoritative order; treat the numeric suffixes as approximate.

---

## 1. Launch Memorize on A  ✓

- F3 on A → Home view (`n49-mem-home-0900.png`): 9 activities incl. **Memorizar**, Leer, TortuBlocks.
- Double-clicked the Memorizar cell (113,341,329,54) at **(277,368)** →
  **Memorize launched: pid 8314, `activity.MemorizeActivity`**.
- Board: **4×4 grid, 16 cards, all face-up** — top two rows "1", bottom two rows "2"
  (`n49-mem-launched-0900.png`). Toolbar initially collapsed.

## 2. Share button + palette on A  ✓

Memorize's ActivityToolbar starts collapsed (one row, leftmost button **(54,0,53,53)**).

- Clicked leftmost toolbar button (move 80,26 + click) → toolbar expanded, **ShareButton
  "Privado" appeared at (533,53,53,55)**.  [`n49-a-mem-dump-0905.txt` is the pre-expand dump]
- Clicked ShareButton (center **559,80**) → **share palette opened at (533,108,162,129)**,
  header "Privado", **two unlabeled radio buttons at (548,172) and (627,172)**.
  [`n49-mem-palette-0920.png`, `n49-a-mem-palette-0920.txt`]
- Palette stayed open across two AT-SPI dumps (byte-identical 32,715 B shots at 0920/0925) —
  the 0658 "AT-SPI closes the palette" lesson did **not** bite here.

## 3. Shared to the neighborhood  ✓ (avahi-confirmed)

- Per the 0658 Calculate geometry (right radio = "Mi Neighborhood"), clicked the **right**
  radio, center **(653,198)**. Palette closed (`n49-mem-shared-0930.png`).
- **Confirmed on B's avahi** (`b-avahi-memorize-service.txt`): a NEW `_olpc-activity1._udp`
  service appeared —
  `instance/room = 4630015521a4305b9cfef7ccdeb2d0a7f22f18ce`,
  TXT `name=Actividad Memorizar`, `type=org.laptop.Memorize`,
  `room=46300155…`, `color=#CC0000,#FCE94F` (Alpha's mDNS colour).
  (The `_clique._udp` presence record also carries `olpc-current-activity-room=46300155…`, `nick=Alpha`.)
- Memorize's **room id == activity-id == `46300155…`** (unlike Calculate, where they differed).

## 4. B's Neighborhood view — finding the badge without vision  ✓

- F1 on B (`n49-mem-f1-0935.png`). Vision positions are unreliable (~200 px error), so the
  badge was located by **pixel-clustering Alpha's mDNS colours (#CC0000/#FCE94F)** on the
  lossless PPM (`cluster.py`, connected components):
  - **Alpha person icon** at (57,362–379) — mesh had relaid out to the LEFT this run.
  - **3×3 grid-of-squares badge directly below it, bbox (43–73,400–429), centroid (58,414)**
    = the **Memorize** badge. Vision crop confirmed: "board of cards/tiles (memory matching),
    NOT a calculator keypad, no display bar / operator keys."
  - Two thin bars at (879,129) and (715,301) = the Calculate badge + stale glyph
    (matching 0815's old positions 882,143 / 717,315).

## 5. Hover-join from B  ✓  (third activity through the hover technique)

- **Hovered** the pointer over the Memorize badge (move 58,414), waited ~3 s, **no click** →
  join palette opened. Pixel-measured dark bbox **(59,415)–(265,529)** (207×115).
  [`n49-mem-hover-mem-0945.png`]
- Palette content (vision): title **"Memorize"**, subtitle **"Actividad Memorizar"**, the 3×3
  grid icon, and a **"Join"** button (play icon + text) at the **bottom-left**.
  White-pixel analysis put the Join band at (59,472)–(128,529); vision agreed ≈(95–100,500).
- **No AT-SPI was run while the transient palette was open** (lesson g).
- Clicked **Join at (97,500)** → **B launched Memorize:**
  `pid 5791  python3 /usr/bin/sugar-activity3 activity.MemorizeActivity -b org.laptop.Memorize -a 4630015521a4305b9cfef7ccdeb2d0a7f22f18ce`
  — the **room id** is the `-a` argument. B's AT-SPI tree confirms
  `frame|Actividad Memorizar|(0,0,1280,800)` alongside the old Calcular frame.
  [`b-mem-state-1005.txt`]

## 6. State sync: board EMPTY on B  ✗  (reproduces the 12-30 note)

- After joining, **B's Memorize window renders an empty grey canvas — no cards**
  (`n49-mem-joined2-1000.png`, `n49-mem-b-now-1010.png`). The bottom frame bar shows the
  **Alpha / Bravo participant display** (both peers connected) — same shape as the 12-30
  observation.
- A's board is fully rendered (16 face-up cards, `n49-mem-a-now-1010.png`).
- **State-move attempt:** clicked a card on A (bottom-left "2" at (382,657), per the AT-SPI
  drawing-area extents). A's board did **not** change — the cards are already face-up, so the
  click only moved the cursor (`n49-mem-a-flip-1015.png`). **B's screen was byte-identical
  before/after (19,602 B)** — nothing reached B (`n49-mem-b-afterflip-1015.png`).
- **Verdict: the shared board state does NOT sync to B.** B joins (window opens, participants
  connect) but its board stays empty. This reproduces the 12-30 "board empty on B" finding on
  the fresh VM pair with the hover-join technique.
- Caveat: A's board was in an all-revealed state (every card face-up), so a card click could not
  produce an incremental change to test further. A cleaner test would restart the game on A
  ("Reiniciar Juego") and watch B — not done this run.

## 7. Not done: members + tubes walk

`tools/n49-walk.py` (members+tubes as `olpc` on each guest) was **not** captured this run —
the old `Group` DBus methods return `UnknownMethod` on this build, and the walk needs a
different approach. It remains uncaptured for **every** activity. Membership is confirmed
indirectly: the avahi share service + B's join (pid 5791) + the Alpha/Bravo participant bar.

---

## N49 table row — Memorize (this run)

| col | result |
|---|---|
| Share btn on A | **✓** toolbar leftmost (54,0,53,53) → ShareButton "Privado" (533,53,53,55) → palette (533,108,162,129) → radios (548,172) Private / (627,172) Mi Neighborhood; clicked Mi Neighborhood (653,198) |
| Visible in B's Neighborhood | **✓** B avahi sees `_olpc-activity1` room `46300155…` (`name=Actividad Memorizar`, `type=org.laptop.Memorize`); badge = 3×3 grid at (58,414) under Alpha |
| Join (members+tubes) | **✓ join** via hover technique (badge (58,414) → palette → Join (97,500) → B pid 5791, room `46300155…`); **members+tubes walk NOT captured** (Group DBus `UnknownMethod`) |
| State moves A→B | **✗ board empty on B** (reproduces 12-30); A's all-revealed board + card click produced no change, B byte-identical |

## Evidence files (this dir)

- `n49-mem-home-0900.png` — A Home view (Memorizar cell).
- `n49-mem-launched-0900.png` — A Memorize board (4×4 face-up, 1s/2s).
- `n49-a-mem-dump-0905.txt` — A AT-SPI pre-expand (collapsed toolbar, 16 card drawing areas).
- `n49-mem-palette-0920.png` / `n49-mem-palette-check-0925.png` — A share palette open (32,715 B, identical → stayed open).
- `n49-a-mem-palette-0920.txt` — A AT-SPI of the open palette (radios 548,172 / 627,172).
- `n49-mem-shared-0930.png` — A after clicking Mi Neighborhood (palette closed).
- `b-avahi-memorize-service.txt` — **B avahi: Memorize share service + TXT (room 46300155…).**
- `n49-mem-f1-0935.png` — B Neighborhood view (Alpha + badges).
- `n49-mem-hover-mem-0945.png` — **B join palette open ("Memorize" / "Join").**
- `b-mem-state-1005.txt` — **B AT-SPI: `frame|Actividad Memorizar` open (join confirmed).**
- `n49-mem-joined2-1000.png` / `n49-mem-b-now-1010.png` / `n49-mem-b-afterflip-1015.png` — **B empty board (19,602 B, byte-identical).**
- `n49-mem-a-now-1010.png` / `n49-mem-a-flip-1015.png` — A board (unchanged by card click).
- `n49-mem-base-0850.png` / `n49-mem-base-0850-b.png` — baselines (both on joined Calculate).

## Next for N49

- **Read** and **TurtleBlocks** remain (hover-join is the proven method).
- The **members+tubes walk** is still uncaptured for all activities — needs a non-`Group`-DBus approach.
- Optional stronger Memorize state test: "Reiniciar Juego" on A, watch B.