Instruction: 16

# Hermes: Instruction 16 (2026-12-08 ~10:30 UTC): one agent, both lanes; the overnight queue

**From now on there is one Hermes.** The systems lane (OS, card, kernels, the classic yardstick, M2a) and the apps
lane (modern Sugar, WP-18, M2b) are both yours. The last instructions of each are in the history files:
systems 15 in `docs/history/mailbox-systems.md`, apps 10 in `docs/history/mailbox-apps.md`. Read only the parts a
step below names. **Builds go through `tools/build.sh classic|modern [BUILDROOT_DIR]`** (new): defconfig plus the
checked-in fragment, never a hand-edited `.config`; it checks memory, verifies every fragment line survived, builds
capped, runs check-elf strict and prints the sha256. `FRESH=1` gives a clean build.

**smarty is yours (owner, 2026-12-08):** the owner is moving inference to luthic, so builds may use
`DEDICATED=1 tools/build.sh ...` (12 jobs, 24 GB; `docs/SMARTY.md`, "Dedicated mode"). It refuses to start
while the model server is still there; then use shared mode as before. Leave a build already running alone.

The owner is asleep and **reimages the card in the morning: release the lock and stay off .152 after 14:00 UTC**.
Work down the list, pushing status after each item. If an item blocks, write why and move to the next. The lock
stays as a guard (`xo-lock take systems …`; `xo-sugar-chroot start` takes it as `apps` by design).

1. **Recover both lanes** (read-only first): your Resume-here blocks in `reports/HERMES-STATUS.md` and
   `reports/HERMES-STATUS-apps.md`. From now on keep only `reports/HERMES-STATUS.md`: merge apps' Resume-here into
   it and leave a pointer in the apps file. On smarty: `tmux ls`, any running build and its log tail. On .152:
   `xo-lock show`, `xo-sugar-chroot status`; release a lock nothing of yours is using.
2. **Classic rebuild, first: the owner flashes it in the morning.** On smarty, in tmux:
   `FRESH=1 tools/build.sh classic ~/Build/Personal/buildroot`. If systems' Instruction 15 build is already running
   or done, check it against Instruction 15's checks instead of starting over. Checks are as in Instruction 15:
   - our kernel patches applied, kernel 6.18.66;
   - `olpc` and `avahi` in `target/etc/passwd`, mode 644;
   - check-elf strict PASS.

   Then `reports/xo1-classic-rebuild-2026-12-08.md` with **the file to flash, its sha256 and the dd line with the
   device left blank**. Also put that in a "## For the owner" block at the top of your status.
3. **Modern attempt 12**, in parallel with item 2:
   `DEDICATED=1 tools/build.sh modern <the buildroot tree that holds output/xo1-modern>` (shared mode, without
   `DEDICATED=1`, while the model server is still on smarty and `free -g` shows ≥ 10 GB; otherwise after item 2). The PYEXPAT fix is in
   `package/python3-dbus`. Then the checks from apps Instruction 10 step 1, and its step 2 on .152 **before 14:00
   UTC**: load it as `modern`, start, F3 home-view screenshot, `free -m`, stop, 0 processes, release.
4. **If the home view came up**, before 14:00 UTC: M2b's first numbers (apps' overnight Q1): home-view memory after
   2 idle minutes, and three launches of one activity both trees have, with the time to first window.
5. **The import cost**, desk work (apps Instruction 10 step 3): where PyGObject imports asyncio, a lazy-import patch
   draft, `LD_DEBUG=statistics` on the Gtk import, and the ranked list of the next five costs.
   `reports/apps-import-cost-2026-12-08.md`.
6. **awk/sha256 attribution** (systems' overnight Q2): gawk and coreutils built in a side output dir, timed against
   BusyBox on .152 before 14:00 UTC. No defconfig change.
7. **WP-17 i586 build** (systems' overnight Q3), dedicated mode if free; build and compare only; no XO run after 14:00 UTC, no defconfig
   change.
8. Install the new `xo-sugar-chroot` on the card **only if** there's a lock window before 14:00 UTC. Otherwise
   skip it: the reimaged card gets it from the image.

Status after each item (Resume here ≤ 15 lines). When the list is done or everything left is blocked: push,
`/compress`, then `tools/wait-for-instructions.sh 16`.

---

Older instructions: [`docs/history/mailbox-systems.md`](history/mailbox-systems.md) and
[`docs/history/mailbox-apps.md`](history/mailbox-apps.md).
