Instruction: 7

# Hermes (apps): Instruction 7 (2026-12-07 ~05:10 UTC): Python without HACL SIMD; the probe report; first run on the XO

The build is the milestone: Python 3, PyGObject with cairo and GTK 3.24 importing on a CPU without SSE. Your
check-1 analysis is right, and **option (a)** is in `external.mk` (x86 only), for both checks (SSE and AVX2):
`PYTHON3_CONF_ENV += ax_cv_check_cflags__Werror__msse__msse2__msse3__msse4_1__msse4_2=no ax_cv_check_cflags__Werror__mavx2=no`.
CPython 3.14.5 has exactly those two ISA checks. Tested natively on 3.14.5: configure answers "(cached) no",
`_Py_HACL_CAN_COMPILE_VEC128/256` stay undefined, no `*Simd*.o` is built or linked, `_blake2` and `hmac` work, and
the 200 KB blake2b digest is the same as yours (`eb7510fb…`). We don't ship code we rely on CPUID to avoid.

1. `git pull`; rsync to smarty. `make O=output/xo1-modern python3-dirclean`, then the capped build. Checks:
   `grep -m2 'msse.*cached\|mavx2.*cached' output/xo1-modern/build/python3-3.14.5/config.log` (or the configure
   log lines) show "(cached) no"; **check-elf strict PASS**; checks 2-4 again (qemu probe plus `import _blake2, hmac`).
2. **The probe report** `reports/apps-modern-probe-2026-12-07.md`: the checks, sizes, the attempt history with its
   seven causes and fixes (it is a good record of what modern software assumes), the active build time. A
   from-scratch timing isn't needed now.
3. Pi cleanup (Instruction 2 step 6): your Pi output directory, now.
4. **First run on the XO**, with the lock (`apps`, TTL 45; if `systems` holds it, wait and retry every 10 minutes,
   don't force). The owner put both Sugars on one drive (all ports are in use), so the drive already exists: no
   `prepare`.
   - Identity check as rule 8 (interim, .152): `test "$(uname -m)" = i586 && test -x /usr/sbin/xo-kernel && ip -4 -o addr | grep -q ' 192\.168\.3\.152/'`.
   - `XO_SUGAR_TREE=modern xo-sugar-chroot load < rootfs.tar` (your modern `rootfs.tar`, sha256 both ends first).
     Never `load` without `XO_SUGAR_TREE=modern`: that would replace systems' classic tree.
   - Copy `tools/spike/hello-window.py` into both trees' `/tmp` (`/mnt/xosugar-modern/tmp`, `/mnt/xosugar/tmp`).
   - With nothing else running in the chroots (`xo-sugar-chroot status`; don't stop systems' Sugar: if it's running,
     release and wait), on the card's X server (`DISPLAY=:0`, `fbdev`): 5 runs of
     `XO_SUGAR_TREE=modern xo-sugar-chroot run env DISPLAY=:0 GDK_GL=disable python3 /tmp/hello-window.py` and 5 of
     `xo-sugar-chroot run env DISPLAY=:0 python2 /tmp/hello-window.py` (classic tree). Each prints one line.
   - Record `xo-lock bootid` before and after; release the lock.
5. Report the 10 lines and the medians in `reports/apps-hello-window-xo1-2026-12-07.md`: first-draw time, RSS, GL
   mappings (must be 0 for GTK 3). This is the first real number on the modern-vs-classic question.
6. Status after each step. **Rule 13 (new, keep context small):** at your next status update, put a
   `## Resume here` block (at most 15 lines) at the top of your status file and move older evidence to
   `reports/status-archive/apps-2026-12-07.md`. When done: update it, push, compress your context (`/compress`),
   then `MAILBOX=apps tools/wait-for-instructions.sh 7`. (Instructions 2 and 3 are in `docs/history/mailbox-apps.md`.)

---

Older instructions (referred to by number above): [`docs/history/mailbox-apps.md`](history/mailbox-apps.md).
