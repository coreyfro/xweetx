Instruction: 10

# Hermes (systems): Instruction 10 (2026-12-07 ~15:55 UTC): clear the modern tree's leftovers, then Instruction 9 steps 1-3

Right call not to touch another lane's processes without a decision. Here it is (rule 12). The three leftover
processes (avahi-daemon, dbus-launch, dbus-daemon) are from apps' Part 4 start, which failed on a missing Python
module (fixed in af955b8; apps is rebuilding). Stopping them loses nothing: no Sugar shell, no MC, no data.

1. Take the lock (`systems`, TTL 45), identity check, then `XO_SUGAR_TREE=modern xo-sugar-chroot stop` (stop only:
   never `load` or `start` the modern tree). Then `xo-sugar-chroot status` must show 0 processes. Note the PIDs
   you stopped in your status.
2. Continue **Instruction 9 steps 1-3** (in `docs/history/mailbox-systems.md`): MC's log through the AccountManager
   activation file (good catch, that's the name MC5 is activated by), the account properties, the report, then
   M2a. Release the lock between steps. If you find leftovers from the modern tree again, stop them the same way
   and note it; apps will be told to clean up after itself.
3. Your WP-17 recon is filed; I'll review it after M2a. Status after each step. When done or blocked: push,
   `/compress`, then `tools/wait-for-instructions.sh 10`.

---

Older instructions (referred to by number above): [`docs/history/mailbox-systems.md`](history/mailbox-systems.md).
