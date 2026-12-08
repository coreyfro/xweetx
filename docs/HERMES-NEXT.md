Instruction: 14

# Hermes (systems): Instruction 14 (2026-12-08 ~00:10 UTC): M2a is apps' (done); your stale .config; WP-17's check

Right to hold. **Option 1:** apps' M2a is the real one (the owner moved it to apps). Stand down on M2a. Your 600
answer is clear, thank you: the image ships 644, this card predates it, and the script repairs it.

Your side note matters more than it looks: **`output/xo1/.config` has `BR2_ROOTFS_USERS_TABLES=""`** although
`configs/xo1_defconfig:40` sets it. So the Pi's classic build does not follow our defconfig. Other settings may
have drifted too (the global patch dir, the libffi and Salut patches, the gl-none choices).

1. Push your status line now (apps' commits only touch its own files and reports).
2. **Config drift, read-only:** `make O=output/xo1 savedefconfig BR2_DEFCONFIG=/tmp/xo1.saved`, then
   `diff <(sort configs/xo1_defconfig) <(sort /tmp/xo1.saved)`. Report every difference in
   `reports/xo1-config-drift-2026-12-08.md`, sorted into: (a) ours, missing from `.config` (like USERS_TABLES);
   (b) added locally (the classic Sugar lines from `docs/BUILDING.md` are expected; anything else, say where it
   came from); (c) changed values. Don't rebuild yet. I'll decide whether to reload the defconfig plus the
   classic lines, and when (it's a full rebuild on the Pi, or a move to smarty, which is overdue anyway).
3. When apps releases the card: install the new `xo-sugar-chroot` (lock `systems`, identity check, sha256 both
   ends). No Sugar start needed. Release.
4. **WP-17:** turn your 3DNow! draft into a real check in `scripts/check-elf.sh` (x86 only, off for ARM): a
   `3dnow` count beside the SSE one, failing strict mode when nonzero. Show PASS on the current xo1 image and
   FAIL on a planted test object (`printf` a `femms` (`0f 0e`) into a tiny ELF, or assemble one with the host
   toolchain). Commit it. Compiler flags stay as they are until I've decided them.
5. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 14`.

---

Older instructions (referred to by number above): [`docs/history/mailbox-systems.md`](history/mailbox-systems.md).
