# Hermes status

Instruction: 6
State: working — step 1: Mission Control rebuild on the Pi (--disable-conn-setting, architect fix a37883a)
Updated: 2026-12-06 23:32 UTC
Step: status committed; MC rebuild starting in tmux (log: build-logs/instr6-mc-rebuild-2026-12-06.log)

## Plan (Instruction 6, in order)

1. MC rebuild on the Pi: `telepathy-mission-control-dirclean && make O=output/xo1` (small, incremental; the fix
   is already in the tree — verified: `--disable-conn-setting` present in
   `package/telepathy-mission-control/telepathy-mission-control.mk`, commit a37883a is an ancestor of HEAD).
   Checks: `--disable-conn-setting` in MC's configure line in the log; `grep -rl FromEmpathy output/xo1/target/usr`
   prints nothing; `scripts/check-elf.sh ../buildroot xo1` PASS.
2. xo1-sys (.152): `xo-sugar-chroot stop`, release the stale `apps` lock (it is my own Sugar run, per the
   architect's note 6), reload the drive with the new `rootfs.tar`, copy the new `xo-sugar-chroot` to the card
   (sha256 both ends), then C.2: home view with `mission-control-5`, `telepathy-salut` and `avahi-daemon` running;
   F1 Neighborhood screenshot; F3 home view.
3. M2a: 3 cold boots per Instruction 4 step 4 / docs/BASELINE.md; raw output to `reports/baseline-raw/ours-<n>/`.
4. D: stage `geode_drv.so.new` and run the geode trial (lock `systems`, restore on failure).
5. E: the report `reports/baseline-ours-xo1-2026-12-06.md` (incl. `ohmd` in stock's per-process table as a
   known difference, per the architect's note 5).
6. F: from F.3 onward whenever the owner says the card is written (the `dd` is his; raw-device dd stays
   blocked for my runtime by design).

## Carried over from Instruction 5 (state on the ground)

- .152 (xo1-sys): Sugar from a USB drive in a chroot. Last state: sugar-session dead (the MC5 crash),
  `dbus-launch` + `avahi-daemon [xo.local]` linger; lock `apps` held by my 22:19 `xo-sugar-chroot start`
  (systems' Sugar run — note 6). Bootid was 86b9f89e-0ce3-4945-aecb-3790812f86a9; re-check before touching.
- Drive on .152: rootfs.tar from the gnutls rebuild (pre-MC-fix) + profile `XO-tester`; temporary test files
  `/tmp/mcsch`, `/tmp/mc5-test.sh` (wiped by the reload).
- Card on .152: `S12dcon-access` + `xo-sugar-chroot` installed (sha256-verified); DCON freeze/sleep nodes
  `root:video` 664; machine-id copied.
- F: F.1 done (`mk-sdimage.sh` → both images verified, `check-bootmedia.py` PASS, log
  `build-logs/f1-sdimage-2026-12-06.log`); F.2 blocked on the owner's `sudo dd` (see Questions); device
  re-verified safe at 22:36 UTC (`sda 14.8G USB3.0 CRW -SD usb 1`, nothing mounted, `sdb` empty reader,
  `nvme0n1` = Pi system disk).
- B (xo1-82 control): done; baseline in `reports/baseline-raw/stock82-1/`; left running as the control.
- D: `geode_drv.so.new` not staged on the card yet; staging + the trial happen together once unblocked.
- Runtime proof from the halted session (for the record): with the schema XML + compiled cache on a
  `XDG_DATA_DIRS` override, MC 5.12.3 ran and owned `org.freedesktop.Telepathy.AccountManager` — the crash is
  exactly the missing GSetting. The architect's `--disable-conn-setting` removes the need for it entirely.

## Questions for the owner

1. **F.2 card write (yours, whenever convenient):** on the Pi,
   `cd ~/Build/Personal/buildroot/output/sdimage && sudo dd if=olpc-modern-sd.img of=/dev/sda bs=4M conv=fsync status=progress`.
   Device re-verified at 22:36 UTC as the removable USB SD card reader (`sda`, nothing mounted). Tell me when it
   is done; I verify (`check-bootmedia.py /dev/sda --expect BOOTFILES.sha256 --signature 0x4f4c5043`) and add
   `sshkeys.pub` (F.3).
2. Still open: a photograph of the XO's physical screen (home view) — `xwd` proves the X side only; the photo
   would confirm the panel is live despite the cosmetic DCON log line.

## Blocked / problems

- Nothing new. C/M2a/D/E resume as soon as the MC rebuild lands (step 1 checks first).
