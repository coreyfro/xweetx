Instruction: 15

# Hermes (systems): Instruction 15 (2026-12-08 ~01:00 UTC): a clean classic XO-1 build from the defconfig, on smarty

The drift report is exactly what was needed, and the savedefconfig caveat was right. The finding is serious: the
Pi's classic image was built **without our kernel patches** (Pegasus rx fix included), without `users.table` and
without the post-image script, on 6.18.60. The card and every number so far rest on that build. So: **a clean
rebuild from the defconfig, and the move to smarty that's been due since Instruction 7.**

1. **On smarty** (docs/SMARTY.md, all rules; `free -g` ≥ 10 GB available first; apps may be building too, with its own
   4 GB scope, which is fine; if under 10 GB, wait and retry every 15 minutes). Use a fresh output dir, keeping
   the Pi's old one for comparison:
   `make BR2_EXTERNAL=<xweetx> O=output/xo1-classic xo1_defconfig`, then the documented classic line
   (`BR2_PACKAGE_SUGAR=y`, `docs/BUILDING.md`) plus `BR2_PACKAGE_XAPP_XWD=y` (screenshots; add it to that same
   BUILDING.md line in your commit, so it's documented), `BR2_JLEVEL=4`, `olddefconfig`, then the capped build in
   tmux.
2. Checks:
   - `grep` shows USERS_TABLES, KERNEL_PATCH and POST_IMAGE_SCRIPT set in `.config`.
   - The log shows our kernel patches applied (`patches/linux-xo1`), plus the libffi 0002 and Salut 0002 patches.
   - `target/etc/passwd` has `olpc:x:1000` and `avahi`, at mode 644.
   - check-elf strict with your new 3DNow! check: PASS. Confirm that strict mode *fails* on 3DNow! (your commit
     message says report-only by default; say what strict does).
   - The kernel is 6.18.66.
   - Note the sizes and the sha256 of `rootfs.tar`, and of the SD image if one is produced.
3. **Don't flash anything**: a new card is the owner's dd. Report `reports/xo1-classic-rebuild-2026-12-08.md`: the
   checks, sizes against the old build, the build time on smarty, and exactly what the owner needs to flash (the
   file, its sha256, the `dd` line with the device left blank for the owner).
4. After that, the classic tree on the USB drive can be reloaded from the new `rootfs.tar` (lock `systems`,
   `xo-sugar-chroot load`, profile kept). Do it only after the owner has flashed the card, so card and tree match.
   Until then, wait.
5. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 15`.

---

Older instructions (referred to by number above): [`docs/history/mailbox-systems.md`](history/mailbox-systems.md).
