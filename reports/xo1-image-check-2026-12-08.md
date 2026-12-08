# Image acceptance check — the reimaged XO-1 card (.152), Instruction 17 item 3a

Date: 2026-12-08. Lane: Hermes. Owner: Corey McGuire.
Hardware: OLPC XO-1 (AMD Geode LX, i586, no SSE), host 192.168.3.152.
Card: new, made by hand (`docs/SDCARD-BY-HAND.md`); boots `6.18.66-olpcmodern`;
Dropbear host key `SHA256:PQv6xt1H…umSfY` (accepted once, per Instruction 17).
Access: root via the owner's key in `/boot/sshkeys.pub` (added 2026-12-08; no reboot needed).
XO lock: `apps`, bootid `11798621-4ae9-4637-b175-ff9bb4646ef0` (taken for this check).

## Result

**PASS — 33/33, fail=0.** `xo-smoke.sh` is all green; `xo-image-check.sh` passes every
check. The two that matter most for a hand-built card — classic Sugar imports and the
libffi closure — both pass, as does `xo_sugar_chroot_sha matches the repo`. No FAIL, so
item 3b (load attempt 13 as `modern`) proceeds.

## xo-smoke.sh output (whole)

```
identity=ok
kernel=6.18.66-olpcmodern
uptime_s=3347.31
init_s=1.238684
sshd_up_s=18.2
dmesg_errors=3
services_missing=
services=ok
mod_olpc_dcon=yes
mod_usb8xxx=yes
touchpad=yes
backlight=yes
wifi_if=yes
default_route=192.168.3.1
gateway_ping=ok
year=2026
time_sync=ok
mem_available_kb=209716
py2_start_x5_s=1.09
```

## xo-image-check.sh output (whole)

```
PASS identity i586 + xo-kernel
PASS kernel 6.18.66-olpcmodern
PASS modules /lib/modules/6.18.66-olpcmodern
PASS root_partuuid root=PARTUUID=4f4c5043-02
PASS os_release NAME="BEETX"
PASS boot_mounted /boot vfat (XOBOOT)
PASS home_mounted /home ext4 (xo-home)
PASS boot_kernel /boot/boot/bzimage.xo1
PASS boot_script /boot/boot/olpc.fth
PASS user_olpc olpc uid 1000
PASS user_avahi avahi
PASS group_audio olpc in audio
PASS group_video olpc in video
PASS mode_passwd -rw-r--r--
PASS mode_group -rw-r--r--
PASS mode_shadow -rw-------
PASS olpc_system_bus olpc reaches the system bus
PASS resolv_conf -> NetworkManager
PASS iwd_disabled S40iwd off
PASS serial_console inittab
PASS init_S02zram
PASS init_S03xo-kernel
PASS init_S12dcon-access
PASS init_S49sshkeys
PASS init_S90xweetx-session
PASS tool_xo-kernel
PASS tool_xo-lock
PASS tool_xo-sugar-chroot
PASS tool_xweetx-session
PASS xo_sugar_chroot_sha matches the repo
PASS sugar_classic python2: import sugar, jarabe
PASS libffi_closure ctypes callback (no SIGILL)
PASS dmesg_clean no invalid-opcode/segfault/oops lines
INFO disk_root 1.2G free of 1.4G
INFO disk_home 10.8G free of 11.4G
INFO mem_available_kb 209352
summary pass=33 fail=0
```

## Notes

- **`dmesg_errors=3`** (xo-smoke counts syslog priority 0–3) are benign boot noise, not
  image defects: two `snd_cs5535audio ... Failure reading codec reg 0x7e` (the OLPC audio
  probe quirk, seen on prior cards) and one `<2> Resetting OLPC wireless via EC` (an
  informational EC reset). The image check's stricter `dmesg_clean` (no invalid-opcode /
  segfault / oops) **passes**.
- `xo_sugar_chroot_sha matches the repo`: the card's `/usr/sbin/xo-sugar-chroot` is sha256
  `3fc12c1276e0747b57eea0da0bc19918f9c2548e04deb94376bcd7c34b27a48e`, identical to
  `board/common/rootfs-overlay/usr/sbin/xo-sugar-chroot`.
- `sugar_classic python2: import sugar, jarabe` + `libffi_closure ctypes callback (no
  SIGILL)`: the classic userspace imports cleanly and the Geode-LX libffi closure works
  (no SSE-instruction trap).
- Memory available ~205 MB (209716 / 209352 KB across the two runs), consistent with the
  ~200 MB figure. Disk: root 1.2G free of 1.4G, home 10.8G free of 11.4G.
- Identity: `i586`, `root=PARTUUID=4f4c5043-02`, `/boot` (XOBOOT, vfat) + `/home`
  (xo-home, ext4) mounted, `olpc` uid 1000 in audio+video, `avahi` present, passwd/group
  644 + shadow 600, olpc reaches the system bus.

## Reproduction

```
ssh root@192.168.3.152 'sh -s -- i586' < tools/xo-smoke.sh
ssh root@192.168.3.152 "sh -s -- $(sha256sum board/common/rootfs-overlay/usr/sbin/xo-sugar-chroot | cut -c1-64)" < tools/xo-image-check.sh
```