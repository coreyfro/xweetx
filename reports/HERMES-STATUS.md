Instruction: 4
State: working
Updated: 2026-12-06 18:42 UTC
Step: steps 1-3 done (rebuild with both patches verified; drive reloaded; HOME VIEW RENDERS — evidence committed); step 4 (M2a, our side: 3 cold boots x 10-min idle + bench) starting now

## Done (newest first)
- instruction 4 step 3: **HOME VIEW RENDERS** — `reports/sugar-homeview-beetx-2026-12-06.png` (frame + centred XO icon in its colour, empty neighbourhood, no first-run screen). sugar-session stays up; shell.log shows the designed degradation: `WARNING root: No Telepathy account manager, so no Neighborhood: ...ServiceUnknown`. **The script created the gconf dirs itself** (the test — no hand-made dirs). Flow note for a fresh drive: first start shows the first-run screen (reload wipes the profile); `create_profile("XO-tester")` via Sugar's own code (rc=0, `owner.key.pub` = ssh-ed25519) + restart -> home view. Documented in the upcoming report.
- instruction 4 step 2: deployed — check-elf PASS; apps lock; new `xo-sugar-chroot` on the card (sha256 824e5318... identical both ends); `geode_drv.so.new` staged next to the live one (sha256 49df7251... identical to the build; live old .so kept as d91ddeda... for the step-5 `.orig` swap); drive reloaded: "loaded: BEETX (Buildroot 2026.02.3), 132.0M"; drive script sha matches; 0003 marker present in the drive's neighborhood.pyc
- instruction 4 step 1: rebuild — both patches verified applied: `0003-neighborhood-start-without-Telepathy` (sugar) + `0001-Recognise-the-OLPC-DCON-on-current-kernels` (geode, via BR2_GLOBAL_PATCH_DIR); built geode_drv.so now references BOTH `/sys/class/power_supply/olpc-ac` and `olpc_ac`; check-elf PASS (427 ELF, 0 SSE). **Config note**: the instruction's `grep -q GLOBAL_PATCH_DIR ... || echo ...` never appended, because buildroot's .config already contains the symbol as `BR2_GLOBAL_PATCH_DIR=""` — I set the value with sed instead; the `$(BR2_EXTERNAL_OLPC_MODERN_PATH)` form survives olddefconfig and expands at make time (verified via .br2-external.mk). Worth fixing in the docs/scripts.

## Blocked / problems
- none open

## Next (step 4, M2a our side)
- 3 cold boots: reboot (lock systems) -> start Sugar -> confirm home view (screenshot) -> 10 min untouched -> `SUGAR_IDLE=1 sh -s < tools/xo-bench.sh` + uptime + /proc/meminfo + free + /proc/swaps + /proc/loadavg + VmRSS loop, writing nothing; raw -> `reports/baseline-raw/ours-<n>/`; medians + caveats in `reports/baseline-ours-xo1-2026-12-06.md`
- then step 5 (geode trial on the staged .so), step 6 (stock-side procedure, write-only), step 7 (report + wait-for-instructions 4)

## Questions for the owner
- **Please photograph the XO screen** when convenient: the home view now renders (frame + your XO icon centred, empty neighbourhood) — a photo would confirm the physical panel shows it (xwd only proves the X side). Screenshot on file: `reports/sugar-homeview-beetx-2026-12-06.png`
- (carried) stock baseline is OLPC OS 11.3.0 — the stock-side runs need your approval and a boot method that doesn't touch internal storage (procedure will be written in the report, not executed)
