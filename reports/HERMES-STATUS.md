# Hermes status

## Resume here

- **Instruction 32 COMPLETE (items 1-6).** Item 4: 6/6 activities tested (attempt 22). Item 6 report pushed (d11d8c5: reports/activities-wave1-attempt22-2026-12-10.md). Sugar RUNNING (jarabe.main pid 3977), bootid 92da58c0, lock = apps (mine, renewed 240 min ~17:50).
- **Item 4 final (attempt 22):** Calculate OK (equation survived) · Paint OK (line survived) · Maze **saved-as-designed** (player reset is upstream design — write_file saves the maze, not the player) · Memorize FAILED (zlib — FIXED in attempt 23 / Instruction 34) · TurtleBlocks OK (block stack survived) · Chat OK (entry field inert offline — expected for Chat-without-sharing; resumes cleanly; logs clean).
- **Instruction 35 (geode trial) DONE — geode FAILED on a new blocker; card restored.** iopl trial kernel (6.18.66 + CONFIG_X86_IOPL_IOPERM=y) built + booted clean; geode got past the Dec 8 ENOSYS/segfault (IOPL fix works) but died on `GEODE(0): Failed to open /dev/mem` — the allnoconfig trial has `# CONFIG_DEVMEM is not set`. No A/B (geode never came up). Restored: 10-fbdev.conf back, reboot → 618, active=618 before/after, X on fbdev. Outcome appended to reports/geode-iopl-2026-12-08.md; trial log at ~/Build/Apps/artifacts/Xorg.0.0.log.geode-iopl-trial. Next step for the architect: rebuild the trial kernel with CONFIG_DEVMEM=y. **attempt-23 build COMPLETE + verified**: check-elf PASS (504 ELF, 0 SSE, 0 3DNow), zlib+_decimal probe OK, rootfs.tar sha256 aa30dafa (238MB, staged ~/Build/Apps/artifacts/attempt23/). **Loaded onto .152** (no --fresh, olpc profile kept, drive 22.5G free); **modern Sugar home view confirmed up** (jarabe.main, 1200x900 screenshot verified). **Memorize retest (34 item 2): zlib fix VERIFIED** — launched (5a click→FOUND **37.9 s**, pid 6584 alive), full 4×4 card-grid UI rendered (screenshot), no zlib crash (attempt 22 died at model.py:178 zipfile-on-load — the exact path the fix addresses). **devmem + dm73 trial kernels BUILT (rc=0)** on smarty (37 item 1); verifying .config + deploying next. Card /tmp filled with xolaunch frames (freed; frame_dir → USB drive henceforth; this launch's 5b frames lost to the full tmpfs, 5a kept). **Now (QUEUE ORDER geode-first):** finish 34 item 2 (Memorize save/load + five-activity smoke + Calculate timing) → 37 (geode retrial on devmem) → 33 (7.3 vs 6.18 under geode) → 36 (Wi-Fi). Push after each step.
- **Instruction 34 (zlib fix committed a352f8f):** fragment now has BR2_PACKAGE_PYTHON3_ZLIB + BR2_PACKAGE_PYTHON3_DECIMAL; probe imports zlib AND _decimal + does a zlib compress round-trip. Maze is NOT our bug — record as "saved as designed".
- **Item 5 method:** 5a = xolaunch FOUND (window _SUGAR_BUNDLE_ID=bundle AND _NET_WM_PID != shell 3977). 5b = first frame whose PNG jumps from placeholder (~2-4 KB) to UI. xolaunch post-FOUND 30 s; timeout>=150. UI draws ~7-19 s AFTER the window maps.
- **Navigation:** F3 = zoom_home -> Home. Home icons (x,y): Calculate (605,270), Turtle (437,372), Chat (775,372), Paint (437,565), Maze (775,565), Memorize (605,665), Journal (600,522). **Stop button (top-right toolbar): (1120,30)** — confirmed for Chat; Calculate (1118,27), Paint (1155,30), Maze (1120,35), TurtleBlocks (1120,30). Journal row-1 icon ~ (110-133, 91).
- **VERIFY:** xodump prints `bun=u'org...` — use `grep -cE "win=.*<Bundle>"`.
- **Tools committed (c636859):** tools/xo-xtest.py (shifted-symbol fix), tools/xolaunch.py. Both on .152.
- **LOCK: renew before ~18:09 UTC** (expires ~94 min after 16:35). Renew ASAP.

## Status push — 2026-12-10 ~17:45 UTC — Item 4 COMPLETE: Chat (6/6) done; all six activities tested

- **Chat (org.laptop.Chat), attempt 22:**
  - 5a = **26.63 s** (click 1796921039.522 -> FOUND 1796921066.149, pid 9074, win 0x01000007).
  - 5b = **f_111 @ click+44.52 s** (first non-placeholder, 6730 B, from placeholder 2901 B at f_110). Intermediate "Off-line / Share, or invite someone" banner state (~10.6 KB, f_114-f_121); **stable UI f_124 @ +48.77 s** (9352 B). Draw lag ~18 s after FOUND.
  - Action: message entry field (bottom-center ~600,864) is **inert offline** — placeholder "You must be connected to a friend before starting to chat." Click + type "hello" twice -> AE=0 (no visible change). Cannot type a chat line offline — EXPECTED (v0.1 is Chat-without-sharing).
  - Memory: **VmRSS 42988 kB (~43.0 MB)**.
  - Stop (1120,30): closed. **An empty/offline session DOES create a Journal entry** ("Chat Activity — Seconds ago", row 1). Resume from Journal (icon 133,91 -> pid 9411, SAME activity-id d077690d...): window mapped ~12 s (faster than the 26.6 s cold launch), same empty UI, entry field still inert, timestamp advanced (10h54m -> 11h6m).
  - Logs: org.laptop.Chat-1.log, -2.log CLEAN (0 error lines), both "Normal successful completion".
- **All 6 item-4 activities tested on attempt 22.** Table goes in the item-6 report (next).
- Next: item-6 report, then attempt-23 build (Instruction 34). Renew the lock first.
