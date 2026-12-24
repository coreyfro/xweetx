# WP-HW4 — XO-4 kernel delivered to XO-1 (2026-11-13)

## Delivered
- File: `\boot\zimage.xo4` on the card's FAT boot partition (XO-1 mount path
  `/boot/boot/zimage.xo4` — the FAT partition root is `/boot` on the XO-1, so
  OFW's `\boot\` is `/boot/boot/` there; first delivery landed at the FAT root
  by mistake and was moved into place)
- Source: `buildroot/output/xo4/images/zImage.mmp3-olpc-xo-4` (attempt-2 build, exit 0)
- Size: 6,543,706 bytes
- SHA256 (identical local and on-device, verified twice):
  `6599fb41d9649a4a08dfbef892a1fc89b84a40a79baadf88e99d53b8b64156e0`
- Transfer method: `ssh 'dd of=/boot/zimage.xo4'` piped from the build host.
  Plain `scp` fails against the XO-1's dropbear ("Connection closed" — no
  sftp/scp subsystem); use an ssh pipe instead.

## Device identity at delivery (proves it was the XO-1)
- `Linux xo 6.18.60-olpcmodern #1 Wed Nov 11 21:30:38 PST 2026 i586`
- hostname `xo` (matches `BR2_TARGET_GENERIC_HOSTNAME="xo"`), root on
  `/dev/mmcblk0p2` ext4, SD card p1–p4 present, `NAME=Buildroot`
- sshd is **dropbear** (`SSH-2.0-dropbear_202…`), matching
  `BR2_PACKAGE_DROPBEAR=y` — distinct host key from the Pi's OpenSSH.

## Access
- root password login works (the classic XO dev password — not repeated here).
- Durable fix done: build-host pubkey installed in `/root/.ssh/authorized_keys`;
  passwordless `ssh root@192.168.3.118` verified working. No password helper
  files left on disk.
- The on-card `/sshkeys.pub` + `S49sshkeys` mechanism was not needed.

## The .118 "ghost" incident (unresolved, worth watching)
During the first delivery attempts, connections to 192.168.3.118 alternated
between two different machines:
1. The XO-1 (i586, dropbear, mmcblk root) — the real device.
2. A mystery responder: sometimes `aarch64` (kernel `6.18.50+rpt-rpi-2712`,
   Debian 13, hostname `xo`), sometimes `i586` (hostname `agent`), always with
   a 238 GB `nvme0n1` (`p1 /boot/firmware`, `p2 /`), no mmcblk, and
   `mkdir /root/.ssh` denied even as root.

Evidence it was **not** the XO-1 and **not** this Pi's OpenSSH sshd (different
host keys, dropbear vs OpenSSH banners). The responder's disk layout matches a
Raspberry Pi 5 (or a QEMU guest with an emulated NVMe controller and a
Pi-style `/boot/firmware` layout). ARP showed `00:10:60:33:29:e6` (OLPC OUI)
holding .118. After the incident window, .118 has been stably the XO-1
(12+ consecutive probes + the delivery session all agree).

If it recurs: check for a stray QEMU guest or Pi-class box on the LAN with
hostname `agent`/`xo` and an OLPC-OUI MAC; a DHCP reservation for the XO-1's
MAC would lock the address down.

## Next
- Boot the XO-1 selecting the XO-4 kernel (`zimage.xo4`) from OFW/`olpc.fth`
  as per WP-HW4 acceptance, and report boot behavior.
- Sugar stack for xo1 is fully built (`SUGAR-XO1-EXIT=0`); see `workshop/reports/B3.md`
  lineage and the commit range `0d9f1a7`→`17ca9e9` for the package fixes.
