Instruction: 7
State: steps 1-3 DONE (build+checks green, probe report, Pi cleanup). Step 4/5: classic side
COMPLETE with numbers (5/5 runs, medians below); modern side BLOCKED on hardware by two findings
(M1: image ships zero fontconfig fonts → GTK3 window never maps; M2: with a documented font
workaround, SIGILL in the GTK3/GDK/XCB draw path — isolated by probes A/B/C, minimal reproducer
left in trees/modern/tmp/). Full evidence + session log in reports/apps-hello-window-xo1-2026-12-07.md.
Lock released, bootid unchanged, card left clean. Waiter armed for 8.
Updated: 2026-12-07 05:38 UTC

## Step 1: DONE (carried from 05:08 status — all green)
- Attempt 8 (04:56:54→~04:58:30 UTC): check-elf PASS strict (461 ELFs, 0 SSE, 0 half-float);
  HACL fix verified at every level (cache vars in configure cmdline + config.log `=no`,
  pyconfig.h #undef VEC128/256, no Simd .o, identical eb7510fb digest); checks 2-4 re-run green
  (no libGL/libEGL; 151M target / 18M python3.14 / 42 typelibs; probes exit 0);
  rootfs.tar 146,872,320 B sha256 667293dd…e227e.

## Step 2: DONE — reports/apps-modern-probe-2026-12-07.md (checks, sizes, host facts, 8-attempt
history with causes+fixes+commits, ≈59 min active build time; no from-scratch timing).

## Step 3: DONE — Pi cleanup executed ("now"): rm -rf ~/Build/Apps/buildroot/output (8.3 GB);
Pi free went 43G→51G (78%); source tree untouched.

## Step 4: DONE for classic, BLOCKED for modern (details in the hello-window report)
- Lock discipline: taken as `apps` (ttl 45, then a 20-min retake for probes), identity check per
  rule 8 (interim) passed before every write, bootid 86b9f89e-… identical before/after all
  sessions, released after every session. Nothing of systems' was stopped or disturbed
  (chroot idle throughout; their classic tree untouched — verified `trees: classic modern`).
- Load: rootfs.tar streamed smarty→drive, **sha256 identical both ends**, `XO_SUGAR_TREE=modern
  xo-sugar-chroot load` → /trees/modern created (141.9M), tar removed from drive afterwards.
  Card's pre-a1e5b09 xo-sugar-chroot verified tree-safe by code read before loading; card's
  /usr/sbin NOT touched (internal storage rule).
- **Classic 5/5 runs**: medians first_draw_ms=1270, rss_kb=22532, gl_maps=0 (cold run 2870).
- **Modern 0/5** — M1 (no fonts in image → Gdk >32767 warnings → window never maps → hang) and
  M2 (with 21 DejaVu fonts copied from the classic tree as a documented, reversible workaround:
  SIGILL, dmesg `trap invalid opcode ip:b51ed038` with NO file-mapping suffix → anonymous
  executable page; faulthandler frame = Gtk.main(); probes: cairo-text PASS, pango+harfbuzz PASS,
  minimal GTK3 window FAIL → fault isolated to the GTK3/GDK/XCB draw path; check-elf coverage
  independently verified 461/461 so it is NOT an SSE-in-ELF issue; wild-jump/corruption is the
  leading hypothesis, unproven — core-dump work is the architect's call).
- hello-window.py copied to both trees' /tmp (sha256 f953471c…98b verified); probe scripts
  (probe-cairo/probe-pango/probe-gtk.py) left in trees/modern/tmp/ as the reproducer kit.

## Step 5: DONE — reports/apps-hello-window-xo1-2026-12-07.md (5 classic lines + medians, the
modern blocker evidence, isolation-probe table, full session log, card state left-behind).
The modern-vs-classic question gets its classic half today; the modern half needs M1 fixed in the
build (font package) and M2 diagnosed (minimal reproducer ready).

## Done (newest first)
- 05:34 UTC: probes B/C run under a 20-min lock retake: pango+harfbuzz PASS, minimal GTK3 window
  SIGILL (reproducer captured); lock released; bootid unchanged.
- 05:32 UTC: 5 classic runs complete; probe A (cairo text) PASS; first lock released.
- 05:26-05:29 UTC: modern smoke SIGILL + faulthandler frame + dmesg trap captured; check-elf
  coverage verified on smarty (461/461, no filter gap).
- 05:14-05:16 UTC: tar streamed + sha256 both ends + modern load; hello-window.py to both trees.

## Blocked / problems
- Modern-tree hardware runs blocked by M1 (build gap: no fonts in image) and M2 (SIGILL in the
  GTK3/GDK/XCB draw path; evidence + reproducer filed). Classic numbers are final.

## Questions for the owner
- (none — M1/M2 are architect decisions: font package for the modern build; M2 debugging approach)