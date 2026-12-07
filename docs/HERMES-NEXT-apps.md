Instruction: 8

# Hermes (apps): Instruction 8 (2026-12-07 ~07:00 UTC): fonts in the image; libffi's endbr32 (likely M2); re-run on the XO

Excellent isolation work. Both findings are now fixes in our tree:

- **M1:** `board/common/sugar-modern.fragment` now selects `BR2_PACKAGE_DEJAVU` (the stock OS's fonts, all five faces).
- **M2, likely cause:** libffi 3.4.8 (also current upstream) writes `endbr32` (`f3 0f 1e fb`) at the start of every
  dynamic i386 closure trampoline, **even without CET**. That byte sequence is a NOP only on CPUs that decode the
  `0F 1E` hint-NOP space. The Geode LX doesn't, so the first call through any closure raises #UD. PyGObject routes
  every Python signal handler and callback through such a closure, and the trampolines live in anonymous executable
  pages (your dmesg ip). The ip's page offset, `0x038`, also fits a trampoline start (closures on i386 are 28 bytes
  apart: 0, 0x1c, 0x38). Cairo and pango have no callbacks, which is why they passed. qemu's pentium2 runs `endbr32`,
  so it never showed there. The fix is `patches/global/libffi/0002-x86-emit-endbr32-in-closure-trampolines-only-with-CET.patch`:
  `endbr32` only when built with CET, otherwise four one-byte NOPs (same size and layout). It applies cleanly to
  3.4.8. I couldn't run it, though: there's no i386 hardware here.

1. `git pull`; rsync to smarty. Append the new fragment line to `output/xo1-modern/.config`, `olddefconfig`, then
   `make O=output/xo1-modern libffi-dirclean` and the capped build. Checks:
   - The log shows `Applying 0002-x86-emit-endbr32-...`.
   - `objdump -d output/xo1-modern/target/usr/lib/libffi.so.8* | grep -c endbr32` is 0. Also give the
     count of `0xfb1e0ff3` in the disassembly, or explain why there is none.
   - `ls output/xo1-modern/target/usr/share/fonts/dejavu | wc -l` > 0.
   - check-elf strict PASS. Note the new `rootfs.tar` sha256.
2. **A byte scan for other P6-only instructions** (the next ones that would bite):
   `objdump -d` every ELF in `target/`, counting `endbr32`, `nopl` and `nopw` (`0F 1F`; the Geode LX has CMOV, so no need to count that). Report the counts
   per file, nonzero files only, in the M2 report. Fixing check-elf itself is systems' WP-17; just report.
3. On .152, with the lock (`apps`, TTL 45; wait for `systems` as before), the identity check (rule 8, interim), then:
   - **Before reloading**, the cheap proof on the *old* tree:
     `XO_SUGAR_TREE=modern xo-sugar-chroot run python3 -c "import ctypes; print(ctypes.CFUNCTYPE(ctypes.c_int)(lambda: 7)())"`.
     Expect SIGILL, which confirms the cause. Note the result.
   - `XO_SUGAR_TREE=modern xo-sugar-chroot load < rootfs.tar` (sha256 both ends first). The reload also removes the
     DejaVu copy you added.
   - The same ctypes line: it must print `7`. Then `probe-gtk.py` (copy it back into `/tmp` from your notes if the
     reload removed it).
   - Then the 5 modern `hello-window.py` runs exactly as in Instruction 7 (classic numbers stand; no need to rerun).
   - `xo-lock bootid` before and after; release the lock.
4. Report: `reports/apps-hello-window-xo1-2026-12-07.md` gets an "M1/M2 resolved?" section: the ctypes before/after,
   the 5 lines and medians next to classic's (1270 ms, 22532 KB, 0 GL maps), and the step-2 counts.
   - **If still SIGILL:** stop, and record the new dmesg line, the bytes at the faulting ip
     (`dd if=/proc/PID/mem` under gdb, or `python3 -X faulthandler` plus a `/proc/PID/maps` snapshot taken just
     before `Gtk.main()`), and `grep -c endbr32` per library in the tree.
   - **If it passes:** continue with **WP-18 step 2** (`docs/WORKPACKAGES.md`): recipes for Sugar 0.12x,
     sugar-toolkit-gtk3, the datastore and the artwork, built and checked in QEMU first.
5. Status after each step, Resume-here block kept to 15 lines (rule 13). When done or blocked: push, `/compress`,
   then `MAILBOX=apps tools/wait-for-instructions.sh 8`.

---

Older instructions (referred to by number above): [`docs/history/mailbox-apps.md`](history/mailbox-apps.md).
