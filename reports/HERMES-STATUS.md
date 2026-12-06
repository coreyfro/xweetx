Instruction: 4 (revised ~18:35 UTC — df9a946 "Telepathy in, not out")
State: working
Updated: 2026-12-06 18:48 UTC
Step: step 1 redo RUNNING — rebuild with the Telepathy stack (glib 0.18.2 / mission-control 5.12.3 / salut 0.8.1) + Avahi + geode DCON patch; the 0003 degradation patch was removed by df9a946, so my earlier 0003-based steps 1-3 are superseded (kept below as history). M2a will run on the new build.

## Done (newest first)
- instruction 4 (revised) step 1 (running): rebuild started in tmux — five-symbol check PASSED (`BR2_PACKAGE_TELEPATHY_GLIB/MISSION_CONTROL/SALUT=y`, `BR2_PACKAGE_AVAHI_DAEMON=y`, `BR2_GLOBAL_PATCH_DIR="$(BR2_EXTERNAL_OLPC_MODERN_PATH)/patches/global"`); avahi-0.8 downloading; **sugar + geode both dircleaned** (instruction lists geode only; sugar's stale build dir had 0003 applied and 0003 is now removed from the tree — clean rebuild needed; noted for the record)
- instruction 4 (original) steps 1-3 — SUPERSEDED by the revision, kept for the record: 0003-based rebuild verified; drive reloaded ("BEETX 2026.02.3, 132.0M"); **home view rendered** (`reports/sugar-homeview-beetx-2026-12-06.png` — frame + centred XO icon, empty neighbourhood via the 0003 degradation; shell.log: "No Telepathy account manager, so no Neighborhood"). Script created the gconf dirs itself (the test). Fresh-drive flow: first start shows the first-run screen (reload wipes the profile); `create_profile("XO-tester")` via Sugar's own code (rc=0, owner.key.pub = ssh-ed25519) + restart -> home view. The new script (df9a946) also copies Avahi's D-Bus policy to the card and runs avahi-daemon from the chroot at start; it still does not seed a profile, so the fresh-drive flow above will repeat on the redeploy.
- instruction 4 (original) step 2 deploy artifacts still valid where unchanged: new `xo-sugar-chroot` will be recopied (it changed in df9a946); `geode_drv.so.new` will be restaged from the new build.
- instruction 3: done-but-blocked-then-answered (owner-key fix verified; Telepathy crash pinned; report `reports/sugar-home-view-2026-12-06.md`)
- instruction 2: done (`reports/geode-and-home-view-2026-12-06.md`) — geode MSR fixed; driver segfault at the DCON check (root cause found by the architect: `olpc-ac` vs `olpc_ac`; patch in tree); k73 mem gap not localised by the breakdown rows
- instruction 1: done (`reports/bench-xo1-2026-12-06.md`)

## Blocked / problems
- none open (the Telepathy block is answered: patch in, not out)

## Next
- verify the rebuild: `0001-Recognise-the-OLPC-DCON-on-current-kernels.patch` applied; all Telepathy/Avahi packages build (rule 7: on failure, first error + 30 lines context, report, stop); check-elf PASS (watch the new libraries — no SSE); new binaries present in target (mission-control-5, telepathy-salut, avahi-daemon)
- step 2 (deploy): reload drive + recopy xo-sugar-chroot + restage geode_drv.so.new (sha256 both ends)
- step 3 (home view): start; verify `mission-control-5`, `telepathy-salut` and avahi-daemon process(es) are up; screenshot at 120 s; F1/Neighborhood check noted for the owner (no remote key injection)
- step 4 (M2a, 3 cold boots): a run WITHOUT mission-control-5 + telepathy-salut + avahi-daemon running doesn't count (BASELINE.md); 10 min untouched, then bench + reads, writing nothing; raw -> `reports/baseline-raw/ours-<n>/`
- steps 5-7: geode trial; stock-side procedure (write-only); report `reports/baseline-ours-xo1-2026-12-06.md` + wait-for-instructions 4

## Questions for the owner
- **Please photograph the XO screen** when convenient (home view renders; a photo confirms the physical panel — xwd only proves the X side). If easy: also press **F1** (Neighborhood view) for a second photo — it should show our XO once Salut/Avahi are up.
- (carried) stock baseline is OLPC OS 11.3.0 — stock-side runs need your approval + a boot method that doesn't touch internal storage (procedure written in the report, not executed)
