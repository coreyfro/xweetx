# N49 Calculate — re-share after the silent drop + join walk (2026-12-31, ~06:20–06:58 PST)

**Row: Calculate. Status: share RE-ESTABLISHED and confirmed visible from B; join walk BLOCKED
(two attempts, rule 7). Not fixed — N49 is the table only; A-429 §6 no patch before the cause.**

## What happened
The 04:40 Calculate share (room `5e006b38…`) had silently dropped by ~06:20: A's Calculate window
had unmapped (process alive, no window on screen) and A's own avahi-browse showed 0
`_olpc-activity1`. This run re-established the share and measured it from both sides, then
attempted the A-432 §3 join walk.

## Timeline (guest clock is UTC; PST = UTC−8)
- ~06:20 — measured: A `_olpc-activity1` count 0 (from A's own browse); Calculate pid 681 alive but
  window unmapped; `shell.log` + `org.laptop.Calculate-1.log` hold only AT-SPI noise — **no recorded
  cause for the drop**.
- 06:30 — killed the orphaned Calculate (pid 681/682); F3 → Home; double-clicked the Calcular row
  (XTEST 250,88 — Home's list is not exposed in AT-SPI, row found by a dark-text band scan, y 75–100)
  → fresh Calculate **pid 5067, PPid 246 = jarabe.main** (same child path as the 04:40 share).
- ~06:41 — expanded the ActivityToolbar (XTEST click on the frame's activity-icon button at 80,28;
  toolbar strip 53→108 px). **Privado found at AT-SPI depth 8**, extents (533,53,53,55) — depth 4 is
  too shallow and had given a false "not present".
- 06:42 — clicked Privado (559,80) → **share palette opened** (verified by screendump ONLY — an AT-SPI
  client connection closes the transient popup). Palette body (535–692, 110–233); radios "Private"
  (≈556,198) and "Mi Neighborhood" (≈653,198, white cluster 645–661).
- **06:43:38** — clicked "Mi Neighborhood" (653,198) → **ShareButton → rosette** (shared UI state).
  New room **`30793f70caa69d9c5d1473a2bbd3b5c6b60f7559`**.
- 06:50 — **B's avahi confirms the share is live** (below): new room published, Alpha's presence → new room.
- 06:52 — B's F1 (Neighborhood) shows **Alpha (red person) + a Calculate badge beneath it**, a
  **standalone Calculate glyph**, and B itself (blue/green). The "constant black arrow" seen in earlier
  shots is the **mouse cursor** (confirmed by crop + vision).
- **06:54:21** — join attempt 1: XTEST click the standalone glyph (718,314) → **no Join palette**.
- **06:56:17** — join attempt 2: XTEST click the badge beneath Alpha (882,142) → **no Join palette**.
  Identical failure. No stale AT-SPI client on B (lesson b ruled out); pointer verified at the target.
- Per rule 7 (two attempts) the join walk was stopped. Not fixed, not worked around.

## Verification — B sees the re-share (decisive)
B's avahi-browse (`0650-n49-b-avahi-browse.txt`):
- `_olpc-activity1._udp`, host `xo-2.local` (169.254.46.1), TXT `activity-id=30793f70…`,
  `name=Actividad Calcular`, `type=org.laptop.Calculate` — **the NEW room, live**.
- `_olpc-activity1._udp`, same host, TXT `activity-id=5e006b38…`, `name=Actividad Calcular` —
  **the OLD 04:40 room, STILL published (stale)**.
- `_presence._tcp`, `nick=Alpha`, `olpc-color=#CC0000,#FCE94F`,
  **`olpc-current-activity-room=30793f70…`** — Alpha's presence now points at the new room.

## Findings
1. **The 04:40 "drop" was a window unmap, not an mDNS withdrawal.** The old room `5e006b38…` is still
   published alongside the new one. Between 04:40 and 06:20 A's Calculate window disappeared silently
   (logs: AT-SPI noise only) while its mDNS service lingered — the share service and the activity window
   are decoupled.
2. **A's own avahi-browse is unreliable for its own records.** A's browse returned 0 `_olpc-activity1`
   and only Bravo's presence (no Alpha, empty `olpc-current-activity-room`) even while B saw Alpha's
   service + presence fine. The earlier "share dropped" reading taken from A's side was therefore a
   measurement artifact; **B-side avahi is the authoritative cross-check.**
3. **Join walk blocked: XTEST clicks on B's mesh ActivityIcons do not open the Join palette** (two
   attempts, two distinct targets, identical result). The source says a click on the `_ActivityIcon`
   opens a Palette whose "Join" item calls `misc.launch(bundle, activity_id=…)`
   (`jarabe/desktop/meshbox.py`: palette built ~l.60–128, "Join" item l.89,
   `__palette_item_clicked_cb` l.128). XTEST clicks *do* open Sugar palettes on A's activity toolbar
   (proven this run: ActivityToolbar expand, share palette, share click), so the blocker is specific to
   the mesh/canvas icon event handling — cause not established; left alone per rule 7 / A-429 §6 / rule 12.
4. The stale old room means B's mesh draws **two** Calculate glyphs; which (if either) is joinable was
   not resolvable by click.

## Method lessons (for the bench)
- **No AT-SPI query between a click that opens a transient popup and the verification screendump** — an
  AT-SPI client connection closes popups like the share palette (lesson g).
- **Depth-8 AT-SPI dumps** for ActivityToolbar-page widgets (Privado sits at depth 8; depth 4 gives a
  false "not present").
- **Guests are BusyBox**: no `timeout` (silent failure → bogus zeros; use host-side timeout +
  background/kill), no `sftp-server` (scp fails; use `ssh "cat >"`).
- Home view's activity list is not in AT-SPI → interact by XTEST pixel coords (locate rows by a
  dark-text band scan).
- Pixel/color analysis of the lossless PPM (not vision) for icon identification; vision coordinates were
  unreliable twice (icon x off by ~200 px).

## Evidence (this dir)
- `0642-n49-a-share-palette-open.png` — A, share palette open (Privado + two radios).
- `0644-n49-a-calculate-shared-rosette.png` — A, ShareButton rosette after "Mi Neighborhood".
- `0652-n49-b-f1-alpha-calculate-badge.png` — B's F1: Alpha + Calculate badge + standalone glyph + B.
- `0654-n49-b-join-attempt1-no-palette.png`, `0656-n49-b-join-attempt2-no-palette.png` — join attempts, no palette.
- `0650-n49-b-avahi-browse.txt` — B's avahi (new room + stale old room + Alpha's presence → new room).
- Prior: `0440-*` (the 04:40 share-leg measurements; see its A-432 banner).

## Table row status (N49)
- **Calculate**: share re-established + confirmed visible from B (mDNS + presence). Join + the A-429 §3
  equation test (`2+3` / `=`) **blocked** at the Join palette (finding 3). Row incomplete pending the join.
- Paint / TurtleBlocks / Memorize / Read: not attempted this run — they would hit the same join blocker
  (finding 3 is below the activity type, so it is not per-activity).