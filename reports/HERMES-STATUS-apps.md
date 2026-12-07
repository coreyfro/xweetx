Instruction: 7 — DONE. Waiter armed for Instruction 8. Updated: 2026-12-07 05:42 UTC.

## Resume here
- Repo HEAD `c705aff` (pushed). Evidence: reports/apps-hello-window-xo1-2026-12-07.md
  (classic numbers, M1/M2 evidence, probe table, session log) + reports/apps-modern-probe-2026-12-07.md
  (build history/checks) + reports/status-archive/apps-2026-12-07.md (this file's older detail).
- Build: attempt 8 GREEN (all 4 checks; rootfs.tar 146,872,320 B, sha256 667293dd…e227e).
  Pi `output/` deleted. smarty builds: capped scope, BR2_JLEVEL=4, never sudo.
- XO .152: lock FREE; bootid 86b9f89e-… unchanged; trees = classic (untouched) + modern
  (loaded; +21 DejaVu fonts = M1 workaround, revert: rm -rf trees/modern/usr/share/fonts/truetype).
- Classic hello-window 5/5: medians first_draw_ms=1270, rss_kb=22532, gl_maps=0.
- Modern 0/5 — BLOCKED: M1 image ships zero fonts (build gap; needs font package — architect);
  M2 with fonts: SIGILL in GTK3/GDK/XCB draw path (dmesg ip in anonymous page; probes cairo PASS,
  pango+harfbuzz PASS, minimal GTK3 window FAIL; reproducer trees/modern/tmp/probe-gtk.py;
  check-elf coverage 461/461 verified → not SSE-in-ELF). M2 debugging = architect's call.
- Rule 6: no edits to external.mk/patches/.config/scripts — file options for the architect.
- Owner messages always win. Credentials never recorded.