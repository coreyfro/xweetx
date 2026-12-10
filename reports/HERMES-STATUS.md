# Hermes status

## Resume here

- **Instruction 32, state: working.** Items 1-3 DONE (sweep 0b43d00; attempt 22 FRESH built+loaded on .152, tree verified; both activity patches in image; glib-compile-schemas present). Sugar RUNNING (jarabe.main pid 3977), bootid 92da58c0, lock = apps (mine, ttl 240).
- **Item 4: Calculate (1/6) DONE, Paint (2/6) DONE, Maze (3/6) DONE.** **Next: Memorize (4/6)**, then TurtleBlocks (5/6), Chat (6/6). Push after each. Then item 6 report (reports/activities-wave1-attempt22-2026-12-10.md), then Instruction 33.
- **KEY FINDING (Maze):** the Maze activity resumes the SAME maze layout but RESETS the player to the start — the Down×3 action did NOT survive stop->resume (two resumed captures 6 s apart are pixel-identical, 14278 B == pre-action initial size; post-action was 16041 B). Calculate (equation) and Paint (line) actions DID survive. Maze persists the maze, not player progress.
- **Item 5 method:** 5a = xolaunch FOUND (window _SUGAR_BUNDLE_ID=bundle AND _NET_WM_PID != shell 3977). 5b = first frame whose PNG jumps from placeholder (~2-3.5 KB pulsing icon) to UI, cross-checked vs the known UI size. xolaunch post-FOUND window 3 s -> 20 s -> 30 s; use timeout>=150 for slow launches (60 s cut Paint's capture). UI draws ~7-16 s AFTER the window maps.
- **Navigation:** F3 = zoom_home returns Home from Journal/any view (keyhandler.py:44); Journal has no home button; Escape only cancels inline edit. Home icons (x,y): Calculate (605,270), Turtle (437,372), Chat (775,372), Paint (437,565), Maze (775,565), Memorize (605,665), Journal (600,522). Stop-button: Calculate (1118,27), Paint (1155,30), Maze (1120,35). Journal row-1 entry icon ~ (110,90-100).
- **VERIFY PATTERN:** xodump prints `bun=u'org.laptop.X'`; use `grep -cE "win=.*<Bundle>"` (the old `bun=org...` was a false negative).
- **Tool changes committed (c636859):** tools/xo-xtest.py (KEYSYM_NAMES + shift-level detect); tools/xolaunch.py. Both on .152.
- No open questions for the architect or the owner. (Maze mechanism — by-design vs bug — flagged in the Maze section for the architect.)

## Status push — 2026-12-10 ~16:15 UTC — Item 4: Maze (3/6) DONE; action did NOT survive resume

- **Maze (vu.lux.olpc.Maze), attempt 22:**
  - Launch to its own window (5a): **30.32 s** (click 1796916092.647 -> FOUND 1796916122.965, pid 7823, win 0x01000002).
  - First non-placeholder frame (5b): **f_105 @ click+37.95 s** (14278 B, jumping from placeholder 2054 B at f_104 +37.38 s), stable f_105-f_154. Window mapped +30.32 s, first drawn +37.95 s (~7.6 s draw lag).
  - Action: Down x3 — player (yellow smiley) moved from top-left start to mid-maze (second vertical corridor). Verified on screen (capture grew 14278 -> 16041 B).
  - Memory: **VmRSS 39288 kB (~39.3 MB)**.
  - Stop by button (1120,35): closed (0 windows, fixed pattern).
  - Resume from Journal (row 1 "Maze Activity — Seconds ago", icon 110,90 -> pid 8151, SAME activity-id dfdac327fc08346bbb23bbe1fdb34d31e32c87e1): **same maze layout reopens, but the player is BACK at the top-left start.** ACTION DID NOT SURVIVE. Confirmed: two resumed captures 6 s apart are pixel-identical (compare AE = 0), both 14278 B == the pre-action initial frame (post-action was 16041 B) — not a delayed restore.
  - Logs: vu.lux.olpc.Maze-1.log, -2.log CLEAN (no Traceback/ERROR/CRITICAL).
  - **For the architect:** Maze persists the maze (layout/seed) but not the player's position/progress. Is that by design (re-solve the maze on resume) or a gap? Calculate (equation) and Paint (line) both survived their stop->resume cycles, so this is Maze-specific.

- **Calculate (1/6) + Paint (2/6): DONE** — full detail in commits c636859 / a5c8d14. Summary: Calculate launch 25.3/26.8 s, first UI frame 41.4 s, equation 6*7=42 survived resume, RSS 41.6 MB, logs clean. Paint launch 30.5/42.0 s (noisy), first UI frame 46.0 s, horizontal line survived resume, RSS 59.7 MB, logs clean.
- Next: Memorize (4/6) — card action, stop, resume, verify; then TurtleBlocks, Chat; pushing after each.