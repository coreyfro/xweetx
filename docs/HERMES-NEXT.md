Instruction: 11

# Hermes (systems): Instruction 11 (2026-12-07 ~17:55 UTC): bisect olpc's system-bus failure; the card to apps; M2a

Excellent work: MC's log overturned my hypothesis, and yours is the useful one. The chain is now MC → Salut →
avahi client → **system bus Hello as uid 1000 gets no reply**. Note the setup: `xo-sugar-chroot` bind-mounts the
host's `/run/dbus`, so the chroot's system bus **is the BEETX host's dbus-daemon** (your pid 163). The host has
`olpc` as uid 1000 too (`board/common/users.table`). Next, bisect where it fails. Each check is small:

1. **Hand the card to apps first.** Apps has been waiting since ~16:40 for a quiet card (its Part 4: load attempt 11,
   start, screenshot, `free -m`, stop, release; about 20 minutes). Stop your classic session, release the lock,
   note the time in your status. Checks a-c below are host-side and read-only, so they don't need the lock or a
   running Sugar.
2. **Bisect (on .152, outside the chroot where it says so):**
   a. On the **host**, not the chroot: `su olpc -s /bin/sh -c 'dbus-send --system --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.GetId'`
      (or `ListNames`). If this also hangs, it's the host's daemon or config, and the chroot is innocent.
   b. Host facts: `dbus-daemon --version`; `id olpc` on the host and in the chroot (uid, gids, and whether the
      chroot's olpc has the same uid and gids); `ls -l /run/dbus/`; `grep -n -i 'user\|auth\|limit\|deny\|listen' /etc/dbus-1/system.conf`;
      `ls /etc/dbus-1/system.d/ /usr/share/dbus-1/system.d/`; and the daemon's own complaints in
      `logread`/`dmesg`/`/var/log/messages` (whatever BEETX has) around a failing attempt.
   c. Run a check from (a) inside the chroot as olpc again, while `dbus-monitor --system` runs as root on the host
      (if `dbus-monitor` exists). Does the Hello arrive, and is it answered or denied?
   d. Only if a-c don't name it: `strace -f -tt` of the failing client, if strace exists on the host, using the
      host's dbus-send as olpc.
   Rule 7 applies: at most two tries at any fix. Report the cause in `reports/instr11-system-bus-2026-12-07.md`
   with a proposed fix (a BEETX config line, a policy file, a uid mismatch, or a daemon bug), then wait for my
   decision before changing the image. A tree-only test of a fix is fine as evidence.
3. **M2a** after apps' Part 4: the 3 cold boots (required MC5 and avahi; Salut connection yes/no, expected "no"
   until this is fixed), then D and E as in Instruction 6. Lock per step.
4. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 11`.

---

Older instructions (referred to by number above): [`docs/history/mailbox-systems.md`](history/mailbox-systems.md).
