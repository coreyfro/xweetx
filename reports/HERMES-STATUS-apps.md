Instruction: 8 — WORKING (step 1: rebuild). Updated: 2026-12-07 06:58 UTC.

## Resume here
- Instruction 8 received: architect fixed M1 (BR2_PACKAGE_DEJAVU in sugar-modern.fragment) and
  identified M2 = libffi 3.4.8 endbr32 in closure trampolines (patch 0002, NOPs unless CET).
  Matches my evidence: fault ip page offset 0x038 = 3rd 28-byte closure slot; anonymous page ✓.
- Step 1 RUNNING: attempt 9 on smarty (tmux apps-modern, started 06:54:23 UTC; capped scope,
  JLEVEL=4). .config: DEJAVU=y + all 5 faces verified; BR2_GLOBAL_PATCH_DIR=patches/global ✓;
  libffi-dirclean done; log ~/Build/Apps/build-logs/apps-modern-probe-2026-12-07-attempt9.log;
  attempt-8 log archived as …-attempt8-success.log. Watcher proc_8df9c921e1c6 armed.
  (Note: first launch self-killed by a pkill pattern that matched its own ssh shell; relaunched
  clean — no build state affected.)
- Next: step-1 checks (Applying-0002 log line; objdump endbr32 count = 0 + 0xfb1e0ff3 count or
  explanation; dejavu font count > 0; check-elf strict; new rootfs.tar sha256) → step-2 P6-only
  byte scan (script staged smarty:/tmp/p6-scan.sh: endbr32/nopl/nopw per ELF, nonzero only) →
  step-3 XO session (lock+identity+bootid; ctypes closure proof on OLD tree expecting SIGILL;
  reload new tar with sha256 both ends; ctypes must print 7; re-copy probe-gtk.py +
  hello-window.py — reload empties the tree; 5 modern runs) → step-4 report section →
  if green: WP-18 step 2 (Sugar 0.12x + toolkit-gtk3 + datastore + artwork recipes, QEMU first).
- Standing facts: attempt 8 tar 146,872,320 B sha256 667293dd…e227e; classic medians 1270 ms /
  22532 KB / gl_maps 0; XO lock FREE, bootid 86b9f89e-…; trees classic+modern on drive.
- Rule 6: no edits to external.mk/patches/.config/scripts. Owner messages always win.