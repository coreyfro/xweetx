# Hermes status

## Resume here

- **Instruction 32, state: working.** Items 1-3 DONE (sweep 0b43d00; attempt 22 FRESH built+loaded on .152, tree verified = attempt 22; both activity patches in image; glib-compile-schemas present). Sugar RUNNING (jarabe.main pid 3977), bootid 92da58c0, lock = apps (mine, ttl 240).
- **Item 4 progress: Calculate (1/6) DONE, Paint (2/6) DONE.** **Next: Maze (3/6)**, then Memorize, TurtleBlocks, Chat. Push after each activity. Then item 6 report (reports/activities-wave1-attempt22-2026-12-10.md), then Instruction 33.
- **Item 5 method:** 5a = xolaunch FOUND (window _SUGAR_BUNDLE_ID=bundle AND _NET_WM_PID != shell 3977). 5b = first frame whose PNG jumps from placeholder (~2-3.5 KB pulsing icon) to UI, cross-checked vs the known UI size. xolaunch post-FOUND window widened 3 s -> 20 s -> 30 s (UI draws ~15 s AFTER the window maps; the 60 s total timeout was cutting Paint's capture — use timeout>=150 for slow launches).
- **Navigation:** F3 = zoom_home returns Home from Journal/any view (keyhandler.py:44); Journal has no home button; Escape only cancels inline edit. Home icons (x,y): Calculate (605,270), Turtle (437,372), Chat (775,372), Paint (437,565), Maze (775,565), Memorize (605,665), Journal (600,522). Stop-button: Calculate (1118,27), Paint (1155,30) — verify each. Journal entry icon (row 1) ~ (110-135, 90-100).
- **VERIFY PATTERN FIX:** xodump prints `bun=u'org.laptop.X'`; the old `grep "bun=org.laptop.X"` was a FALSE NEGATIVE (always 0). Use `grep -cE "win=.*<Bundle>"`. (Calculate/Paint stops were independently confirmed by successful resumes.)
- **Tool changes committed (c636859):** tools/xo-xtest.py (KEYSYM_NAMES + shift-level detect — `*` typed as `8`); tools/xolaunch.py. Both on .152 (xo-xtest via SSH pipe, sha256 verified).
- No open questions for the architect or the owner.

## Status push — 2026-12-10 ~15:45 UTC — Item 4: Paint (2/6) DONE on attempt 22

- **Paint (org.laptop.Oficina), attempt 22:**
  - Launch to its own window (5a): first launch **41.96 s** (pid 6996); relaunch **30.53 s** (pid 7279). High run-to-run variance (30-42 s) — vs Calculate's tight 25-27 s.
  - First non-placeholder frame (5b): relaunch **f_122 @ click+46.00 s** (10518 B, jumping from placeholder 3302 B at f_121 +45.11 s), settling to stable 8889 B (f_124+). Window mapped +30.53 s, first drawn frame +46.00 s (~15.5 s draw lag — matches Calculate's ~14.6 s). First launch's 5b was MISSED (60 s timeout cut the capture at FOUND+16.5 s, still placeholder) — hence the relaunch + wider window.
  - Action: drew a horizontal line (drag 250,800 -> 950,800), distinct from a pre-existing diagonal (the relaunch RESUMED a prior entry's state — home-icon click resumes the last Journal entry, it is not always a fresh launch).
  - Memory: **VmRSS 59664 kB (~59.7 MB)** — notably higher than Calculate's 41.6 MB.
  - Stop by button (1155,30): closed (fixed-pattern verify, 0 windows). Resume from Journal (newest Paint entry, icon 110,100 -> pid 7591 `-a ceb371b6b9...`): **BOTH lines present — my horizontal y=800 line SURVIVED** alongside the old diagonal. ✓
  - Logs: org.laptop.Oficina-1..5.log all CLEAN (no Traceback/ERROR/CRITICAL).
- **Observations:** (1) home-icon click RESUMES the last Journal entry for that activity (Paint showed a prior diagonal; Calculate's first launch showed empty — its prior state was empty). (2) Journal list shows ONE entry per activity (newest state), not one per launch. (3) Launch time varies widely (Paint 30-42 s) — single-run timings are noisy; the item-6 report should note this.
- Next: Maze (3/6) — arrow-key action, stop, resume, verify; then Memorize, TurtleBlocks, Chat; pushing after each.
