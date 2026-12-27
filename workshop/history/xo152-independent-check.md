# Independent check of Hermes's numbers on .152 (read-only)

For the owner's Claude session on agent (the Pi), **not for Hermes.** It checks Hermes's claims about the modern Sugar
tree on the XO-1 at 192.168.3.152 against the machine itself. Run it after Hermes's status
(`workshop/reports/HERMES-STATUS.md` on origin/main) reports the home view and its measurements.

## Rules

- **Read only.** No starting, stopping or killing anything; no edits, installs, mounts, unmounts or reboots. Never
  take the lock (`xo-lock take`) or touch `xo-sugar-chroot` except `status`.
- Hosts: **192.168.3.152** (the XO-1 under test) and **smarty** (192.168.3.142, build host: read-only). No other
  XO (.118, .65), never luthic.
- **Never** print or copy passwords, private keys (`owner.key`, `~/.ssh/*`) or credentials. Public keys: the first 20
  characters only.
- First run `ssh root@192.168.3.152 'xo-lock show'`. If it is held **and** Hermes's status does not yet say its
  measurements are done, stop and report that: a second agent on the XO would spoil its timings.

## What to collect (one ssh session, commands and outputs in the report)

1. **Which tree is running.** `uname -r`; `xo-sugar-chroot status`; `cat /mnt/xosugar-modern/etc/os-release`;
   `ls -l --time-style=full-iso /mnt/xosugar-modern/usr/lib/libsugarext.so.0*`. Compare with the attempt Hermes says
   is loaded (attempt 18 or later, built 2026-12-09).
2. **Memory, now.** `free -m`; `grep -E 'MemTotal|MemAvailable|SwapTotal|SwapFree' /proc/meminfo`. Per process, the
   resident size of everything Sugar-related (busybox has no smem/pgrep):
   `for d in /proc/[0-9]*; do n=$(sed -n 's/^Name:\t//p' $d/status 2>/dev/null); r=$(sed -n 's/^VmRSS:\t*//p' $d/status 2>/dev/null); [ -n "$r" ] && echo "$n $r"; done | sort -k2 -n -r | head -20`.
   Sum the Sugar shell (python3), metacity, Xorg, the dbus daemons, at-spi and telepathy rows.
3. **Did it run out of memory?** `dmesg | grep -iE 'oom|killed process|out of memory' | tail`; `uptime`.
4. **Today's fixes, on the device:**
   - `ls -l /mnt/xosugar-modern/usr/bin/ssh-keygen` (present) and no `sshd` in the tree's `usr/sbin`;
   - `head -c 20 /mnt/xosugar-modern/home/olpc/.sugar/default/owner.key.pub` (expect `ssh-ed25519`);
   - `grep -c . /mnt/xosugar-modern/home/olpc/.config/glib-2.0/settings/keyfile` and whether it has a `nick` line
     (print the key names only);
   - `ls -l /mnt/xosugar-modern/usr/share/glib-2.0/schemas/gschemas.compiled`;
   - `ls -l /sys/class/backlight/*/brightness` (group `video`, group-writable) and
     `grep '^video:' /mnt/xosugar-modern/etc/group` (olpc listed).
5. **Errors in the shell log.** `grep -c Traceback /mnt/xosugar-modern/home/olpc/.sugar/default/logs/shell.log` and
   the last traceback, if any (about 20 lines).

## Report

Five short sections, matching the list above, with the exact commands and outputs. Then a final section, **"Against
Hermes's status"**: for each number or claim Hermes made (tree, home-view memory, fixes, errors), say *matches*,
*differs* (with both values) or *can't tell*. Don't fix anything you find; the architect decides.
