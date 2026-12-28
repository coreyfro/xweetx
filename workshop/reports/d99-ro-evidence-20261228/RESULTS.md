# D99 boot-ro test — evidence index (2026-12-28)

Companion to `docs/READONLY-ROOT.md` § "Boot-ro empirical test". All runs on smarty,
throwaway sparse copies of `sdimage-v02chat-c3031f8f` in `~/scratch/d99vm-ro/` (built image untouched).
Launcher: `~/d99ro-launch.sh` (manual QEMU line, port 2292, serial → `~/scratch/d99vm-ro/console.log`,
repaired QEMU `~/qemu-fixed/bin/qemu-system-i386`, TCG, 256 MB, `-append "... root=/dev/vda ro rootwait ..."`).

## 1. Boot with `ro` + image's own inittab remount line ACTIVE (first attempt)

- Kernel honoured the cmdline: `EXT4-fs (vda): mounted filesystem … ro with ordered data mode`,
  `VFS: Mounted root (ext4 filesystem) readonly on device 254:0.` (dmesg t≈0.80 s)
- **…then `/etc/inittab` line 18 `::sysinit:/bin/mount -o remount,rw /` remounted root r/w at t=0.918 s:**
  `EXT4-fs (vda): re-mounted 4f196c27-… r/w.` (dmesg)
- Write test succeeded: `touch /D99-RO-TEST` → rc=0. **The `ro` cmdline alone does not stick.**
- Console capture of this boot is partial (copied mid-early-boot): `console-rw-remount-boot-PARTIAL.log`
  (16 lines). The dmesg lines above are the decisive evidence.

## 2. True-ro boot (inittab remount line commented out **in the throwaway copy only**)

Edit (in guest, while root was still rw from step 1):
`sed -i.bak-rw 's|^::sysinit:/bin/mount -o remount,rw /$|# &|' /etc/inittab` → line 18 now
`# ::sysinit:/bin/mount -o remount,rw /`. Original preserved at `/etc/inittab.bak-rw` +
`/root/inittab-original.bak` in the guest. Then: poweroff, `/sbin/e2fsck -fy rootfs.img` (rc=0,
clean journal), relaunch with the same `ro` cmdline.

- `mount`: `/dev/vda on / type ext4 (ro,relatime)` — stayed ro for the whole session.
- `cat /proc/cmdline`: `console=ttyS0,115200 root=/dev/vda ro rootwait loglevel=4`
- dmesg: `EXT4-fs (vda): mounted filesystem … ro with ordered data mode`, `VFS: Mounted root … readonly`
  — **no** re-mounted line this time.
- Write test: `touch /D99-RO-TEST` → `touch: /D99-RO-TEST: Read-only file system` (rc=1);
  `mkdir /D99-RO-DIR` → `mkdir: cannot create directory '/D99-RO-DIR': Read-only file system` (rc=1).
- Full console: `console-ro-boot.log` (523 lines) — boot, wizard, Write, shutdown all captured.

### Failures captured (verbatim log lines, from console-ro-boot.log)

| Phase | Line | Writer |
|---|---|---|
| boot | `seedrng: can't remove file 'seed.credit': Read-only file system` (first console line) | S01seedrng |
| boot | `chmod: /root/.ssh: Read-only file system` | S49sshkeys |
| boot | `/etc/init.d/S49sshkeys: line 15: can't create /root/.ssh/authorized_keys: Read-only file system` | S49sshkeys |
| boot | *(yet S49sshkeys still prints `sshkeys: 2 key(s) installed from /boot/sshkeys.pub` — misleading success; SSH worked only because authorized_keys from the earlier rw boot was already on disk)* | S49sshkeys |
| boot | `dhcp4 (eth0): error saving lease to /var/lib/NetworkManager/internal-2762941040-eth0.lease: Failed to create file` | S45NetworkManager |
| boot | `avahi-daemon: Failed to open /etc/resolv.conf: Invalid argument` (transient; resolv.conf → /run tmpfs; avahi completed: `Server startup complete. Host name is xo.local`) | avahi |
| boot | xo-log `/var/lib/xo-log/messages` not updated (mtime stayed 16:40 from the rw boot); silent — no console error | xo-log |
| boot | `/var/log` unwritable — syslogd runs, console/klogd relay only | syslogd |
| shutdown | `seedrng: can't remove file 'seed.credit': Read-only file system` (rcK stop case) | S01seedrng |

Everything else reported OK: dropbear, dbus, Xorg (`Starting Xorg: OK`), session launcher
(`xweetx-session: X answered on :0 immediately`), NetworkManager reached `CONNECTED_GLOBAL`.

## 3. Writer phases on the true-ro root

- **First-boot wizard**: completed via xtest clicks (color → grade → Done). Settings persisted to
  `/home` (writable vdc). Shots: `shots/d99-ro-session.png` (wizard), `shots/wiz2.png`, `shots/wiz3.png`
  (Frame appeared).
- **Write activity**: launched through Frame search; `xwaitwin.py 60` →
  `FOUND 1798476755.201 e00002 org.laptop.AbiWordActivity f63bd1de93c1a9bd23c9cb0a011bb4c1559a08d5`.
  Typed `D99` (xtest type stops at spaces) — visible on the page (`shots/write-typed.png`).
  Closed via toolbox close button; process gone; **Journal datastore saved the object to /home**:
  `/home/olpc/.sugar/default/datastore/21/21b31a69-3bbd-4641-81f6-02642570cc6d/data` (2438 bytes,
  16:54) + `metadata/{preview,mtime,timestamp,uid}` + checksum. AbiWord profile →
  `/home/olpc/.config/abiword/`. Shots: `shots/write-open.png`, `shots/after-close2.png` (Frame back).
- **Shutdown**: `sync; poweroff` → rcK ran; only failure the seedrng line above; NM `exiting (success)`;
  `Stopping Xorg/network/dbus/udevd/klogd/syslogd: OK`; `reboot: Power off not available: System halted
  instead` (no ACPI in this QEMU — guest halted, QEMU killed by operator). Tail in `console-ro-boot.log`.

## 4. Zero-writes proof (the crux)

`sha256sum ~/scratch/d99vm-ro/rootfs.img` — **identical before shutdown and after the full ro session**
(boot + wizard + Write + journal save + shutdown):

```
42704047002568b6af0008c1d6c97fa0c939d152a80ce2cc1b43a47883b551a9  rootfs.img
```

/boot (vdb) and /home (vdc) are separate images and were written, as designed.

## 5. Reproduction notes

- Guest SSH: `ssh -p 2292 -o UserKnownHostsFile=/dev/null -o StrictHostKeyChecking=no root@127.0.0.1`
  (from smarty). xtest tools copied to guest `/tmp` (chmod 644 — guest root umask is 077), run as
  `su olpc -c "DISPLAY=:0 python3 /tmp/xo-xtest.py …"`.
- `tools/d74-vm-harness.sh` has no kernel-cmdline knob (hardcoded `rw`), hence the standalone launcher;
  its `shot` command works with `D74_WORK=~/scratch/d99vm-ro`.
- The original `~/scratch/d99vm/` disks are untouched by the inittab edit (edit was made inside the
  copy-booted guest). The d99vm guest (:2291) was powered off this run to make the copies; it can be
  relaunched with the harness if needed.
