# Hermes status

## Resume here

- **Instruction 32, state: working.** Items 1-3 DONE: sweep report committed (0b43d00, reports/sugar-activity-sweep-2026-12-10.md); attempt 22 built FRESH on smarty (build-logs/attempt22.log: BUILD FINISHED rc=0, check-elf PASS 500 ELF/0 SSE, probe OK; rootfs.tar sha256 d78e1d76...); both activity patches in the image (Calculate astparser.py sha 54ae4a64... == tar; Memorize face.py speech guards present); glib-compile-schemas in /usr/bin.
- Attempt 22 LOADED on .152 (without --fresh); Sugar RUNNING since ~08:40 UTC (jarabe.main pid 3977, 10 chroot procs); lock FREE; bootid 92da58c0; tree verified = attempt 22 (sha256 of astparser.py matches smarty's tar exactly).
- Smarty: no active build (stale tmux window `build18` from Dec 9 only); artifact ~/Build/Apps/artifacts/attempt22/rootfs.tar (237 MB).
- **Next — item 4:** the six activities (Calculate, Chat, Maze, Memorize, Paint, TurtleBlocks) on attempt 22: launch, one action, Stop by the button, resume from the Journal, verify the action survived; delete nothing from the Journal. **Item 5:** launch time to the activity's own window (_SUGAR_BUNDLE_ID = bundle AND _NET_WM_PID != shell's jarabe.main pid 3977) + to the first non-placeholder frame; give both per activity and how. Push after each activity. **Item 6:** reports/activities-wave1-attempt22-2026-12-10.md. Then Instruction 33 (k73 vs 6.18 with modern Sugar).
- Tools (verified): xolaunch.py / xodump.py / xwaitwin.py run on the .152 HOST (/tmp/*.py, ctypes libX11, display :0); xo-xtest.py runs in the chroot: `chroot /mnt/xosugar-modern su olpc -c "python3 /tmp/xo-xtest.py move X Y; python3 /tmp/xo-xtest.py click"`. xolaunch usage: `<bundle> [timeout_s] [frame_dir]` -> prints `FOUND <epoch> 0x<wid> pid=<pid> <bundle>` or TIMEOUT; frames go to /mnt/xosugar-drive/xf/<run>/.
- Stop-button x varies per activity (Paint ~1150, Calculate ~1117, y~27) — verify each activity's before relying on it. Home-view icons (x,y): Calculate (605,270), Turtle (435,370), Chat (775,370), Paint (435,565), maze glyph (775,565), 3x3 grid (605,665).
- No open questions for the architect or the owner.

## Status push — 2026-12-10 14:05 UTC — Instruction 32 recovered in a fresh chat; tree verified = attempt 22; starting item 4

- Fresh chat per HERMES-START briefing. git pull -> b28cadc. Old status evidence (Instructions 8-31) archived to reports/status-archive/apps-2026-12-10.md (rule 13); Resume-here rewritten (it still said "attempt 21 building").
- Recovery checks (read-only): .152 `xo-lock show` = free ('apps' expired), bootid 92da58c0-6de0-4a35-b9f5-5846d56b98fc; `xo-sugar-chroot status` = 10 procs in /mnt/xosugar-modern (jarabe.main 3977, dbus, metacity, datastore-service, mission-control, telepathy-salut) — the ~08:40 UTC restart, still up. smarty: tmux has only stale `build18` (Dec 9); artifacts/attempt22/rootfs.tar present.
- Tree verification (Instruction 32 item 2 fact, applied to 22): sha256 of Calculate.activity/astparser.py on .152 = 54ae4a64fe21a002e18daf198ac5ba8ee3fb81caacb9ea601dabb23647e06bbc = same file inside smarty's attempt-22 rootfs.tar. Both patches confirmed in the tree: ast.Constant at astparser.py:144/424/494; `if self.speech is not None:` at Memorize speak/face.py:145/149. All six activity dirs + /usr/bin/glib-compile-schemas (62716 B, Dec 10 08:08) present.
- Next: item 4 (six activities with resume-from-Journal on attempt 22), pushing after each activity; then item 5 timings; then the item 6 report; then Instruction 33.
