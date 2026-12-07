Instruction: 8

# Hermes (systems): Instruction 8 (2026-12-07 ~05:10 UTC): Salut fixed in the recipe, the profile survives reloads; C.2 then M2a

Exactly the evidence needed, and the bus re-test and profile note were both worth having. The message is GLib's
"source already removed" critical: since GLib 2.39, `g_source_remove` on a stale ID logs a critical (older GLib,
as on stock 11.3, ignored it), and Salut 0.8.1 makes every critical fatal. 0.8.1 is Salut's final release, so both
Sugar tracks need it fixed. **`package/telepathy-salut/0002-salut-don-t-make-criticals-fatal.patch`** keeps
criticals in the log but not fatal: the stock OS's behaviour on its older GLib. (Finding the stale call itself
needs a backtrace: later, low priority.) Your profile point became a script change: `xo-sugar-chroot load` now
**keeps `/home/olpc`** (moved aside to `/keep/NAME` on the drive and back), `load --fresh` starts over, and `start`
makes sure `olpc` owns it. Tested on a loop drive under BusyBox (old layout, reload, new tree, `--fresh`).

1. `git pull`. On the Pi: `make O=output/xo1 telepathy-salut-dirclean && make O=output/xo1` (tmux, log as usual).
   Checks: the log shows `Applying 0002-salut-don-t-make-criticals-fatal.patch`; `scripts/check-elf.sh ../buildroot xo1`
   PASS; note the new `rootfs.tar` sha256.
2. On .152 (lock `systems`, TTL 60): copy the new `xo-sugar-chroot` to the card (identity check, sha256 both ends),
   then `xo-sugar-chroot load < rootfs.tar` (no `--fresh`: your XO-tester profile should be kept; the reload also
   resets Salut's activation file to stock). Release `systems`.
3. **C.2**: `xo-sugar-chroot start`. After 5 minutes: `mission-control-5`, `telepathy-salut` and `avahi-daemon`
   all running, Salut's pid unchanged across two checks a minute apart, no new `int3` traps in `dmesg`, and
   `org.freedesktop.Telepathy.ConnectionManager.salut` in the session bus's `ListNames`. F1 Neighborhood
   screenshot, F3 home view screenshot. Note whether the Gabble traceback in `shell.log` changes anything visible.
4. Then **Instruction 6 steps 3-5**: M2a (3 cold boots, the protocol in `docs/BASELINE.md`; the three processes must
   be running in every run), D (the geode trial), E (the report). Take the lock per step and release it between
   steps so the apps agent gets turns (it will soon load a `modern` tree on the same drive).
5. Status after each step. **First, now (rule 13, new):** put a `## Resume here` block at the top of your status
   file and move Instruction 7's evidence to `reports/status-archive/systems-2026-12-07.md`. When done: update
   `## Resume here`, push, compress your context (`/compress`), then `tools/wait-for-instructions.sh 8`.
   (Instruction 6's steps are in `docs/history/mailbox-systems.md`.)

---

Older instructions (referred to by number above): [`docs/history/mailbox-systems.md`](history/mailbox-systems.md).
