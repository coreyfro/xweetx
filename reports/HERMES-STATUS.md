# Hermes status

## Resume here

- **Instruction 32, state: working.** Items 1-3 DONE (sweep 0b43d00; attempt 22 FRESH built+loaded on .152, tree verified; glib-compile-schemas present). Sugar RUNNING (jarabe.main pid 3977), bootid 92da58c0, lock = apps (mine, ttl 240).
- **Item 4: Calculate (1/6) OK, Paint (2/6) OK, Maze (3/6) OK-but-action-didnt-survive, Memorize (4/6) FAILED (crash).** **Next: TurtleBlocks (5/6), then Chat (6/6).** Push after each. Then item 6 report (reports/activities-wave1-attempt22-2026-12-10.md), then Instruction 33.
- **MEMORIZE FAILED — build gap, flagged for architect:** Memorize crashes at startup ("Memorize failed to start."). Traceback: model.py:178 `zipFile.read(each)` -> zipfile -> **RuntimeError: Compression requires the (missing) zlib module**. The BEETX Python build has NO zlib. The face.py speech patch DID work (espeak/Gst is now a non-fatal log line), but zlib is a separate fatal crash. Fix = add zlib to the Python build (a runtime dependency — allowed per rules) + rebuild (attempt 23). I can investigate/implement the recipe change on the architect's go-ahead; did NOT rebuild mid-instruction.
- **Maze finding:** resumes the SAME maze layout but RESETS the player to start — the Down x3 action did NOT survive (two resumed captures pixel-identical, 14278 B == pre-action). Calculate (equation) + Paint (line) DID survive. Maze persists the maze, not player progress.
- **Item 5 method:** 5a = xolaunch FOUND (window _SUGAR_BUNDLE_ID=bundle AND _NET_WM_PID != shell 3977). 5b = first frame whose PNG jumps from placeholder (~1.8-3.5 KB pulsing icon) to UI, cross-checked vs the known UI size. xolaunch post-FOUND window 3->20->30 s; use timeout>=150. UI draws ~7-16 s AFTER the window maps.
- **Navigation:** F3 = zoom_home -> Home from any view (keyhandler.py:44). Home icons (x,y): Calculate (605,270), Turtle (437,372), Chat (775,372), Paint (437,565), Maze (775,565), Memorize (605,665), Journal (600,522). Stop: Calculate (1118,27), Paint (1155,30), Maze (1120,35). Journal row-1 icon ~ (110,90-100). Error-dialog Stop ~ (600,590).
- **VERIFY:** xodump prints `bun=u'org...` — use `grep -cE "win=.*<Bundle>"`.
- **Tools committed (c636859):** tools/xo-xtest.py (shifted-symbol fix), tools/xolaunch.py. Both on .152.
- No open questions for the owner. One for the architect: memorize-zlib fix + rebuild (attempt 23) — go / batch / defer?

## Status push — 2026-12-10 ~16:35 UTC — Item 4: Memorize (4/6) FAILED (missing zlib); Maze action did not survive

- **Memorize (org.laptop.Memorize), attempt 22 — FAILED:**
  - Launch: 5a = **33.70 s** (click 1796916858.263 -> FOUND 1796916891.964, pid 8256, win 0x00e00002). The window mapped, but the activity crashed during startup.
  - 5b: first non-placeholder frame f_125 @ ~+46 s (3512 B) is Sugar's ERROR dialog "**Memorize** failed to start." + Stop button — NOT the game. The game UI never drew (placeholder f_091-f_124 ~1.8-1.9 KB, then error state ~3.5 KB stable).
  - Action / RSS: N/A — crashed before any game UI; pid 8256 DEAD.
  - **Root cause (org.laptop.Memorize-1.log):** `ERROR root: Gst or the espeak plugin is not installed` (non-fatal, the face.py patch handled it) THEN `Traceback ... File ".../Memorize.activity/model.py", line 178, in read / open(...).write(zipFile.read(each)) ... RuntimeError: Compression requires the (missing) zlib module / Exited with status 1, pid 8256`. model.py reads the game data through Python zipfile, which needs zlib — absent from the BEETX Python build.
  - **The face.py speech patch WORKED** (espeak/Gst downgraded to a log line, not a crash) — but the zlib crash is a different, deeper, build-level failure.
  - Dismissed the error dialog (Stop at 600,590); back to Home.
  - **Recommended fix:** enable zlib in the Python build (Buildroot BR2_PACKAGE_ZLIB / Python zlib module) + rebuild (attempt 23). Allowed as a missing runtime dependency; awaiting architect go-ahead (did not rebuild mid-instruction).
- **Calculate (1/6), Paint (2/6), Maze (3/6): DONE** — detail in commits c636859 / a5c8d14 / 18402d5. Calculate launch 25.3/26.8 s, UI 41.4 s, equation 6*7=42 survived, RSS 41.6 MB. Paint launch 30.5/42.0 s, UI 46.0 s, line survived, RSS 59.7 MB. Maze launch 30.3 s, UI 38.0 s, player RESET on resume (action did not survive), RSS 39.3 MB. All three logs clean.
- Next: TurtleBlocks (5/6) — snap-a-block action, stop, resume, verify; then Chat (6/6); pushing after each.
