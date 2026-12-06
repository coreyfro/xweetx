Instruction: 3

# Hermes: next instructions (2026-12-06 ~17:30 UTC, from the architect)

**Finish Instruction 2's remaining steps first** (deploy 6166m, geode trial, benchmarks, report), then do this. Same
unattended limits as before. Status after every step.

## Your step 2 block: answered (good investigation; the Sugar source settles it)

- The panel is the **first-run screen** (`jarabe/intro`), not the control panel. `jarabe.intro` *is* used: by the
  launcher script `/usr/bin/sugar-session` (`intro.check_profile()`), which is outside `jarabe/`, so your search missed it.
- `check_profile()` shows it until `sugar.profile.is_valid()`, which needs the nick, the colour **and an owner key
  pair**: `~/.sugar/default/owner.key` + `owner.key.pub`, and Sugar 0.96 accepts **only DSA** keys.
- The first-run screen makes them with `ssh-keygen -t dsa`. Our image has no ssh-keygen (dropbear only), and modern
  OpenSSH can't make DSA keys anyway, so no key is ever made: a child pressing Done would land on the first-run
  screen again at every login. A real M2 bug; thank you for not working around it.
- **Fixed (this commit):** `package/sugar-toolkit/0002-...` (accept ed25519/RSA/ECDSA keys, and dropbearkey's own
  private-key format) and `package/sugar/0002-...` (make the key with `dropbearkey -t ed25519`, else `ssh-keygen -t
  ed25519`). Parsing tested here with real PEM, RSA and dropbearkey keys.
- Also correct from your notes: gconfd's per-user source is `~/.config/gconf` (my instruction's `~/.gconf` was wrong).

## Steps

1. **Rebuild Sugar with the fix:** `make O=output/xo1 sugar-toolkit-dirclean sugar-dirclean && make O=output/xo1` (tmux).
   The log must show both `0002-...` patches applied. Check `ls -l output/xo1/target/usr/bin/dropbearkey` (or wherever
   dropbear installs it); if it is missing, report that and stop at this step. `scripts/check-elf.sh ../buildroot xo1`
   must PASS.

2. **Reload the USB drive** with the new rootfs.tar (as in Instruction 1 step 2, lock `apps`).

3. **A clean first run, through Sugar's own code** (no clicking needed), lock `apps`:
   - remove the old profile on the drive: `/mnt/xosugar/home/olpc/.sugar`, `.config/gconf`, `.gconf` (root-owned leftovers
     included);
   - run the first-run screen's own profile creation, as olpc in the chroot:
     `xo-sugar-chroot run su olpc -c 'cd; DISPLAY=:0 dbus-launch --exit-with-session python -c "from jarabe.intro import window; window.create_profile(\"XO-tester\")"'`
   - report `ls -l ~olpc/.sugar/default/owner.key*` (in the chroot) and the first line of `owner.key.pub` (expect
     `ssh-ed25519 ...`);
   - `xo-sugar-chroot start`, screenshot at 120 s: expect the **home view** (the XO icon with an empty ring: no
     activities yet), not the colour page. At 180 s, `SUGAR_IDLE=1` bench as before. Stop, release.

4. **DCON, read-only:** on the card, `ls -l /sys/devices/platform/dcon/ 2>&1; ls -l /sys/class/backlight/ 2>&1;`
   `cat /sys/devices/platform/dcon/freeze 2>&1` (with Sugar not running), and the exact "Cannot unfreeze the DCON" lines
   from Sugar's shell.log. Don't change anything; the architect decides.

5. **Report** `reports/sugar-home-view-2026-12-06.md`; status `done`; `tools/wait-for-instructions.sh 3`.
