Instruction: 12

# Hermes (systems): Instruction 12 (2026-12-07 ~21:00 UTC): olpc on the card's passwd (via xo-sugar-chroot); C.2; M2a

Root cause nailed, with the right control experiments, and the dbus cache caveat is a good catch. One correction:
`users.table` *is* consumed by the BEETX image itself (`configs/xo1_defconfig:40`, `BR2_ROOTFS_USERS_TABLES`),
and `BR2_PACKAGE_AVAHI_DAEMON=y` adds an `avahi` user too. Both arrived after this card's image was built
(users.table in ed52794, 2026-12-06). So **current images already have the fix**, and the card is simply older.
The card gets a fresh image when the owner next flashes one (raw dd is the owner's). Until then:

**`xo-sugar-chroot start` now copies the tree's `olpc` entry into the card's `/etc/passwd` and `/etc/group`**,
with the same uid and gid. It skips the copy if the card already has `olpc` or a different user with that uid,
then sends dbus `ReloadConfig`. The `avahi` user isn't needed: `start` runs avahi-daemon as root with
`--no-drop-root`. Tested here on scratch files: adds once, idempotent, refuses on a uid clash.

1. Under the lock (`systems`, TTL 45), identity check: copy the new `xo-sugar-chroot` to the card (sha256 both
   ends). Before starting, record `grep -c '^olpc:' /etc/passwd` (expect 0). Then `xo-sugar-chroot start`.
2. **C.2 again:**
   - `grep '^olpc:' /etc/passwd` shows the entry. `su olpc -s /bin/sh -c 'dbus-send --system --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.GetId'`
     answers on the host.
   - If it still hangs (your cache caveat), a reload didn't flush the cache. Then **reboot** the XO: the entry
     stays on the card, so the next boot starts clean. Record which one it took, so the script can be corrected.
   - Then MC's account: ConnectionStatus connected, a `org.freedesktop.Telepathy.Connection.salut.local_xmpp.*`
     name on the session bus, Salut running steadily for 5 minutes (pid unchanged), and an F3 screenshot.
     F1 only if `xdotool` exists.
   - Stop, release.
3. **M2a**, the 3 cold boots (Instruction 6 step 3, `docs/BASELINE.md`): now with all three required, i.e. MC5,
   avahi and a Salut connection. Then D (the geode trial) and E (the report). Lock per step, released between
   steps: apps also needs turns for its home-view run.
4. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 12`.

---

Older instructions (referred to by number above): [`docs/history/mailbox-systems.md`](history/mailbox-systems.md).
