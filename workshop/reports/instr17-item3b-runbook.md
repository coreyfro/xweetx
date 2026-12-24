# Instruction 17 item 3b runbook (modern home view on .152) — prepared 2026-12-08 ~21:45 UTC

Prepared while attempt 14 builds and the owner decides the two blockers in HERMES-STATUS.md
("For the owner": 1 = USB drive repair, 2 = attempt-13 rebuild vs. existing before-data).
Everything below is read from the machines/repo, not remembered. Run only after the owner's GO.

## Preconditions (verified 2026-12-08 ~21:00 UTC, re-verify before running)

- .152 up, identity `i586`, lock free, chroot unmounted, 0 processes, X not running.
- USB drive /dev/sda (LABEL=XOSUGAR) writable — **blocked until the owner decides** (journal
  corrupt; `e2fsck -fy` pending OK, or reformat). Classic tree already backed up:
  smarty `~/Build/Personal/usb-backup/trees-classic-2026-12-08.tar` sha256 `f4a4495d…652`.
- Tree to load: **attempt 13** (the "before") — needs the rebuild decision; its tar was wiped by
  the FRESH attempt-14 build. Rebuild recipe (owner option A): worktree `~/Build/Personal/xweetx-a13`
  on smarty already prepared (ba51a73 + current build.sh, sha256 `2684e268…526`; verified: no
  asyncio patch dir, no IOPL in linux.fragment, sugar-modern.fragment identical to HEAD,
  PYEXPAT=y arrives via the select chain — present in the current .config). Build command, after
  attempt 14's tar is saved aside (FRESH wipes output/xo1-modern):
  `cd ~/Build/Personal/xweetx-a13 && FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`
  Expected: import probe OK, check-elf strict PASS, tar sha256 recorded (must differ from 3e10be8a…190).
- Attempt 14 (the "after"): tmux `modern14` on smarty, log `~/Build/Apps/build-logs/xo1-modern14.log`.

## Sequence (each step carries the rule-8 identity check where it writes on .152)

1. **Lock** (single slot, survives reboots; `xo-sugar-chroot start` re-takes it as `apps` by design):
   `ssh root@192.168.3.152 '/usr/sbin/xo-lock take apps "instr17-3b modern home view" --ttl 90'`
   Record `xo-lock bootid` (rule 10) before any measurement.
2. **fbdev conf on the host** (Instruction 18: exactly what post-build.sh writes; identity check first):
   `ssh root@192.168.3.152 'test "$(uname -m)" = i586 && test -x /usr/sbin/xo-kernel && ip -4 -o addr | grep -q " 192\.168\.3\.152/" && mkdir -p /etc/X11/xorg.conf.d && cat > /etc/X11/xorg.conf.d/10-fbdev.conf' <<'EOF'
# XO-1: geode_drv segfaults at startup (workshop/reports/geode-and-home-view-2026-12-06.md); fbdev until it is fixed.
# Written by board/common/post-build.sh.
Section "Device"
    Identifier "fb"
    Driver "fbdev"
EndSection
EOF`
3. **Start X** (host): `ssh root@192.168.3.152 '/etc/init.d/S40xorg restart'` then verify:
   `pgrep` is absent on the card — use `ps w | grep Xorg` and `tail /var/log/Xorg.0.log`
   (expect: fbdev driver, no geode, no "Segmentation fault"). X args come from S40xorg:
   `:0.0 vt01 -s 0 -noreset -allowMouseOpenFail`.
4. **Card-side session check**: `/usr/bin/xweetx-session` (S90) is NOT running now (died at boot when
   geode X crashed). For 3b (no reboot) it stays dead — nothing to do. For 3d's reboots it WILL start
   card-side Sugar at boot (new card has S90; the baseline card predated it — disclose in the 3d
   report): kill it with `/etc/init.d/S90xweetx-session stop` right after each boot, before the
   chroot start. No card writes (the XWEETX_ENABLE=0 route would write /etc/default — avoid unless
   the architect rules otherwise).
5. **Load the tree** (dropbear: no scp — SSH pipe; `load` keeps /home/olpc unless --fresh):
   `ssh smarty 'cat <tar path>' | ssh root@192.168.3.152 'test "$(uname -m)" = i586 && XO_SUGAR_TREE=modern /usr/sbin/xo-sugar-chroot load'`
   (For 3d/classic: `XO_SUGAR_TREE` unset → classic tree; the drive's classic tree is intact — or
   restore from the smarty backup tar if the drive was reformatted.)
6. **Start**: `ssh root@192.168.3.152 'XO_SUGAR_TREE=modern /usr/sbin/xo-sugar-chroot start'`
   (takes the apps lock itself; waits for Sugar). Home view = the goal; watch
   `<mount>/tmp/xo-sugar.log` and `ps w` for sugar-session/metacity. Attempt 12 died with
   `No module named 'xml'`; attempt 13+ has xml (verified in its target).
7. **Measure** (Instruction 17 3b + 18 item 2): F3-equivalent home-view screenshot
   `ssh root@192.168.3.152 'XO_SUGAR_TREE=modern /usr/sbin/xo-sugar-chroot run xwd -root -display :0 -silent' > shot.xwd`
   → `convert shot.xwd shot.png` on the Pi. **xwd is NOT in the modern tree** (`BR2_PACKAGE_XAPP_XWD
   is not set` in the attempt-14 .config; the classic fragment ships it) — for modern runs use the
   HOST's `/usr/bin/xwd` (present on the card) against `:0` from the host instead of the chroot.
   `free -m`; hello-window time to first window: the probes that were in trees/modern/tmp/ are
   GONE (the attempt-12 load emptied tmp/), but the measurement script is checked in:
   `workshop/reports/baseline-raw/hello-window-breakdown.py` (per-stage marks, py2+py3; stream it to the
   XO with an SSH pipe — dropbear has no scp — and run per the procedure in
   `workshop/reports/apps-hello-window-xo1-2026-12-07.md`, GDK_GL=disable, 3 runs). The 2026-12-07 figure
   to beat: 5.9 s first draw; `LD_DEBUG=statistics` on the Gtk
   import (Instruction 17 3c); `-X importtime` for the asyncio lines (Instruction 18 item 2:
   "If anything in Sugar imports asyncio itself, name it, don't fix it"). 3 runs each where asked.
8. **Stop + clean**: `xo-sugar-chroot stop`, verify 0 processes, release the lock
   (`xo-lock release apps`) when the whole item is done.

## Lock plan for 3d (M2a re-run, 3 cold boots)

Take `apps` once for the whole session (`--ttl 240`); the lock lives on XOBOOT and survives reboots.
Per run: cold reboot (`ssh 'sync; reboot'`, as the baseline did — disclosed), record bootid, kill
S90's session, chroot mount+start (classic tree), home view, 10 min untouched, measure read-only
(`SUGAR_IDLE=1 sh -s < tools/xo-bench.sh` + the baseline's read-only set), compare bootid after.
awk/sha256 attribution (Instruction 16 item 6) runs in the same session.

## Known traps

- **/var/log on .152 is a symlink to ../tmp (tmpfs)** — Xorg logs (and every log)
  are RAM-only and die with a reboot. Copy `/var/log/Xorg.0.0.log` off the card
  (SSH pipe) before any reboot, or the evidence is gone.
- `pgrep` does not exist on the card: use `ps w | grep …`.
- The drive mounts read-only with `norecovery` until repaired; never write to it before the repair.
- Attempt 12's tree is still on the drive (stale, no xml) — `load` empties only its own tree.
- The chroot shares the host's X: if X dies, Sugar dies; check Xorg.0.log first when a run fails.
- smarty is PST (UTC-8); .152 is UTC. Build times in logs are smarty-local.