Instruction: 2
State: working
Updated: 2026-12-06 23:38 UTC
Step: 3 of 6 — moving the modern probe to smarty. Step 1 done: the Pi build session is already gone
(`tmux ls`: no server running; `pgrep -af 'make|buildroot'`: none). Log kept:
~/Build/Apps/build-logs/apps-modern-probe-2026-12-06.log (10.9 MB); its last `>>>` marker is
**host-ninja 1.13.2 Building** (log ends 23:27 UTC, mid-cmake of libninja; earlier status said
host-bison — the log is the record). Pi `output/xo1-modern` (8.3 GB) kept until step 6. Step 2 verified:
smarty-setup report says **smarty: ready**; my smarty lane checked — `~/Build/Apps/{xweetx,buildroot,
build-logs}` present, buildroot 2026.02.3 @ 679b9ead with both patches applied (git status shows the
two M files), `~/Build/dl` seeded, no tmux sessions, **free -g: 11 GB available** (>= 10 GB, rule 1 OK),
317 GB disk free. Next: rsync mirror (rule 3), defconfig + fragment + grep, build on smarty under the
rule-1 scope (BR2_DL_DIR=$HOME/Build/dl, BR2_JLEVEL=8, MemoryMax=4G, nice -n 19, tmux); wall time to
be reported (Instruction 2 step 3).

## Done (newest first)
- 23:38 UTC: step 1 complete (Pi session gone, log kept, last package host-ninja 1.13.2 Building);
  step 2 verified (smarty lane, free -g 11 GB, disk 317 GB free).
- 23:30 UTC: fresh pull; status set for Instruction 2.
- 22:35 UTC: C build launched on Pi (tmux apps-modern); A complete.
- 22:25 UTC: owner correction absorbed; B dropped; plan = A then C.
- 22:16 UTC: pulled repo, read APPS-START / NEXT-apps / SPEC §1 / WP rules + WP-18; push verified.

## Blocked / problems
- (none)

## Next
- Step 3: rsync mirror; xo1_defconfig + sugar-modern.fragment + olddefconfig + grep on smarty;
  launch the build in tmux inside the 4G-capped scope; record start time and wall time.
- Step 4: checks 1-4 on smarty (check-elf.sh, no libGL/EGL, sizes, qemu-i386 -cpu pentium2 probe).
- Step 5: reports/apps-modern-probe-2026-12-06.md, status done, MAILBOX=apps wait-for-instructions 2.
- Step 6 (only after checks pass): rm -rf the Pi's output/xo1-modern.
- While the build runs: the A2 Pi disk report (local only, per Instruction 2).

## Questions for the owner
- (none)