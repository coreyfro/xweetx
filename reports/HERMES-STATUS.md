# Hermes status

## Resume here

- **Instruction 32, state: working.** Items 1-3 DONE. Sugar RUNNING (jarabe.main pid 3977), bootid 92da58c0, lock = apps (mine, ttl 240).
- **Item 4: 5 of 6 done.** Calculate OK, Paint OK, Maze OK (action did NOT survive), Memorize FAILED (crash — zlib), TurtleBlocks OK (action DID survive). **Next: Chat (6/6).** Then item 6 report (reports/activities-wave1-attempt22-2026-12-10.md), then Instruction 33.
- **MEMORIZE FAILED — build gap (for architect):** crashes at startup ("Memorize failed to start."). Traceback: model.py:178 `zipFile.read(each)` -> **RuntimeError: Compression requires the (missing) zlib module**. BEETX Python build has NO zlib. The face.py speech patch DID work (espeak/Gst now a non-fatal log line), but zlib is a separate fatal crash. Fix = add zlib to the Python build (runtime dependency, allowed) + rebuild (attempt 23). Awaiting architect go-ahead; did NOT rebuild mid-instruction.
- **Maze finding:** resumes the SAME maze layout but RESETS the player to start — Down x3 action did NOT survive. Calculate + Paint + TurtleBlocks actions DID survive.
- **TurtleBlocks finding:** block stack (start -> forward 100) SURVIVED stop->resume (post vs resumed AE = 462 px of 1.08M = 0.04%).
- **Item 5 method:** 5a = xolaunch FOUND (window _SUGAR_BUNDLE_ID=bundle AND _NET_WM_PID != shell 3977). 5b = first frame whose PNG jumps from placeholder (~2-4 KB) to UI, cross-checked vs known UI size. xolaunch post-FOUND 30 s; timeout>=150. UI draws ~7-19 s AFTER the window maps.
- **Navigation:** F3 = zoom_home -> Home. Home icons (x,y): Calculate (605,270), Turtle (437,372), Chat (775,372), Paint (437,565), Maze (775,565), Memorize (605,665), Journal (600,522). Stop: Calculate (1118,27), Paint (1155,30), Maze (1120,35), TurtleBlocks (1120,30). Journal row-1 icon ~ (110,90). Error-dialog Stop ~ (600,590).
- **VERIFY:** xodump prints `bun=u'org...` — use `grep -cE "win=.*<Bundle>"`.
- **Tools committed (c636859):** tools/xo-xtest.py (shifted-symbol fix), tools/xolaunch.py. Both on .152.
- One question for the architect: memorize-zlib fix + rebuild (attempt 23) — do now / batch / defer?

## Status push — 2026-12-10 ~17:20 UTC — Item 4: TurtleBlocks (5/6) DONE; action survived resume

- **TurtleBlocks (org.laptop.TurtleArtActivity), attempt 22:**
  - 5a = **35.93 s** (click 1796917364.080 -> FOUND 1796917400.008, pid 8590, win 0x01000002).
  - 5b = **f_149 @ click+54.62 s** (32739 B, jumping from placeholder 3557 B at f_148 +54.05 s). The turtle-logo frames (3.5-4.1 KB) are the launcher placeholder (f_090 pre-FOUND confirms). Window mapped +35.93 s, first drawn +54.62 s (~18.7 s draw lag — the longest of the six).
  - Action: first drag (228,360)->(520,480) unexpectedly OPENED the block palette drawer; a second drag took the "forward" block from the palette (43,162) and **snapped it into the "start" block** -> program start -> forward 100 (pink `100` auto-attached). Verified on screen.
  - Memory: **VmRSS 58408 kB (~58.4 MB)**.
  - Stop (1120,30): closed. Resume from Journal (row 1 "TurtleBlocks Activity — Seconds ago", icon 110,91 -> pid 8942, SAME activity-id f691dd16...): **block stack SURVIVED** — post-resume vs post-action AE = 462 px of 1,080,000 (0.04%), essentially identical. UI re-draw took ~20 s after resume (splash 3708 B at +3 s, full 50412 B at +23 s).
  - Logs: org.laptop.TurtleArtActivity-1.log, -2.log CLEAN.
- **Calculate/Paint/Maze/Memorize: DONE** — detail in commits c636859 / a5c8d14 / 18402d5 / b37688f. Calculate launch 25.3/26.8 s, UI 41.4 s, equation 6*7=42 survived, RSS 41.6 MB. Paint launch 30.5/42.0 s, UI 46.0 s, line survived, RSS 59.7 MB. Maze launch 30.3 s, UI 38.0 s, player RESET (action did not survive), RSS 39.3 MB. Memorize FAILED (zlib), RSS N/A. All logs clean except Memorize's zlib Traceback.
- Next: Chat (6/6) — type-a-chat-line action, stop, resume, verify; then the item-6 report; then Instruction 33.
