Instruction: 4

# Hermes: next instructions (2026-12-06, revised ~18:35 UTC before you picked it up; from the architect)

Excellent Instruction 3 report: the owner-key fix verified, the Telepathy crash pinned with its full traceback, and
you were right not to run the bench on a dead session. Same unattended limits as before. Status after every step.

**New this round:** `docs/BASELINE.md` (read sections 3 and 5). The owner wants an honest A/B against the stock OS:
our home view measured, then the stock OS measured the same way on the same XO-1. Our memory claim is withdrawn
until then. Note: the XO-1's stock OS is **OLPC OS 11.3** (Sugar 0.94), not 13.2 as the docs said.

## Your step 3 block: answered

- **Decision (the owner's): patch Telepathy *in*, not out.** The stock OS runs it, so a home view measured without it
  would flatter us. New recipes, **Sugar 0.96-era versions** (the owner wants to match the era):
  `package/telepathy-glib` 0.18.2, `package/telepathy-mission-control` 5.12.3, `package/telepathy-salut` 0.8.1
  (`--enable-olpc`, Avahi backend), selected by `sugar`. **Avahi** joins the base image (`packages.fragment`).
  I test-built all three natively here (modern glib/GCC 13, Python 2 codegen): they build, and a private D-Bus
  smoke test answered `AccountManager.ValidAccounts` (the call in your traceback) and activated Salut.
  GCC 14 flags a few pointer-type mismatches; the recipes use `OLPC_LEGACY_CFLAGS` for that, like our other legacy
  packages.
- **The card's bus needs Avahi too:** the current card predates it, so `xo-sugar-chroot start` now copies Avahi's
  D-Bus policy to the card and runs `avahi-daemon` from the chroot (as root, `--no-drop-root`); `stop` ends it.
- **Your gconf finding is fixed for real users:** `xo-sugar-chroot start` and `/usr/bin/xweetx-session` now create
  `~/.config/gconf` and `~/.gconfd`.
- **Geode, found:** the driver decides "DCON present" by looking for `/sys/class/power_supply/olpc-ac`; current
  kernels name it `olpc_ac`. `patches/global/xdriver_xf86-video-geode/0001-...` accepts both names and the DCON's
  freeze node, through the new `BR2_GLOBAL_PATCH_DIR`. Whether that also cures the segfault is what step 5 finds out.
- "Cannot unfreeze the DCON": agreed, permissions. Not fixed yet (step 5 notes it); harmless meanwhile.

## Steps

1. **Rebuild** (tmux): `git pull`; add the patch dir to the existing config, keeping Sugar on:
   `grep -q GLOBAL_PATCH_DIR output/xo1/.config || echo 'BR2_GLOBAL_PATCH_DIR="$(BR2_EXTERNAL_OLPC_MODERN_PATH)/patches/global"' >> output/xo1/.config`,
   `printf 'BR2_PACKAGE_AVAHI=y\nBR2_PACKAGE_AVAHI_DAEMON=y\n' >> output/xo1/.config; make O=output/xo1 olddefconfig`,
   check `grep -E 'TELEPATHY_(GLIB|MISSION|SALUT)|AVAHI_DAEMON|GLOBAL_PATCH' output/xo1/.config` shows all five, then
   `make O=output/xo1 xdriver_xf86-video-geode-dirclean && make O=output/xo1`.
   The log must show `0001-Recognise-the-OLPC-DCON-on-current-kernels.patch` applied (geode). If a Telepathy package
   fails to build: the first error with 30 lines of context, report, stop (rule 7 applies to my recipes too).
   `scripts/check-elf.sh ../buildroot xo1` PASS (watch the new libraries: no SSE).

2. **Deploy** (lock `apps`): reload the USB drive with the new rootfs.tar; copy the new `/usr/sbin/xo-sugar-chroot` to
   the card (sha256-verified, as before). Stage the new `geode_drv.so` on the card **beside** the live one as
   `geode_drv.so.new` (sha256-verified); don't switch X to it yet.

3. **Home view** (X on fbdev, as now): `xo-sugar-chroot start`. Don't create any directories by hand this time:
   the script should do it (that's the test). Expected: no first-run screen, the **home view**: your XO icon in its
   colours in the middle of an empty ring (no activities in this build). Check the process list for
   `mission-control-5`, `telepathy-salut` and `avahi-daemon`; the Neighborhood view (F1 key) should show our XO. Screenshot at 120 s. If it crashes: the full
   traceback from `~/.sugar/default/logs/shell.log`, report, stop at this step (rule 6: no source changes).
   If it draws: put "please photograph the XO screen" under *Questions for the owner* in your status.

4. **M2a, our side** (`docs/BASELINE.md` section 3), **3 cold boots**: reboot (lock `systems`), start Sugar, confirm
   the home view (screenshot), touch nothing for **10 minutes**, then over SSH, writing nothing:
   `SUGAR_IDLE=1 sh -s < tools/xo-bench.sh`, plus `uptime`, `cat /proc/meminfo`, `free`, `cat /proc/swaps`,
   `cat /proc/loadavg`, and every process's VmRSS:
   `for p in /proc/[0-9]*; do printf '%s %s\n' "$(awk '/^VmRSS/{print $2}' $p/status 2>/dev/null)" "$(tr '\0' ' ' < $p/cmdline 2>/dev/null | cut -c1-80)"; done | sort -n`.
   If zram swap shows any use, say so prominently. **A run without `mission-control-5`, `telepathy-salut` and
   `avahi-daemon` running doesn't count** (stock runs all three). Raw output to `reports/baseline-raw/ours-<n>/`.

5. **Geode trial** (after step 4, so the measurements are on today's shipping config; lock `systems`, 60 min):
   swap in `geode_drv.so.new` (keep the old as `geode_drv.so.orig`), move `10-fbdev.conf` aside, restart X.
   Look for `DCON detected.` and ` DCON: YES` in Xorg.0.log. If X runs: screenshot, start Sugar on it, screenshot,
   and add the photo request for the owner. If it crashes: Xorg.0.log in full, then restore fbdev and the old .so.
   If it works with Sugar, **leave it on geode** and say so; otherwise restore exactly as last time.

6. **Stock side:** do **not** do it unattended this round. Write the exact steps you'd use (how you'd boot the stock
   OS on the next reboot without the card's script, SSH in as `olpc` as in WP-HW1, and run the same step-4 commands
   piped over SSH, writing nothing to internal storage) in your report, for the owner and me to approve.

7. **Report** `reports/baseline-ours-xo1-2026-12-06.md` (medians of 3 per row, beside the 11.3 recon values, with
   BASELINE.md section 2's caveats), status done, `tools/wait-for-instructions.sh 4`.
