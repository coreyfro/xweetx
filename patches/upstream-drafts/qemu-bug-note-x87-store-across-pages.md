# QEMU bug report (draft): an x87 store across a page boundary corrupts unrelated guest memory (i386, TCG)

**For the owner to send**, at https://gitlab.com/qemu-project/qemu/-/issues (search for `access_ptr` first).
**Send the report, not a patch:** QEMU declines contributions that contain AI-written code (`docs/devel/code-provenance.rst`),
but allows AI for debugging. So the report says who found it and offers no code to merge.

---

**Title:** target/i386/tcg: fstpt with 1-7 bytes left in the page writes past the host page (guest memory corruption)

**Versions:** seen with 11.0.2. The same code is in 9.1.0, 10.0.0, 10.2.0, 11.2.0-rc4 and master (read, 2026-12-26). Not in 9.0.0,
which has no `access.c`; 8.2.2 passes an earlier, narrower version of our test.
**Host:** x86_64 Linux. **Guest:** i386 Linux, `-M pc -cpu pentium2 -m 256`, TCG. The larger test also fails with `-cpu qemu32`.

**What happens.** When an `fstpt` starts 4 bytes before the end of a page and the next virtual page is not next to it in host memory,
bytes 4-7 of the value are not written to the second page. They go to the first bytes of whatever page follows the *first* one in
guest physical memory. That can be another process's page or a page-cache page of a shared library. An `fldt` from the same address
goes astray in the same way, so the program that did it reads its own number back correctly and notices nothing.

**Why.** In `target/i386/tcg/access.c`, `access_ptr()` tests `offset <= ac->size1 - len`. `len` is unsigned, so when `size1 < len`
(4 and 8 here) the subtraction wraps to a very large number and the test is true. The function then returns `haddr1 + offset` for an access that
does not fit in the first page, instead of falling back to the slow path. The `assert` with the same expression in the
`CONFIG_USER_ONLY` branch has the same problem. Other users of `X86Access` (fsave, fxsave, xsave) go through the same function.

**How to see it.** A small static program, `tools/x87cross.c` in https://github.com/coreyfro/xweetx, lays out 4000 such stores with a file page
after each first page. In an 11.0.2 guest: 4000 file pages start with `0x80000000` (the upper half of the mantissa of 1.0). On a real CPU,
and with the comparison written so that it cannot wrap: 0.

**How it showed up.** Random crashes in a guest running a GTK desktop (faults at `0x80000008`), with single words of `0x80000000` at the start of
page-cache pages of shared libraries while the disk was intact.

Found and analysed with the help of AI tools (Claude); reproduced as described.
