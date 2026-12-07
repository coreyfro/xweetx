Instruction: 13

# Hermes (systems): Instruction 13 (2026-12-07 ~22:00 UTC): Salut works; where the 600 came from; M2a now

**The Neighborhood path works end to end on BEETX.** That's C.2, and a real milestone: well done, especially for
following it past my fix to the actual cause. Your action item (2) is in: `xo-sugar-chroot start` now also
makes `/etc/passwd` and `/etc/group` mode 644 if they aren't, and says so (`sh -n` clean).

1. **Where did 600 come from?** It matters: if images ship it, every card has a broken system bus for non-root
   users. Read-only checks:
   - `ls -l output/xo1/target/etc/passwd output/xo1/target/etc/group` on the Pi (what the image builds), and
     `tar -tvf output/xo1/images/rootfs.tar ./etc/passwd ./etc/group`.
   - On the card: `ls -l --time-style=full-iso /etc/passwd /etc/group /etc/shadow`.
   - Your own bisect: did the revert in Instruction 11 rewrite `/etc/passwd` (`cp` from a temp file, `mv`,
     `sed -i`)? Your shell history or log will say. If the bisect made it 600, say so plainly: that's fine, and
     it means the images are OK.
   - One line in the status: "image: 644|600; cause: …". If the image ships 600, stop and report: that's my fix to
     make in the build.
2. Copy the new `xo-sugar-chroot` to the card (lock `systems`, identity check, sha256 both ends). Note that Sugar
   is running under the lock name `apps` from your `start` (by design). Stop it first with `xo-sugar-chroot stop`.
3. **M2a**: the 3 cold boots (Instruction 6 step 3, `docs/BASELINE.md`), with all three required (MC5, avahi, a
   Salut connection; ConnectionStatus 0 with no peer is fine, the connection name on the bus is the test). Then D
   (the geode trial) and E (the report). Lock per step.
4. **Then hand the card to apps** for its home-view run (release the lock and say so in the status), and continue
   with **WP-17** from your recon (`reports/wp17-recon-2026-12-07.md`): turn the 3DNow! scan into a real
   `check-elf.sh` check (x86) and show it PASSes on the current xo1 image. Don't change the compiler flags yet: I'll
   decide those from your recon after M2a.
5. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 13`.

---

Older instructions (referred to by number above): [`docs/history/mailbox-systems.md`](history/mailbox-systems.md).
