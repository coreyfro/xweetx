# XO-4 first-boot checklist — beetx v0.1 on the XO-4 bench machine

**For the owner, who writes the card and powers the XO-4** (writing cards, the power button and any firmware keys are the owner's; agents only read the console and the screen). This is a
first-ever event for this hardware path: the XO-4 has never booted our software from a
card (M0 used a boot stick + an older image). Treat it as unknown territory: **capture the
whole serial session** and report it even if it succeeds. Time box: XO-4 v0.1 is due
**2026-12-16** (A-50/A-51); a boot without working sound still counts.

## The artifact

| | |
|---|---|
| Image | `beetx-v01-xo4.img` — 2 017 460 224 B (~1.9 GiB) |
| Location | smarty: `~/Build/Apps/buildroot/output/sdimage-xo4/beetx-v01-xo4.img` (+ `SHA256SUMS`) |
| sha256 | `40355d84ceaf6677038ff36bcba13c364651c9ccfe710b8984d5c3e837903722` |
| Kernel | Linux 6.18.66 mmp3 with the A-52 audio fragment (zImage sha `a9e1e6f6…4b4b0`, appended DTB 16 406 B) |
| Layout | MBR sig 4f4c5043: **slot 1** boot FAT32 "XOBOOT" (olpc.fth + zimage/zalt/k618.xo4), **slot 2** home ext4 "xo-home", **slot 3** xo4-root ext4 (the kernel's `root=PARTUUID=4f4c5043-03` — slot 3 is mandatory), **slot 4** empty |
| Build record | `workshop/reports/b12a-xo4-card-image-2026-12-14.md` |

Second card (the Sugar image — write it only if the first boot goes well; the recommended order
is B12a first, A-53): **`beetx-v02-xo4.img`**, sha256 `fe19ad9dba4ca4b4fcc24d0a8f09097aeb0a6678b36c9f07fb92c394b4a57d00`,
smarty `~/Build/Apps/buildroot/output/sdimage-xo4v02-fe19ad9d/` (PRESERVED copy, N9 per A-68 —
`sha256sum -c` re-run inside the copy 2026-12-15 ~08:04 PST: OK; write from this dir even after a
later xo4v02 build overwrites the original). It is a **superset of `06491f01…`** (N3, 2026-12-14
~21:21 PST: the same patch set as the XO-1 line — the A-55 double-click fix verified in tree and
image, sqlite3, the Journal-reopen fix — plus nmcli/nmtui and the clean `_colorize` marshal check),
so per A-68 O3 writes `fe19ad9d…`; **`06491f01…` stays the fallback**, preserved at
`output/sdimage-xo4v02-06491f01/` (SHA256SUMS verified inside that copy 2026-12-14 19:34 PST;
its B12c QEMU-proxy-boot note and the A-55 double-click verification are recorded in
`workshop/reports/a56-xo4-boot-prep-2026-12-14.md` + `workshop/reports/n3-xo4v02-candidate-build-2026-12-14.md`).
The older `ea9f4e59…` build predated the double-click fix and is long superseded.

## Before powering on

1. Any microSD ≥ 2 GB (4 GB+ comfortable). Writing destroys everything on it.
2. Verify, then write raw:

       sha256sum beetx-v01-xo4.img   # must match 40355d84… above
       dd if=beetx-v01-xo4.img of=/dev/sdX bs=4M status=progress && sync

   Full by-hand procedure: `docs/SDCARD-BY-HAND.md`.
3. **SSH keys (recommended):** agent's key, not smarty's. Either put it in `sshkeys.pub` at the
   top of slot 1 (XOBOOT) before the first boot, or install it after boot from agent with the
   same `ssh-keygen -R` + `cat ~/.ssh/id_*.pub | ssh root@<ip> ...` lines used for the XO-1 card
   (root has no password on this test image; press Enter if asked).
4. **Console:** the XO-4 has no usable internal serial port. The kernel's serial console is a
   USB-serial adapter plugged into one of the XO-4's own USB ports (`console=ttyUSB0`, 115200 8N1),
   cabled to the bench serial on agent. It only starts talking once the kernel's USB and
   usb-serial drivers are up, so **early boot shows on the screen only** (`console=tty0` on the
   firmware framebuffer). Photograph or film the screen as well as capturing serial. If the boot
   dies before USB, the crash log survives in RAM (ramoops): read `/sys/fs/pstore` on the next
   boot that gets a shell. Power: adapter or charged battery.
   **Capture script (A-56 — written, dry-run tested, ready):** `tools/capture-xo4-serial.py`
   on agent. Run `python3 tools/capture-xo4-serial.py` from `~/Build/Personal/xweetx` BEFORE
   power-on: it picks the first `/dev/ttyUSB*` (or `-d /dev/ttyUSBn`), sets 115200 8N1, stamps
   every line, and tees to stdout and `~/Build/Apps/artifacts/xo4-boot/xo4-serial-<stamp>.log`.
   Ctrl-C ends it cleanly (footer: elapsed, lines, bytes). With no adapter plugged in it fails
   clean (exit 2, nothing written) — tested 2026-12-14.

## Booting

Insert the card **before** power-on. The XO-4's OFW finds the card by itself (its
`boot-device` list includes `u:\boot\olpc.fth` — M0 recon 2026-11-09); no Esc needed
(the XO-1 is the one that needs the manual `boot sd:\boot\olpc.fth`). Expect the line
`BEETX: XO-4 (ARM)` from olpc.fth, then the kernel console on serial.

Note: the bootargs are diagnostic values — `maxcpus=1 mitigations=off clk_ignore_unused`
(`XO_BOOTARGS` in `board/xo4/mmp3-olpc-xo-4.dts`). Intentional for v0.1; not a bug to chase.

## Checklist (tick each, note anything else you see)

- [ ] **Kernel boots**: OFW banner → `BEETX: XO-4 (ARM)` → kernel lines → no panic, no
      oops, no hang. If it hangs: last 30 serial lines are the report.
- [ ] **Root mounts**: from PARTUUID `4f4c5043-03` (slot 3). A "VFS: Unable to mount root
      fs" means the partition slots were disturbed — re-check the write, don't debug deeper.
- [ ] **Audio watch (A-52)** — the new part of this kernel. Watch serial for `mmp-sspa`,
      `mmp-tdma`/`adma`, `rt5631`, `asoc` lines. Once up, `aplay -l` should list
      **"OLPC XO"**. This audio island is untested on silicon (architect: A-52).
- [ ] **Audio fallback (A-52)**: if the boot hangs or oopses **in the audio probe**, do
      not chase it live. The fix is a rebuild with `status = "disabled"` on `sspa0`,
      `adma0` and `sound-card` in the DTS; report the last 30 serial lines and the build
      proceeds without sound (known wart; v0.1 time box still met).
- [ ] **Clock risk watch (A-52)**: OFW programs the audio PLL with a different value on
      the mmp3. If `clk-audio` errors appear, or the card is present but silent, say so in
      the report — PLL lock is the architect's to fix.
- [ ] **Display**: panel comes up (1200x900); Sugar home view appears (or at least a
      getty on serial if X fails — note which).
- [ ] **Wi-Fi**: `dmesg | grep -iE "sd8787|mwifiex"` — the SD8787 firmware ships in the
      rootfs (`/lib/firmware/mrvl/`); module is mwifiex_sdio. Association testing can
      wait; presence + firmware load is the bar for first boot.
- [ ] **Login works**: root over serial; over SSH if you added keys.

## After boot

- Save the full serial capture as `workshop/reports/xo4-first-boot-<date>.md` (or .log next to it).
  The capture script's log lands in `~/Build/Apps/artifacts/xo4-boot/` — copy it into workshop/reports/
  as part of the write-up.
- Note in `workshop/reports/HERMES-STATUS.md`: booted yes/no, audio verdict (working / disabled /
  hung — which lines), Wi-Fi bar met y/n, anything surprising.
- Pulling the card restores stock behaviour — nothing on internal NAND was touched.

*Sources: A-52 + A-51 in `workshop/HERMES-NEXT.md`, `workshop/reports/b12a-xo4-card-image-2026-12-14.md`,
`docs/M0-BOOT-TEST.md` (XO-4 boot-device recon), `board/xo4/mmp3-olpc-xo-4.dts` (bootargs
and the audio nodes).*