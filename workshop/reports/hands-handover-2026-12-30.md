# Hands handover — 2026-12-30 07:00 session

The 07:00 procedure (Resume block 06:30 + A-406 §4 + A-403 §4 + A-405 §3), executed
on the bench XO-4 (192.168.3.53) by the 07:00 cron run. All commands run from the Pi
(agent); XO reachable over SSH (root, passwordless, Dropbear — no scp, so SSH pipes
and sha256 on both ends).

## 0. Lock

- `xo-lock` lives on the XO (`/usr/sbin/xo-lock`, repo source
  `board/common/rootfs-overlay/usr/sbin/xo-lock`), not in the Pi's `tools/` — the
  earlier `tools/xo-lock` ENOENT was a path confusion, not a missing tool.
- Released stale `cron-2155-k54` (`--force`; K54 ended 23:11, expired in duty but not
  in the registry), then took `cron-2170-hands` ("07:00 session: stage n91 files,
  A-405 trio, A-403 hands handover", `--ttl 120`). Held through the whole session;
  expires ~09:30.

## 1. A-406 §4 — N91 files staged into /root/n91/ (files only)

Source: smarty `~/n91-vm-test/` (verified 05:50 and re-pulled 07:24), Pi repo for the
two scripts. Path: smarty -> Pi `/tmp/n91-stage/` -> XO `/root/n91/` (SSH pipes).

| file | bytes | sha256 (first 16) | check |
|---|---|---|---|
| zImage (from zImage.n91) | 6596872 | bf791430b29b68c7 | OK vs sha256-n91.txt |
| one.dtb | 16502 | 9e8e15f4f37c6f47 | OK |
| two.dtb | 16490 | 750de21f57da4577 | OK |
| one.z | 6613374 | fdf7dfce2530748a | OK |
| two.z | 6613362 | 309e3bc2ff48f987 | OK |
| try-kernel.sh | 1158 | 15dadc15 (known-good) | identical Pi/repo/smarty |
| rescue.sh | 2457 | 0ce79d2e (known-good) | identical Pi/repo/smarty |

- `sha256-n91.txt` also copied (its `orig.dtb` line excluded — orig.dtb not in the
  A-406 §4 list). Scripts `chmod +x` on the XO.
- Sums verified on **both ends**: Pi (`sha256sum -c`) and on the XO itself
  (`grep -v orig.dtb sha256-n91.txt | sed s/zImage.n91/zImage/ | sha256sum -c -` ->
  all OK).
- **Nothing into /boot.** After the restart the kernel is still
  `6.18.70-olpcmodern` (N88) — the hands test runs on N88's kernel as planned.
- `/root/n91/` is on the stick's root partition (sda3 = `/`; the stick sda, a Kingston
  DataTraveler, **is** the boot disk: sda1=/boot, sda2=/home, sda3=/). Files persist
  across the restart (verified after reboot).

## 2. A-405 §3 — read-only trio, XO-4 side (done before the hands)

zForce = `/dev/input/event2` (from `/sys/class/input/*/device/name`).

1. **udevadm** (`udevadm info -q property -p /sys/class/input/event2 | grep ID_INPUT`):
   `ID_INPUT=1`, `ID_INPUT_TOUCHSCREEN=1`, `ID_INPUT_TABLET=1`, `ID_INPUT_TOUCHPAD=1`,
   `ID_INPUT_MOUSE=1` — all five flags set.
2. **xinput as Sugar's user** (Sugar runs as `olpc`, `DISPLAY=:0`, no XAUTHORITY in the
   session env): `xinput list` shows **Neonode zForce touchscreen = id 6, slave
   POINTER** (not a touchpad, not a tablet; the FSPPS/2 Sentelic pad is id 9).
   `xinput list-props 6`: Device Enabled = 1, coordinates identity, libinput Send
   Events Mode enabled, `Device Node = /dev/input/event2`.
3. **X log** (`/var/log/Xorg.0.0.log`, lines 143-155, extracted 07:31):
   libinput claims the device; `config/udev: Adding input device Neonode zForce
   touchscreen (/dev/input/event2)`; `event2 is tagged by udev as: Touchscreen`.
   Full extract saved for the report side-by-side (see anomaly 3 below about an
   earlier inconsistent extract).

**VM side: pending.** No XO-4 VM is running on smarty (only the three Dec-28 i386
XO-1 VMs; the A-406 §3 proof QEMUs exited on their own at 05:34). The pretend-finger
VM side needs a VM boot + the finger harness; left for the report completion /
architect's call rather than booting one mid-handover.

## 3. A-403 §4 — hands handover

1. **S05homewatch**: not present in `/etc/init.d/` (only S01growhome, S01seedrng,
   S40xo-mixer, ...). Nothing to turn off. (homewatch is the temporary restart-test
   service: "put in /etc/init.d/S05homewatch on the XO-4, take it out after" — it was
   taken out after K54. See anomaly 1 for an unexplained 07:11 touch.)
2. **S40xo-mixer**: the installed copy was the old XO-1-era staged version
   (`0e5a8518…`, A-234/K37, AC'97 only). Replaced with the current main version from
   `board/common/rootfs-overlay/etc/init.d/S40xo-mixer` (`e4a19d00…`, A-398:
   "XO-4's mixer opens at boot", RT5631 chip handling). Old kept as
   `/etc/init.d/S40xo-mixer.orig`. Mode 755.
3. **xo4-hands**: installed `4695c7f0…` != repo main `6c26b192…` (tools/xo4-lab/xo4-hands).
   Replaced from main; old kept as `/usr/bin/xo4-hands.orig`. Mode 755.
4. **One restart**: `tools/xo4-lab/restart.sh` over SSH — gate passed (olpc,xo-4 +
   PARTUUID=4f4c5043-03), `sync`, sysrq s+u, EC `4b` (never poweroff, never the chip
   watchdog — A-391). Back up in 67 s; Xorg, dropbear and Sugar (`dbus-run-session --
   sugar`, olpc) all running; `/root/n91/` intact.
5. **xo4-hands first question**: `echo q | /usr/bin/xo4-hands` as root ->
   ```
   --- 2026-12-30 15:30 6.18.70-olpcmodern
   1 of 11. The keyboard: does a key arrive when it goes down, or much later?
   When GO appears, press the letter A at once and hold it. Five times.
      Enter = start   s = skip   q = quit :
   Done, thank you. Tell Claude: "hands done".
   ```
   (The XO's clock is UTC; 15:30 UTC = 07:30 PST.) `/root/xo4-hands.txt` gained the
   new header line (it already had one from a 00:07 run).
6. **Machine is the owner's now** until "hands done": no restart, no test on it.
   Tones only from 08:00 and after "hands done" (A-403).

## 4. K57 (the night) — ended before 07:00, condition satisfied

- Runner gone before this run: no tmux server, no `night.py`/`run-night` process.
  Restart at 23:20:44 as tmux `k57b` proven from the pruned cron cache artifact
  `local-4034a0f4…_20261230T074044Z_….json` ("old night.py killed / k57b: 1 window
  created 23:20:44 / NEW HAMMER STARTED").
- `workshop/logs/k57-night.txt` = 26 data lines: ten `no-sugar` rows 23:11-23:20
  (pgrep bug) + 22 real minutes 23:21-**23:42**. The pane was the authoritative log;
  the tmux server is gone and post-23:42 lines were **not found** anywhere (repo,
  /home, /tmp, `find / -name night.txt`, pruned caches). Recorded honestly, not
  asserted.
- **A-403 §4 condition still holds**: hourly sum of /usr identical — `3d53dbfb` now
  (`find /usr -xdev -type f | sort | xargs md5sum | md5sum`, EXIT=0) == the 23:11 and
  23:21 K57 values. No freeze evidence: the machine never rebooted (boot 23:09 ->
  this run's 07:27 restart), no OOM in dmesg, Pi load 0.17.

## 5. Anomalies (reported, no action taken)

1. **07:09-07:11 unexplained touches on the XO**: PID files for NetworkManager, dbus,
   xorg, dropbear, avahi, chrony, xweetx-session rewritten 07:09-07:10 **without**
   restarting the services (their PIDs 208-311 are from boot); `/etc/init.d/` dir mtime
   07:11 (S05homewatch absent before and after); `/run/homewatch` written 07:11 with
   contents from the 23:09 boot window (uptime 25-128 s). No console activity (serial
   capture silent since 23:11:22 — any typing would echo), no SSH session besides
   this run's, no XO log trace (`/var/log/messages` empty in the window, histories
   clean). Cause unknown; machine healthy; all /run artifacts gone after the 07:27
   restart. Flagging for the architect.
2. **Serial capture writes to a deleted inode**: daemon pid 1161027
   (`capture-xo4-serial.py -d /dev/ttyUSB0`) holds its log fd open on a deleted inode
   (side effect of the 02:15 history-rewrite restore). Capture still works — proved
   across the restart: inode grew 411952 -> 429299 (+17,347 B of boot log, recovered
   to `~/xo4-serial-20261230-restart.log`). But the on-disk file is frozen; logs must
   be recovered via `cat /proc/1161027/fd/4`. Not killed/restarted (rule: never stop
   a process we didn't start in this session); restart decision is the architect's.
3. **X-log extract inconsistency**: a 07:22 grep of `/var/log/Xorg.0.0.log` showed
   zForce lines at 89-101 with different text than the 07:31 re-extract at 143-155
   (standard format, "tagged by udev as: Touchscreen"). The 07:31 extract is
   authoritative and is what this report uses.

## 6. Artifacts

- This report: `workshop/reports/hands-handover-2026-12-30.md`
- Serial logs (Pi only, gitignored, never committed — A-404/A-405):
  `~/xo4-serial-20261229-a.log` (411952 B), `~/xo4-serial-20261229-b-recovered.log`
  (identical bytes), `~/xo4-serial-20261230-restart.log` (restart boot log, 429299 B
  total inode).
- `/tmp/k57-usr-now.txt` (Pi): `3d53dbfb` + EXIT=0.
- `/tmp/n91-stage/` (Pi): the staged set + `sha256-n91.txt` (verified).
- Test images (n91-two-round.img, n91-one-jump{,2}.img) stay on smarty until K59 is
  done, for a re-run.