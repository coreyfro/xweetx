Instruction: 5
State: blocked
Updated: 2026-12-06 20:10 UTC
Step: A build EXIT=0 (salut fixed by 2cad079) but **check-elf FAIL: libgnutls SSE** — blocked, awaiting architect. B DONE (all six sub-steps). C/D/E blocked on A.

## Where Instruction 5 stands
- **A (build): build completes EXIT=0** (tmux `instr5a`, log `build-logs/instr5a-salut-resume-2026-12-06.log`;
  the 0001 prebuilt-manager patch applied as specified). Verified per your checklist:
  `target/usr/share/telepathy/managers/salut.manager` (4651 B, local-xmpp + OLPC interfaces) and
  `target/usr/libexec/telepathy-salut` (651660 B) both present. **But `scripts/check-elf.sh ../buildroot xo1`
  FAILS**: `xo1 SSE: 2195 instructions in /usr/lib/libgnutls.so.30.42.0` (467 ELF scanned; Instruction 3's PASS
  was 427 ELF / 0 SSE — this is new with the Telepathy stack).
  - **Forensics**: `package/telepathy-salut/Config.in:11` selects `BR2_PACKAGE_GNUTLS` (gnutls 3.8.13, pulled in
    by salut via libwocky TLS — `target/usr/lib/telepathy/salut-0/lib/libwocky-telepathy-salut-0.8.1.so` links
    libgnutls). The 2195 SSE instructions are ONE contiguous block (0x11b203–0x11f9f2, ~19 KB) = **nettle
    3.10.2's x86 assembler** (config.log: "Looking for assembler files in x86", links `x86/aes-encrypt-internal.asm`
    etc.). The library has 16 `cpuid`/`xgetbv` sites (nettle runtime CPU dispatch), so the Geode would likely never
    *execute* the SSE paths — but the project policy is strict zero-SSE, and dispatch correctness on Geode LX is
    untested.
  - **Options for the architect (rule 6 — shared package set, your call; nothing changed by me):**
    1. nettle without x86 asm: `NETTLE_CONF_OPTS += --disable-assembler` (pure-C crypto; slower AES, safe on LX);
    2. keep asm but prove runtime dispatch on the real Geode (SIGILL watch during a salut TLS handshake) and add a
      documented check-elf exception for libgnutls;
    3. drop TLS from the salut path if upstream allows (likely not — local-xmpp uses TLS).
  - Until resolved: C cannot ship this rootfs (M2a would measure an image that fails our own gate).
- **B (8.2 unit): DONE, all six steps** — details in Done below. Unit left running (control unit), key-only SSH,
  fallback session closed.
- **C, D, E: BLOCKED on A's check-elf.**
- Instruction 4's "without Telepathy" home-view evidence stays as history below; no M2a run was in progress when
  Instruction 5 arrived, so nothing to label/keep from that clause.

## Done (newest first)
- instruction 5 B.6 (stock measurement run 1, `reports/baseline-raw/stock82-1/`): cold boot 19:48:11, SSH back
  19:49:57, Sugar up 19:50:13, measured untouched at 20:00:30 (uptime ~12 min). bench.txt: awk 8.68 s,
  python-loop 10.25 s, py-start x5 0.55 s, md5/sha1/sha256 64 MB 3.10/7.75/12.91 s, dd zero 1044 MB/s,
  used 93,400 kB, swap 0. system-reads.txt: MemTotal 233,108 / MemFree 81,236 / Cached 58,708; collab processes
  = avahi-daemon x2 (main + chroot helper), sugar-presence-service, telepathy-salut — **no mission-control-5**
  (Sugar 0.82 talks to Telepathy directly) and no Gabble. Context: 8.2 = Sugar 0.82; second data point, headline
  A/B stays on the main unit vs 11.3.
- instruction 5 B.1-B.5 (commit f0b2cad): RSA-3072 key + `xo1-82` host block; owner's ssh-copy-id landed 19:29;
  identity check PASS (`IDENTITY: STOCK-82-OK`, /etc/olpc-release=8.2, kernel 2.6.25-20080925.1.olpc,
  OpenSSH_5.1p1/OpenSSL 0.9.8g, hostname xo-2B-E7-47, fw Q2E45); known_hosts had a stale entry for .118 (the
  documented "ghost" — old ED25519 key; responder verified as the XO via `SSH-2.0-OpenSSH_5.1` banner before
  clearing); sshd hardened from a kept-open fallback session (backup `/etc/ssh/sshd_config.orig-beetx`,
  PasswordAuthentication no, ChallengeResponseAuthentication already no, PermitRootLogin without-password appended,
  `sshd -t` clean, service restarted; verified: key auth OK, password refused
  "Permission denied (publickey,gssapi-with-mic)"); recon to /dev/shm (tmpfs confirmed first) sha256
  f41231e1...c48 identical both ends, committed `recon/2026-12-06/xo-recon2-xo-1-20261206T193955Z.tar.gz`,
  /dev/shm cleaned.
- instruction 5 A (resume): architect fix 2cad079 pulled; `telepathy-salut-dirclean && make` EXIT=0 in tmux
  `instr5a`; 0001 patch applied (log shows "Applying 0001-data-install-a-prebuilt-salut.manager..."); salut.manager
  + telepathy-salut in target as specified; binfmt untouched. check-elf FAIL (see above) — first strike, stopped.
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
- **A (check-elf FAIL: libgnutls SSE x2195, nettle x86 asm): awaiting the architect** — forensics + 3 options at
  the top of this file. C/D/E all depend on it. salut itself is fixed and installed.

## Next
- A: on the architect's answer (inline here or Instruction 6): apply, rebuild the affected package(s),
  check-elf PASS, then C
- C: reload drive (lock `apps`), copy new `xo-sugar-chroot` + `S12dcon-access` (sha256 both ends), home view with
  mission-control-5 + telepathy-salut + avahi-daemon up, F1 Neighborhood screenshot (watch for the 8.2 unit),
  F3 home view; then M2a 3 cold boots -> `reports/baseline-raw/ours-<n>/`
- D: geode trial (Instruction 4 step 5 as written)
- E: `reports/baseline-ours-xo1-2026-12-06.md` + wait-for-instructions 5

## Questions for the owner
- (resolved 19:29 UTC, thank you) B.2 ssh-copy-id landed; B.3-B.6 completed on the 8.2 unit.
- (carried) Please photograph the XO screen when convenient (home view renders; a photo confirms the physical
  panel — xwd only proves the X side). If easy: also press **F1** (Neighborhood view) for a second photo — it
  should show our XO once Salut/Avahi are up.
- (carried) stock baseline is OLPC OS 11.3.0 — stock-side runs on the MAIN unit need your approval + a boot method
  that doesn't touch internal storage (procedure written in the report, not executed). The new 8.2 unit covers
  part of this need.
