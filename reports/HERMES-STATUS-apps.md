Instruction: 2
State: working
Updated: 2026-12-06 23:30 UTC
Step: 1 of 6 — moving the modern probe to smarty. Pulled repo; read NEXT-apps (Instruction 2), SMARTY.md,
smarty-setup report (**smarty: ready**), SPEC §1, WP rules + WP-18. Pi check: `tmux ls` shows apps-modern
still alive (it was building host-bison 3.8.2; dbus 1.14.10 finished). Next: stop the Pi build (keep its log),
verify my smarty lane + `free -g`, then run Instruction 1 C on smarty (BR2_DL_DIR=$HOME/Build/dl,
BR2_JLEVEL=8, 4G-capped scope, nice -n 19, tmux). Wall time will be reported per Instruction 2 step 3.

## Done (newest first)
- 23:30 UTC: fresh pull (2f9cc1d); status set for Instruction 2.
- 22:35 UTC: C build launched on Pi (tmux apps-modern); A complete.
- 22:25 UTC: owner correction absorbed; B dropped; plan = A then C.
- 22:16 UTC: pulled repo, read APPS-START / NEXT-apps / SPEC §1 / WP rules + WP-18; push verified.

## Blocked / problems
- (none)

## Next
- Step 1: kill Pi tmux apps-modern (log kept: ~/Build/Apps/build-logs/apps-modern-probe-2026-12-06.log).
- Steps 2-3: smarty lane check, rsync mirror, defconfig+fragment+grep, build in tmux under the 4G scope.
- Steps 4-5: checks 1-4 on smarty, reports/apps-modern-probe-<date>.md, done, wait-for-instructions 2.
- Step 6 (only after checks pass): rm -rf the Pi's output/xo1-modern.
- While the build runs: the A2 Pi disk report (local only, per Instruction 2).

## Questions for the owner
- (none)