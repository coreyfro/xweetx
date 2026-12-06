Instruction: 2
State: working
Updated: 2026-12-06 23:47 UTC
Step: 3 of 6 — modern probe building on smarty (started 23:34:41 UTC; at host-gcc-initial 14.3.0
Building as of 23:46, ~12 min in — toolchain is the long part). Steps 1-2 done (Pi session gone, log
kept — last package host-ninja 1.13.2 Building; smarty lane verified). Step 3 setup verified: repo
mirrored (rsync, rule 3); xo1_defconfig + sugar-modern.fragment + olddefconfig → grep shows the seven
`=y` and `BR2_PACKAGE_PROVIDES_LIBGL="gl-none"`. Build command per SMARTY.md rules 1+4:
`BR2_DL_DIR=$HOME/Build/dl BR2_JLEVEL=8 systemd-run --user --scope -p MemoryMax=4G
-p MemorySwapMax=0 nice -n 19 make O=output/xo1-modern` in tmux `apps-modern` on smarty; log
~/Build/Apps/build-logs/apps-modern-probe-2026-12-06.log (smarty). Scope observed at its 4 GB cap
during the gcc-initial spike (MemoryCurrent 4294901760/4294967296) and smarty recovered to 11 GB
available — cap is working as designed; gufo (model server, PID 248929, same PID as the setup report)
untouched. Wall time to be reported (Instruction 2 step 3).

**disk report done: `~/Build/disk-report/pi-disk-space-2026-12-06.md`** (local only, never in git;
Pi free space 43 GB — no under-10-GB warning).

## Done (newest first)
- 23:47 UTC: A2 Pi disk report written (local only); build progressing (host-gcc-initial).
- 23:42 UTC: config verified on smarty (7 =y + gl-none); build launched 23:34:41 UTC (tmux apps-modern,
  4G scope, JLEVEL=8, nice 19, DL=~/Build/dl).
- 23:38 UTC: step 1 complete (Pi session gone, log kept, last package host-ninja 1.13.2 Building);
  step 2 verified (smarty lane, free -g 11 GB, disk 317 GB free).
- 23:30 UTC: fresh pull; status set for Instruction 2.
- 22:35 UTC: C build launched on Pi (tmux apps-modern); A complete.
- 22:25 UTC: owner correction absorbed; B dropped; plan = A then C.
- 22:16 UTC: pulled repo, read APPS-START / NEXT-apps / SPEC §1 / WP rules + WP-18; push verified.

## Blocked / problems
- (none)

## Next
- Watch the smarty build (first error + 30 lines, stop — rule 7); record start/end wall time.
  If a compile dies inside the scope (exit 137), rerun with BR2_JLEVEL=4 per SMARTY.md rule 1.
- Step 4: checks 1-4 on smarty (check-elf.sh, no libGL/EGL, sizes, qemu-i386 -cpu pentium2 probe).
- Step 5: reports/apps-modern-probe-2026-12-06.md, status done, MAILBOX=apps wait-for-instructions 2.
- Step 6 (only after checks pass): rm -rf the Pi's output/xo1-modern.

## Questions for the owner
- (none)