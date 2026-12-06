Instruction: 5
State: working
Updated: 2026-12-06 19:10 UTC
Step: A HALTED per instruction — telepathy-salut build failure (report below); everything else in the stack built OK. Proceeding with B (8.2 unit) while awaiting the architect on A.

## Where Instruction 5 stands
- **A (build): HALTED at telepathy-salut-0.8.1** (instruction: "If a Telepathy package fails: first error + 30
  lines context in your status, stop step A"). Build ran 18:36–18:56 UTC, tmux `instr4r`, log
  `build-logs/instr4r-rebuild-2026-12-06.log`, exit 2. Full 30-line context:
  `reports/salut-build-error-2026-12-06.txt`. **Everything else built and installed**: avahi-0.8 (avahi-daemon in
  target/usr/sbin), sqlite 3.51.3, telepathy-glib 0.18.2, mission-control 5.12.3 (target/usr/libexec/mission-control-5),
  python2-telepathy, sugar-0.96.3 (rebuilt without 0003), geode with the DCON patch (verified in
  `src/geode_dcon.c`: accepts `olpc-ac`, `olpc_ac` and the dcon freeze node; `geode_drv.so` rebuilt 18:54 UTC).
  - **Failure**: salut's Makefile builds `write-mgr-file` with the CROSS compiler (i386/musl PIE) and then RUNS it
    on the host to generate `salut.manager`:
    `../src/write-mgr-file > salut.manager` ->
    `i386-binfmt-P: Could not open '/lib/ld-musl-i386.so.1': No such file or directory` ->
    `make[4]: *** [Makefile:552: salut.manager] Error 255`
  - **Diagnosis** (host facts, read-only): the Pi's binfmt_misc has Debian's qemu-user entry `qemu-i386` ->
    interpreter `/usr/libexec/qemu-binfmt/i386-binfmt-P`, flags `POF`. With P, qemu resolves the ELF interpreter
    `/lib/ld-musl-i386.so.1` against the HOST root (Debian's wrapper points QEMU_LD_PREFIX at glibc multiarch),
    not the toolchain sysroot — so the musl loader is not found. Not an XO problem; a host-build-environment
    problem in a package that runs a target binary at build time.
  - **Candidate fixes for the architect (NOT executed — rule 6, and the instruction says stop step A):**
    1. env-only: `TELEPATHY_SALUT_MAKE_ENV="QEMU_LD_PREFIX=$PWD/output/xo1/host/i586-buildroot-linux-musl/sysroot"`
       (or export before make) so qemu finds the musl loader;
    2. patch salut to build `write-mgr-file` for the host (it's a trivial writer) — upstream-style fix;
    3. change the Pi's binfmt registration (host system change; least preferable).
  - check-elf NOT run yet (build incomplete). No second build started; no further dirclean.
- **B (8.2 unit): B.1 done** (RSA key `~/.ssh/id_rsa_xostock` + `Host xo1-82` in `~/.ssh/config`).
  **Waiting on the owner for B.2** (the one ssh-copy-id step — see Questions). Will poll with
  `ssh -o BatchMode=yes xo1-82 true` every 2 min (up to 60 min); meanwhile A continues.
- **C, D, E:** queued (C after A builds; D after C; E report at the end).
- Instruction 4's "without Telepathy" home-view evidence stays as history below; no M2a run was in progress when
  Instruction 5 arrived, so nothing to label/keep from that clause.

## Done (newest first)
- instruction 5 B.1: RSA-3072 key for stock XOs created (`~/.ssh/id_rsa_xostock`, no passphrase); `Host xo1-82`
  added to `~/.ssh/config` exactly as Instruction 5 B.1 specifies (rsa + ssh-rsa + legacy KEX for 8.2's OpenSSH)
- instruction 4 (revised) step 1 (running -> now tracked as Instruction 5 A): rebuild with the Telepathy stack
  (telepathy-glib 0.18.2 / mission-control 5.12.3 / salut 0.8.1) + Avahi + geode DCON patch; sugar dircleaned so
  it rebuilds without the removed 0003. Five-symbol check PASSED (`BR2_PACKAGE_TELEPATHY_GLIB/MISSION_CONTROL/
  SALUT=y`, `BR2_PACKAGE_AVAHI_DAEMON=y`, `BR2_GLOBAL_PATCH_DIR="$(BR2_EXTERNAL_OLPC_MODERN_PATH)/patches/global"`);
  avahi-0.8 downloaded; **sugar + geode both dircleaned** (instruction lists geode only; sugar's stale build dir
  had 0003 applied and 0003 is now removed from the tree — clean rebuild needed; noted for the record)
- instruction 4 (original) steps 1-3 — SUPERSEDED by the revision, kept for the record: 0003-based rebuild
  verified; drive reloaded ("BEETX 2026.02.3, 132.0M"); **home view rendered**
  (`reports/sugar-homeview-beetx-2026-12-06.png` — frame + centred XO icon, empty neighbourhood via the 0003
  degradation; shell.log: "No Telepathy account manager, so no Neighborhood"). Script created the gconf dirs
  itself (the test). Fresh-drive flow: first start shows the first-run screen (reload wipes the profile);
  `create_profile("XO-tester")` via Sugar's own code (rc=0, owner.key.pub = ssh-ed25519) + restart -> home view.
  The new script (df9a946) also copies Avahi's D-Bus policy to the card and runs avahi-daemon from the chroot at
  start; it still does not seed a profile, so the fresh-drive flow above will repeat on the redeploy.
- instruction 4 (original) step 2 deploy artifacts still valid where unchanged: new `xo-sugar-chroot` will be
  recopied (it changed in df9a946); `geode_drv.so.new` will be restaged from the new build.
- instruction 3: done-but-blocked-then-answered (owner-key fix verified; Telepathy crash pinned; report
  `reports/sugar-home-view-2026-12-06.md`)
- instruction 2: done (`reports/geode-and-home-view-2026-12-06.md`) — geode MSR fixed; driver segfault at the DCON
  check (root cause found by the architect: `olpc-ac` vs `olpc_ac`; patch in tree); k73 mem gap not localised by
  the breakdown rows
- instruction 1: done (`reports/bench-xo1-2026-12-06.md`)

## Blocked / problems
- **A (salut build): awaiting the architect** — failure + diagnosis + 3 candidate fixes above; evidence in
  `reports/salut-build-error-2026-12-06.txt`. C depends on A. B does not and continues.

## Next
- A: HALTED awaiting the architect's choice among the three fixes above (rule 6). On the answer: apply, rebuild
  salut only, then check-elf PASS + the three new binaries in target (mission-control-5, telepathy-salut,
  avahi-daemon)
- B: after the owner's ssh-copy-id — identity check (B3), sshd hardening from a kept-open session (B4), recon to
  /dev/shm (B5), one measurement run (B6) -> `reports/baseline-raw/stock82-1/`
- C: reload drive (lock `apps`), copy new `xo-sugar-chroot` + `S12dcon-access` (sha256 both ends), home view with
  mission-control-5 + telepathy-salut + avahi-daemon up, F1 Neighborhood screenshot (watch for the 8.2 unit),
  F3 home view; then M2a 3 cold boots -> `reports/baseline-raw/ours-<n>/`
- D: geode trial (Instruction 4 step 5 as written)
- E: `reports/baseline-ours-xo1-2026-12-06.md` + wait-for-instructions 5

## Questions for the owner
- **B.2 — the one step that needs the 8.2 unit's password (yours, never mine).** Please run on the Pi, and type
  the XO's password when asked:
  `ssh-copy-id -i ~/.ssh/id_rsa_xostock.pub xo1-82`
  (the `xo1-82` host entry is already in `~/.ssh/config`). I poll every 2 min and continue the moment it lands.
- (carried) Please photograph the XO screen when convenient (home view renders; a photo confirms the physical
  panel — xwd only proves the X side). If easy: also press **F1** (Neighborhood view) for a second photo — it
  should show our XO once Salut/Avahi are up.
- (carried) stock baseline is OLPC OS 11.3.0 — stock-side runs on the MAIN unit need your approval + a boot method
  that doesn't touch internal storage (procedure written in the report, not executed). The new 8.2 unit covers
  part of this need.
