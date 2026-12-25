# XO-1: "always a way in" installed and proven; kept log survives reboots; first Sugar session BLOCKED by the X stack

**Date:** 2026-12-06 (UTC times derived from device clocks + `uptime`)
**Agent:** Hermes (systems role, Pi 5). **Device:** XO-1 at 192.168.3.152, kernel `6.18.60-olpcmodern-k618d`.
**Repo:** 66ea5ff. **Status:** tasks 1-3 done with evidence; task 4 partially done — USB drive
prepared and loaded, but the Sugar session cannot start: **the card's X server cannot start**
(package-set problem, rule 6 → architect), and a second, smaller chroot bug (machine-id/D-Bus)
would block the session even with X fixed. Nothing on the card was broken to find this; the
drive is left mounted and loaded, ready for a session the moment X works.

## 1. "Always a way in" installed (task 1) — DONE

Installed over SSH (identity check `test "$(uname -m)" = i586 &&` on every write), sha256
compared on both ends:

| file | sha256 (Pi == XO) | mode |
|---|---|---|
| `/usr/sbin/xo-serial-console` | `ad7e7c4725a50138e1af36e668cd2aaa7912804d9da4be348bdea97c8f8fb52a` | 755 |
| `/usr/sbin/xo-serial-shell` | `24217bb52cdec339e906487f9df0e892b8415c15cd3337ad32e781d57c99c34f` | 755 |
| `/etc/default/syslogd` | `378592d8a8c7579346fa2f33ac65bc028de0423717c1e0b81bcff532883d9c75` | 600 (dir did not exist; created) |

Then on the XO: `mkdir -p /var/lib/xo-log`, inittab line `::respawn:/usr/sbin/xo-serial-console`
appended (it was not there), `kill -HUP 1`, `/etc/init.d/S01syslogd restart`.

Checks:

```
483 root  /sbin/syslogd -n -O /var/lib/xo-log/messages -s 256 -b 4
205 root  /bin/sh -l            <- the serial shell, fds 0/1/2 -> /dev/ttyUSB0
```

Note on the acceptance check `ps | grep getty`: getty does not stay in `ps` **by design** —
`xo-serial-console` execs `getty -n -l /usr/sbin/xo-serial-shell`, which execs `/bin/sh -l`,
all in the same pid (484 then, 205 after reboot). Verified attachment via
`ls -l /proc/<pid>/fd` (0,1,2 -> `/dev/ttyUSB0`) and `awk '{print $7}' /proc/<pid>/stat`
= 48128 = 188<<8 = ttyUSB0's device number.

`/var/lib/xo-log/messages` (on the card's ext4 rootfs, `/dev/root`) had fresh lines from the
first minute (syslogd start, dropbear auths).

The install and both reboots below also proved persistence: after each reboot, init started
`xo-serial-console` from the card's inittab (log line `starting pid 205 ... xo-serial-console`)
and `S01syslogd` sourced `/etc/default/syslogd` (syslogd up with `-O ... -s 256 -b 4`
without any manual step).

## 2. Serial way in, through the broker only (task 2) — DONE

```
$ tools/xo_serial_client.py status
{"ok": true, "mode": "linux", "received_bytes": 5235}

$ tools/xo_serial_client.py run 'echo SERIAL-OK; uname -r; uptime' --until '#\s*$' --timeout 20
$ tools/xo_serial_client.py read  --until '#\s*$' --timeout 15
echo SERIAL-OK; uname -r; uptime
SERIAL-OK
6.18.60-olpcmodern-k618d
 04:59:09 up  1:31,  load average: 0.13, 0.06, 0.01
#
```

One quirk worth knowing: the broker's first read returned the console **backlog** (kernel
messages + the shell banner + prompt), and `--until '#\s*$'` matched the stale prompt before
the command's output arrived — the `run` output ended at `#` with no `SERIAL-OK`. The command
had executed; a follow-up `read` returned its echo + output (above). Not a device problem;
the backlog simply pre-dates the send.

The backlog also showed a **physical adapter swap** at ~04:43-04:46 (t=4533-4615): the old
Apple adapter `enp0s15f5u3` went away (`-71` EPROTO then `-19` ENODEV, "(unregistered)"), a
new Asix adapter appeared as `enp0s15f5u2` (t=4608, `Link is Up - 100Mbps/Full`), and the
Kingston drive re-enumerated (t=4614). .152 kept working throughout.

## 3. Kept log survives reboots (task 3) — DONE (two reboots, see why)

Lock: `xo-lock take systems "log test" --ttl 30` before, `xo-lock release systems` after.

| boot | bootid | kept log after |
|---|---|---|
| C (pre-test) | `14aba05c-8360-48c8-b7b6-def2c60f416f` | 39 lines, 0x "Linux version" |
| D (reboot 1) | `28799063-1015-4216-a3ea-348f9937ba7c` | 479 lines, **1x** "Linux version" |
| E (reboot 2) | `6883acc2-419a-432b-89ac-2a2a3706836b` | 909 lines, **2x** "Linux version" |

```
$ grep -c "Linux version" /var/lib/xo-log/messages        (boot E)
2
74: Dec  6 05:09:25 ... kernel: [    0.000000] Linux version 6.18.60-olpcmodern-k618d ...
520: Dec  6 05:11:01 ... kernel: [    0.000000] Linux version 6.18.60-olpcmodern-k618d ...
$ grep -c "klogd-probe-1796533418" /var/lib/xo-log/messages   # probe written pre-reboot-1
1
$ head -1 /var/lib/xo-log/messages                             # pre-reboot content survived
Dec  6 04:58:18 xo syslog.info syslogd started: BusyBox v1.37.0
```

**Why two reboots for "at least 2":** `/etc/default/syslogd` was installed mid-boot (04:58),
so boot C's early-boot "Linux version" line went to the RAM log (`/var/log` -> `/tmp`) and
never existed on the card. Reboot 1 could therefore only add its own line (count 1); reboot 2
demonstrated true multi-boot accumulation (count 2). Both reboots: ~30 s to SSH, lock survived
(the lock file is on the boot partition), serial console and syslogd came back by themselves.

Mechanism verified in source, not assumed:

- busybox klogd (`FEATURE_KLOGD_KLOGCTL=y`) calls `klogctl(2)` = `SYSLOG_ACTION_READ` (=2,
  **not** READ_ALL=3): the incremental reader using the kernel-global `syslog_seq` cursor
  (`kernel/printk/printk.c: syslog_print`). A klogd that starts late still gets everything
  from the cursor — on a fresh boot the cursor is 0, so the first read captures the whole
  early buffer incl. "Linux version" (evidence: RAM log line 15 is the t=0.000000 line).
- busybox syslogd opens `-O` files with `O_APPEND` (`sysklogd/syslogd.c:724`) -> the kept
  log accumulates across boots; `-s 256 -b 4` rotation per `/etc/default/syslogd`.
- A `/dev/kmsg` probe written before reboot 1 (`klogd-probe-1796533418`) is still in the log
  after both reboots: pre-reboot content survives, new boots append.

**-110 since the battery was reseated:** none from the Apple adapter. Each boot's `dmesg`
contains exactly one `-110`: the benign Marvell-wifi `usb8xxx PREP_CMD: command 0x0006
failed: -110` at t≈29 s, present at every boot (noted as such in
`workshop/reports/apple-adapter-hang-2026-12-06.md`). The only adapter anomaly in this window was the
04:43-04:46 physical swap (`-71`/`-19` on removal of the old adapter); the new
`enp0s15f5u2` has been stable since, through two reboots and the Sugar attempt.

## 4. USB drive + first Sugar session (task 4) — PARTIAL: drive ready, session BLOCKED

### 4a. Drive: prepared and loaded — DONE

Owner's OK (this task): erase `/dev/sda`, Kingston DataTraveler 3.0, 31 GB, and only that.
Re-checked immediately before `prepare` — exact match, no other `sd?` present:

```
$ ssh root@192.168.3.152 '... for d in /sys/block/sd?; do ...; done'
sda: size_sectors=60538881 vendor=[Kingston] model=[DataTraveler 3.0]     # = 31.0 GB
```

```
$ ssh ... 'test "$(uname -m)" = i586 && xo-sugar-chroot prepare /dev/sda --yes-erase-/dev/sda'
xo-sugar-chroot: erasing /dev/sda (29560 MB) as ext4 'XOSUGAR'
xo-sugar-chroot: done; next: xo-sugar-chroot load < rootfs.tar

$ ssh ... 'test "$(uname -m)" = i586 && xo-sugar-chroot load' < .../output/xo1/images/rootfs.tar
xo-sugar-chroot: loaded: Buildroot 2026.02.3, 132.0M          # 134 MB tar in 57 s
```

Lock: `xo-lock take apps "first Sugar session on real screen (task 4)" --ttl 60`; bootid
before = after = `6883acc2-419a-432b-89ac-2a2a3706836b` (no reboot during the attempt);
released at the end (`xo-lock show` -> free). The drive is left mounted at `/mnt/xosugar`
and loaded.

### 4b. Sugar session — BLOCKED, two independent causes

`xo-sugar-chroot start` at 05:19:43: `sugar-session` (python2.7/jarabe) launched, ran ~3 s,
died (05:19:46). 0 processes left in the chroot. **No screenshot is possible — there is no
display to capture; that is the point of this report, not an omission.** `free` (system,
Sugar not running): `Mem: 229504 total, 11500 used, 209020 available`. Time until Sugar's
first screen: never reached.

Full `/mnt/xosugar/tmp/xo-sugar.log`:

```
D-Bus library appears to be incorrectly set up: see the manual page for dbus-uuidgen to correct this issue. (Failed to open "/var/lib/dbus/machine-id": No such file or directory; Failed to open "/etc/machine-id": No such file or directory)
xrdb: Connection refused
xrdb: Can't open display ':0'
Window manager error: Unable to open X display :0
/usr/lib/python2.7/site-packages/gtk-2.0/gtk/__init__.py:57: GtkWarning: could not open display
** (sugar-session:630): WARNING **: 05:19:46.331: Trying to register gtype 'WnckWindowState' as enum when in fact it is of type 'GFlags'
...
(sugar-session:630): GConf-WARNING **: 05:19:46.779: Client failed to connect to the D-BUS daemon:
Failed to connect to socket /tmp/dbus-VgvHGeGcQC: No such file or directory
Traceback (most recent call last):
  File "/usr/bin/sugar-session", line 293, in <module>
    main()
  File "/usr/bin/sugar-session", line 232, in main
    from jarabe.desktop import homewindow
  File "/usr/lib/python2.7/site-packages/jarabe/desktop/homewindow.py", line 22, in <module>
  File "/usr/lib/python2.7/site-packages/sugar/graphics/style.py", line 119, in <module>
glib.GError: No D-BUS daemon running
```

#### Blocker A (primary): the card's X server cannot start — package set, rule 6

`/tmp/Xorg.0.0.log` (every boot, incl. both reboots above):

```
(==) Matched geode as autoconfigured driver 0
(EE) Failed to load /usr/lib/xorg/modules/drivers/geode_drv.so: Error relocating ...: shadowUpdateRotate32_270: symbol not found
(EE) Failed to load /usr/lib/xorg/modules/drivers/fbdev_drv.so: Error relocating ...: fbdevHWEnterVT: symbol not found
(II) modesetting: Driver for Modesetting Kernel Drivers: kms
(EE) open /dev/dri/card0: No such file or directory
(EE) Fatal server error: no screens found
```

Facts established:

- `nm -D` on the built drivers: `fbdev_drv.so` has undefined `fbdevHW*` symbols,
  `geode_drv.so` undefined `shadow*` — X server APIs removed from xorg-server years ago.
  `nm -D bin/Xorg` exports **neither**. Under musl (full relocation at load) both drivers
  die at load time; no xorg.conf can fix a module that cannot load.
- Versions (Buildroot 2026.02.3, `package/x11r7/`): **xf86-video-fbdev 0.5.1**,
  **xf86-video-geode 2.18.2**, **xorg-server 21.1.23**. No patches in the package dirs.
- `modesetting` needs KMS: kernel has `# CONFIG_DRM is not set` (checked via
  `/proc/config.gz`); there is no mainline DRM KMS driver for the Geode LX / DC3 display,
  so enabling DRM core alone cannot produce `/dev/dri/card0`.
- `vesa` and `dummy` drivers are not in the image; the XO-1 has no VGA BIOS anyway.
- The framebuffer itself is fine: `fb0: Geode LX frame buffer device`, `olpc_dcon` loaded
  (DCON released the firmware-frozen screen, per the 2026-11-11 M1 checks). The gap is
  purely "no loadable X video driver for fb0 against xorg-server 21.1.23".
- History note: STATUS.md/M1 say "Xorg" started on 2026-11-11, but the M1 acceptance items
  were dcon/sysfs checks (`/sys/class/backlight/dcon-bl`), not X rendering — `S40xorg`'s
  start() only checks that start-stop-daemon spawned the process, and Xorg died ~t+16 s
  every boot since. X has likely never rendered on this image.
- The Sugar rootfs.tar contains the same broken driver set (checked: same four `.so`s), and
  `xo-sugar-chroot` by design shares the **card's** X server — a chroot-side X would not
  help either.

Decision needed (architect): which X path for the XO-1 — e.g. fix/replace the fbdev and
geode driver packages against xorg-server 21.1.23 (the fbdev driver's `fbdevHW*` dependency
is the tractable one; geode 2.18.2 is end-of-life upstream), or a different display stack
entirely. This is a shared package-set change; I did not touch it.

#### Blocker B (secondary): chroot machine-id / session D-Bus — shared overlay, rule 10

`xo-sugar-chroot start` tries to share or create a machine-id, but in the Sugar rootfs
`/var/lib/dbus` is a **symlink to the absolute `/tmp/dbus`** (Buildroot skeleton). The
script's host-side `mkdir -p`/`cp` therefore follows the symlink **out of the chroot**
(it created `/tmp/dbus` on the card's own tmpfs, not on the USB drive), so inside the
chroot there is still no machine-id; `dbus-uuidgen --ensure` then fails
("Could not create /var/lib/dbus/machine-id.JxPdI3tv: No such file or directory"),
`dbus-launch` cannot start the session bus, and `sugar-session` dies with
"No D-BUS daemon running" — even once X exists.

Candidate fixes (for the architect; `xo-sugar-chroot` lives in the shared rootfs overlay):
inside the chroot, replace the `/var/lib/dbus` symlink with a real directory (or copy the
machine-id chroot-side) before `dbus-uuidgen --ensure`; and/or guarantee a machine-id in
the rootfs skeleton. Note the system card also lacks `/etc/machine-id` (it has
`/var/lib/dbus/machine-id`, created at boot) — the share-source side is shaky too.

### What is ready for the retry

- `/dev/sda`: ext4 `XOSUGAR`, loaded with the 2026-12-05 Sugar build (132 MB), mounted at
  `/mnt/xosugar`; `xo-sugar-chroot status` clean; no chroot processes running.
- Serial console + kept log: proven across two reboots; if a future attempt hangs the
  machine, there is a root shell on the null-modem cable and the log will say why.
- When (if) an X server runs on `:0`, the remaining session steps are exactly the documented
  ones (`xo-sugar-chroot start`, xwd screenshot, `free`, log tail) — plus the Blocker B fix.

## Rule compliance

Identity check in every remote write; xo-lock taken/released for both the reboot test
(systems) and the Sugar attempt (apps), bootid recorded before/after each; USB drive erased
only on the owner's OK for that exact device (re-verified by model+size immediately before);
no NAND/firmware writes; no XO password written or typed anywhere (the serial shell has no
password prompt by design); evidence = exact commands + outputs above.
