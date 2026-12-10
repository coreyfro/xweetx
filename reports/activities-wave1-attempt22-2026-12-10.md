# Activities wave 1 — attempt 22 (2026-12-10)

Instruction 32, item 6. The six reference activities on the attempt-22 modern-Sugar tree
(XO-1 @ 192.168.3.152, chroot `modern`), each tested for: launch, one action, Stop by the
toolbar button, resume from the Journal, and whether the action survived. Launch timing per
item 5. Environment: XO-1 (i586 Geode LX, 256 MB, no SSE), BEETX attempt-22 tree, modern
Sugar (0.122 / Python 3.14 / GTK 3, no OpenGL), Sugar shell jarabe.main pid 3977, bootid
92da58c0.

## Method (item 5)

- **5a — launch to the activity's own window:** `tools/xolaunch.py` polls X for a window with
  `_SUGAR_BUNDLE_ID = <bundle>` AND `_NET_WM_PID !=` the Sugar shell's pid (3977). Time =
  click → FOUND. Post-FOUND capture 30 s; timeout ≥ 150 s.
- **5b — first non-placeholder frame:** per-frame `xwd` captures; the first frame whose PNG
  size jumps from the launcher placeholder (~2-4 KB) to the activity UI, cross-checked against
  the known stable UI size. The UI draws ~7-19 s AFTER the window maps.
- **Action / Stop / resume:** one representative interaction per activity; Stop = toolbar stop
  button (≈1120,30); resume = the Journal entry; persistence = post-resume capture compared to
  post-action (AE) / state inspection.

## Results

| # | Activity | Bundle | 5a launch | 5b first UI frame | Action | Resume / persistence | RSS | Logs |
|---|----------|--------|-----------|-------------------|--------|----------------------|-----|------|
| 1 | Calculate | org.laptop.Calculate | 25.3 / 26.8 s | 41.4 s | typed `6*7=` → `42` | equation+result **survived** | 41.6 MB | clean |
| 2 | Paint | org.laptop.Paint | 41.96 / 30.53 s (noisy) | 46.0 s (relaunch) | drew a horizontal line | line **survived** | 59.7 MB | clean |
| 3 | Maze | org.laptop.Maze | 30.3 s | 38.0 s | moved Down ×3 | **saved as designed** — maze layout persisted, player reset to start (upstream design) | 39.3 MB | clean |
| 4 | Memorize | org.laptop.Memorize | — (crashed) | — (game UI never drew) | N/A | **FAILED** — startup crash (missing zlib) | N/A | zlib Traceback |
| 5 | TurtleBlocks | org.laptop.TurtleArtActivity | 35.93 s | 54.62 s | snapped `forward 100` into `start` | block stack **survived** (AE 0.04%) | 58.4 MB | clean |
| 6 | Chat | org.laptop.Chat | 26.63 s | 44.52 s (stable 48.77 s) | typed a chat line | entry field **inert offline** (expected); resumed cleanly | 43.0 MB | clean |

## Per-activity notes

- **Calculate:** tight launch variance (25-27 s across two launches). First UI frame 41.4 s
  (~14.6 s draw lag). The equation `6*7 = 42` persisted across Stop → resume.
- **Paint:** high run-to-run launch variance (first 41.96 s, relaunch 30.53 s). The first
  launch's 5b was MISSED (the 60 s capture window cut at FOUND+16.5 s, still placeholder) →
  relaunched with a wider window; relaunch 5b = f_122 @ +46.00 s (10518 B, from placeholder
  3302 B), settling to stable 8889 B. The horizontal line persisted.
- **Maze — SAVED AS DESIGNED, not a failure.** Upstream `write_file` (activity.py:276) persists
  the maze definition (seed, size, risk, finish time), NOT the player's position. On resume the
  same maze layout is restored but the player is back at the start — that is upstream behaviour,
  so the Down×3 movement not persisting is expected. The maze persisting (two resumed captures
  6 s apart pixel-identical, 14278 B == pre-action initial; post-action was 16041 B) = a pass.
- **Memorize — FAILED on attempt 22 (build gap, not an activity bug).** Crashed at startup:
  `model.py:178` reads the game data through Python `zipfile` → `RuntimeError: Compression
  requires the (missing) zlib module` (the BEETX Python build had no zlib); exited status 1
  (pid 8256). Sugar showed "Memorize failed to start." The earlier face.py speech fix (espeak/
  Gst) DID work (now a non-fatal log line), but zlib is a separate fatal crash. **Fixed in
  attempt 23** (Instruction 34, commit a352f8f: `BR2_PACKAGE_PYTHON3_ZLIB` +
  `BR2_PACKAGE_PYTHON3_DECIMAL` in the fragment; the probe imports zlib and _decimal and does a
  zlib compress round-trip). Re-test queued for attempt 23.
- **TurtleBlocks:** longest draw lag (~18.7 s). First drag opened the block palette; second drag
  snapped `forward 100` into `start`. The block stack survived Stop → resume (post vs resumed
  AE = 462 px of 1,080,000 = 0.04%).
- **Chat:** the message entry field is **inert offline** — placeholder "You must be connected to
  a friend before starting to chat." Click + type "hello" twice → AE=0 (no change). EXPECTED:
  v0.1 is Chat-without-sharing (no friends/connection), so a chat line cannot be typed. An
  empty/offline session still creates a Journal entry; resume restored the same empty UI (window
  mapped ~12 s, faster than the 26.6 s cold launch), timestamp advanced (10h54m → 11h6m). Logs
  clean ("Normal successful completion" for both pids).

## Summary

- **5 of 6 activities passed** (Calculate, Paint, Maze, TurtleBlocks, Chat). **Memorize failed**
  on attempt 22 from the missing-zlib build gap — fixed in attempt 23 (re-test pending).
- **Action persistence:** Calculate (equation), Paint (line), TurtleBlocks (block stack) all
  survived Stop → resume. Maze saved-as-designed (maze persists, player resets — upstream). Chat
  entry field inert offline (expected for Chat-without-sharing).
- **Launch timing (5a):** 25-42 s (Calculate tightest 25-27 s; Paint noisiest 30-42 s; Chat 26.6 s;
  Maze 30.3 s; TurtleBlocks 35.9 s). **First UI frame (5b):** 38-55 s (UI draws ~7-19 s after the
  window maps).
- **Memory (RSS):** 39-60 MB per activity (Paint highest 59.7 MB, TurtleBlocks 58.4 MB; Maze
  lowest 39.3 MB) — comfortably within the 256 MB XO-1 budget.
- **Logs:** clean for all five that ran; only Memorize's zlib Traceback (fixed in attempt 23).

## For the architect

- Memorize attempt-23 re-test is queued (Instruction 34 items 2-3) after the attempt-23 build.
- Maze recorded as saved-as-designed per Instruction 34 (write_file saves the maze, not the
  player) — not a failure.
