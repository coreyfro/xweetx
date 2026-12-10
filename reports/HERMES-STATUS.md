# Hermes status

## Resume here

- **Instruction 32, state: working.** Items 1-3 DONE (sweep report 0b43d00; attempt 22 FRESH built+loaded on .152, tree verified = attempt 22 by sha256; both activity patches in image; glib-compile-schemas present). Sugar RUNNING (jarabe.main pid 3977), bootid 92da58c0, lock = apps (mine, ttl 240).
- **Item 4 progress: Calculate (1/6) DONE** — see below. **Next: Paint (2/6)**, then Maze, Memorize, TurtleBlocks, Chat. Push after each activity. Then item 6 report (reports/activities-wave1-attempt22-2026-12-10.md), then Instruction 33.
- **Item 5 method (established):** 5a = xolaunch FOUND (window with _SUGAR_BUNDLE_ID=bundle AND _NET_WM_PID != shell 3977). 5b = first frame whose PNG content jumps from placeholder (~2 KB pulsing icon) to UI (~24 KB), cross-checked against the known UI screenshot size. xolaunch patched to capture 20 s past FOUND (was 3 s — too short; UI draws ~15 s after the window maps).
- **Navigation facts:** F3 = zoom_home returns to Home from Journal/other views (jarabe/view/keyhandler.py:44). Journal view has NO home/back button; Escape only cancels inline edit. Home icons (x,y): Calculate (605,270), Turtle (437,372), Chat (775,372), Paint (437,565), Maze (775,565), Memorize (605,665), Journal/notebook (600,522). Stop-button x varies per activity (Calculate 1118, Paint ~1155, y~27) — verify each.
- **Tool changes committed:** tools/xo-xtest.py (KEYSYM_NAMES + shift-level detect so `type` emits shifted symbols — `*` was typing as `8`); tools/xolaunch.py (measurement tool, was only .152:/tmp). Both on .152 (xo-xtest via SSH pipe, sha256 verified both ends).
- No open questions for the architect or the owner.

## Status push — 2026-12-10 ~15:25 UTC — Item 4: Calculate (1/6) DONE on attempt 22; item-5 method established

- **Calculate (org.laptop.Calculate), attempt 22:**
  - Launch to its own window (5a): first launch **25.28 s** (click 1796911817.765 -> FOUND 1796911843.044, pid 5753); relaunch **26.77 s** (click 1796913607.493 -> FOUND 1796913634.262, pid 6683).
  - First non-placeholder frame (5b): relaunch **f_113 @ click+41.36 s** (1796913648.857). Placeholder (pulsing icon, ~1.9 KB PNG) persisted from click through +41.0 s (f_112); the window was already MAPPED at +26.77 s but its first drawn frame came at +41.36 s (~14.6 s draw lag after map). 5b classified by PNG size jump 1898 B -> 24633 B; 24633 B is an exact byte-match with the known Calculate-UI screenshot, confirming f_113 is the real UI.
  - Action: typed `6*7` + Return -> equation **6*7 = 42** in the equation list (green box).
  - Memory: **VmRSS 41552 kB (~41.6 MB)** while open.
  - Stop by button (1118,27): window closed (xodump count 0).
  - Resume from Journal (clicked Calculate entry, icon 135,90 -> pid 6091 with `-s` state-restore flag): equation **6*7 = 42 SURVIVED** (shown in equation list). ✓
  - Logs: first error = `org.laptop.Calculate-1.log:1 ERROR Calculate: State line invalid ()` — from the PREVIOUS session's run; my three attempt-22 runs (logs 2-4) are clean (no Traceback/ERROR/CRITICAL).
- **Tooling (committed this push):** tools/xo-xtest.py — added KEYSYM_NAMES map + shift-level detection via XKeycodeToKeysym, so `type` emits shifted symbols correctly (`*` = shift+8 was previously typing as `8`; `=` is level-0 and was fine). tools/xolaunch.py — the item-5 measurement tool (FOUND = bundle + pid!=shell; frames every 0.30 s), patched 3 s -> 20 s post-FOUND capture. xo-xtest redeployed to .152 chroot via SSH pipe, sha256 84c963f7... verified both ends.
- **Observations:** clicking an activity icon that has multiple Journal entries can transiently show a context menu (entries + "Start new"); a normal single click launches directly (relaunch did). Journal list view shows one row per entry with icon/title/timestamp; the newest Calculate entry was "Seconds ago" after my stop.
- Next: Paint (2/6) — drag a line, stop, resume, verify; then Maze, Memorize, TurtleBlocks, Chat; pushing after each.
