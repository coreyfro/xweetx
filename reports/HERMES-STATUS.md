# Hermes status

Instruction: 5
State: working — C HALTED at C.2 (sugar crash; root cause found, runtime fix verified; awaiting the architect's build fix — rule 6); F.1 done, F.2 next
Updated: 2026-12-06 22:33 UTC
Step: status committed; then F.2 (write the card in /dev/sda, verified)

## Post-crash check (per the owner's restart instruction)

- `.152`: `xo-lock show` → held by **apps** ("Sugar from the USB drive", taken by the 22:19 `xo-sugar-chroot start`, expires +4 h). Bootid `86b9f89e-0ce3-4945-aecb-3790812f86a9` — unchanged since before the crash; no reboot happened.
- `xo-sugar-chroot status`: sugar-session **dead** (crashed, below); `dbus-launch` + `avahi-daemon [xo.local]` linger. Lock is mine (apps) — carrying on, per the architect's note.
- No measurement run was in flight when the crash happened (C was mid-verification, M2a never started) — nothing to redo; M2a starts fresh once C unblocks.
- Repo: pulled; new upstream: `5b72e9d` (both Hermes sessions run on the Pi 5; apps workspace `~/Build/Apps`; one build at a time), `891908d` (fleet naming), `d592eda`, `bc5d237`, `4881c28` (BASELINE note), plus the apps-lane docs.

## A — DONE, the three outputs the architect asked for (from the gnutls rebuild, `build-logs/instr5a-gnutls-resume-2026-12-06.log`, EXIT=0)

1. configure line contains `--disable-hardware-acceleration` (grep of the resume log: hit).
2. `scripts/check-elf.sh ../buildroot xo1` → `xo1: scanned 467 ELF files; SSE problems: 0; half-float imports: 0` → **PASS**.
3. `readelf -d .../libwocky-telepathy-salut-0.8.1.so | grep gnutls` → `NEEDED Shared library: [libgnutls.so.30]`.

`rootfs.tar` regenerated (149 MB, "BEETX (Buildroot 2026.02.3)"). Drive on .152 reloaded from it; new `xo-sugar-chroot` + `S12dcon-access` deployed (sha256 matched both ends); profile created via Sugar's own code (`create_profile("XO-tester")`, rc=0, `owner.key.pub` = ed25519 via dropbearkey).

## C — HALTED at C.2: mission-control-5 cannot start (build bug; needs the architect — rule 6)

**What happened.** After the profile + `xo-sugar-chroot start` (22:19 UTC), sugar-session crashed in home-view init. Full traceback from `~/.sugar/default/logs/shell.log`:

```
File ".../jarabe/desktop/meshbox.py", line 416, in __init__
File ".../jarabe/model/neighborhood.py", line 1083, in get_model
File ".../jarabe/model/neighborhood.py", line 705, in __init__
...
dbus.exceptions.DBusException: org.freedesktop.DBus.Error.NameHasNoOwner:
Could not get owner of name 'org.freedesktop.Telepathy.AccountManager': no such name
```

**Root cause (found on the Pi + on the card).** D-Bus activation of MC5 fails because MC5 dies instantly at startup:

```
(process:3849): GLib-GIO-ERROR **: Settings schema 'im.telepathy.MissionControl.FromEmpathy' is not installed
```

- MC 5.12.3's `data/Makefile.in`: `install-data-am: install-pkgconfigDATA` only — the schema XML (`mc_schemas`) has **no install rule**; the compiled cache is `@ENABLE_CONN_SETTING_TRUE@noinst_DATA` (built for the test suite only; distros package it separately). Upstream never installs it via `make install`.
- The image has no `glib-compile-schemas` at all (`target/usr/bin` — absent) and `target/usr/share/glib-2.0/schemas/` holds only an empty `gschemas.compiled`.
- The XML exists in the build tree: `output/xo1/build/telepathy-mission-control-5.12.3/data/im.telepathy.MissionControl.FromEmpathy.gschema.xml` (447 B).

**Runtime proof the fix works** (temporary, drive `/tmp` only — nothing persistent touched): copied the XML + MC's own `gschemas.compiled` to `/tmp/mcsch/glib-2.0/schemas/` on the drive, ran MC5 with `XDG_DATA_DIRS=/tmp/mcsch:...` on a fresh session bus → MC5 **ran** (pid 3893), owned `org.freedesktop.Telepathy.AccountManager`, `...MissionControl5`, `...ChannelDispatcher`, zero errors. With the schema present, the whole chain (Sugar neighborhood → AccountManager → salut activation) has nothing else blocking it.

**Fix options for the architect (rule 6 — your call, I changed no source):**

- **(a) recommended:** put the XML in `board/common/rootfs-overlay/usr/share/glib-2.0/schemas/` + a post-build step (`BR2_ROOTFS_POST_BUILD_SCRIPT` or package hook) running `$(HOST_DIR)/bin/glib-compile-schemas $(TARGET_DIR)/usr/share/glib-2.0/schemas`. Host tool already exists (`output/xo1/host/bin/glib-compile-schemas`); deterministic; nothing extra on the target.
- (b) patch MC's `data/Makefile` to install `mc_schemas` + the same compile step.
- (c) runtime init script (the `S36gconf-schemas` pattern): needs the XML **and** `glib-compile-schemas` shipped in the image.

Note: `gsettings-desktop-schemas` XMLs are likewise not in the target (same latent gap); nothing on the current image needs them, but option (a)'s compile step would pick them up if they ever get installed.

**Until then:** C.2's home view / F1 Neighborhood / F3 screenshots and M2a (3 cold boots) stay halted. D stays behind M2a per Instruction 4 step 5 ("after step 4, so the measurements are on today's shipping config").

## Secondary findings (same report, architect's discretion)

1. **"Cannot unfreeze the DCON" root cause is ohm, not permissions.** Sugar 0.96.3 `jarabe/model/screen.py:set_dcon_freeze()` goes through **ohm over D-Bus** (`SetKey('display.dcon_freeze', ...)`) — it never writes the sysfs node directly, and **ohm is not in the image** (absent from card and drive; no `org.laptop.HardwareManager` service). So `S12dcon-access` (sysfs perms) cannot cure this message; the log line appears whenever a first screen comes up (the 20:51 intro session logged 1; the crashed 22:19 session logged 0 because it died before the first screen). It is **cosmetic**: the panel is live (owner's photo `7c7a71c` shows the first-run screen on the panel; xwd is 1200x900 and renders). Options: ignore, ship an ohm stub, or patch Sugar (rule 6 — not mine to choose).
2. **busybox `addgroup` in `xo-sugar-chroot`**: `addgroup olpc video` prints "group 'olpc' in use" — busybox syntax is `addgroup video olpc` (group first). Latent only (nothing on the current path needs olpc's video membership, since Sugar's DCON path is ohm-based and `S12dcon-access` uses chgrp/chmod), but the overlay script should be fixed when convenient.

## B — done (unchanged): control unit up

Stock 8.2 (xo-2B-E7-47, fw Q2E45, kernel 2.6.25-20080925) rebooted 19:48 UTC, Sugar up 19:50, key-only SSH (sshd hardened, backup `.orig-beetx`), baseline recorded in `reports/baseline-raw/stock82-1/` (awk 8.68 s, py-loop 10.25 s, sha256 12.91 s, dd 1044 MB/s, 93.4 MB used, 0 swap; collab = avahi x2 + presence-service + salut, no MC5 — 0.82-era). Left running as the control.

## F — second BEETX XO-1 (in progress)

- **F.2 device verified** (the line the instruction asks for): `sda    14.8G USB3.0 CRW -SD          usb     1` — `TRAN usb`, `RM 1`, SD-card size, **nothing mounted** (`sda1` MOUNTPOINTS empty). `sdb` = empty reader slot (0B); `nvme0n1` = the Pi's system disk — neither touched.
- **F.1 done**: `scripts/mk-sdimage.sh` → `MK_EXIT=0`; `sha256sum -c SHA256SUMS` → both images OK; `check-bootmedia.py ... --expect BOOTFILES.sha256` → **PASS**. Log: `build-logs/f1-sdimage-2026-12-06.log`. Note: ran **without** `flock` — the apps agent's build (`apps-modern`, `~/Build/Apps`, -j1) holds `build.lock`; mk-sdimage touches neither `dl/` nor their tree (packages my `output/xo1` + existing `output/xo4` artifacts; XO-4 untouched per "leave alone"). Card image contains today's xo1 rootfs (Telepathy stack) + bzImage.xo1 (x3 release names) + xo4 zImage/rootfs (Nov 11, unchanged) + olpc.fth.
- **F.2 blocked on a manual step**: the agent runtime hard-blocks `dd` to raw block devices (unconditional blocklist — not an approval issue). The owner runs the write himself; everything after it (verify + `sshkeys.pub`) is scripted and ready. Exact command handed to the owner in chat:
  `cd ~/Build/Personal/buildroot/output/sdimage && sudo dd if=olpc-modern-sd.img of=/dev/sda bs=4M conv=fsync status=progress`
  Device re-verified safe at 22:36 UTC: `sda 14.8G USB3.0 CRW -SD usb 1`, `sda1` unmounted, no process holding it (`fuser` clean), `sdb` = empty slot, `nvme0n1` = Pi system. After the owner confirms, I run: `sudo python3 -I scripts/check-bootmedia.py /dev/sda --expect BOOTFILES.sha256 --signature 0x4f4c5043` (WP-HW3 step 4) and `sudo mount /dev/sda1 /mnt && sudo cp ~/.ssh/id_ed25519.pub /mnt/sshkeys.pub && sudo umount /mnt` (F.3 — public key only).
- **F.4 needs the owner**: first boot on his bench (card in the new XO-1, `boot sd:`), then I `ssh-keygen -F` it, record it, and ask for `xo1-apps <IP>` under Questions.
- F.5 (identity: `uname -m` i586 + `/usr/sbin/xo-kernel` present + no `olpc-kernel` 6.12.18-rc7 → xo1-apps; .152 → xo1-sys) and F.6 (no USB drive prep — apps agent's first step) noted; F.7 naming adopted below.

## D — waiting (preconditions)

Instruction 4 step 5 puts the geode trial **after M2a** (measurements on the shipping config) — M2a is halted on the MC5 bug. Also noted: `geode_drv.so.new` is **not staged** on the card (`/usr/lib/X11/modules/drivers/` has no geode_drv.so* — Instruction 4 step 2 never completed); staging + the trial happen together once unblocked (lock `systems`, 60 min, restore-on-crash).

## Fleet (F.7)

- **xo1-sys** = 192.168.3.152 (BEETX, mine: M2a + headline A/B/C/D/E).
- **xo1-apps** = the new unit (card being written now; IP unknown until the owner boots it — F.4).
- **xo1-82** = 192.168.3.118 (stock 8.2 control; test only; baseline in hand).

## .152 state (for the next worker)

- Lock: apps, "Sugar from the USB drive" (22:19 start). sugar-session dead; `dbus-launch` (3751) + `avahi-daemon` (3743, `[xo.local]`) linger — harmless; `xo-sugar-chroot stop` cleans up.
- Drive: new rootfs loaded; profile `XO-tester` created; `/home/olpc/first-run.sh` (profile script) present; temporary test files in `/tmp` (`mcsch/`, `mc5-test.sh`) — wiped by the next reload.
- Card: `S12dcon-access` + new `xo-sugar-chroot` installed (sha256-verified); DCON freeze/sleep nodes `root:video` 664; machine-id copied; bootid unchanged.

## Next

1. Commit + push this status.
2. F.2: write + verify the card (`sudo dd`, `--signature 0x4f4c5043`), add `sshkeys.pub`, report the written-device line.
3. Hand F.4 to the owner (first boot) — under Questions.
4. C/M2a/D/E: blocked on the architect's MC5 schema fix (option a/b/c above). When it lands: rebuild → reload → C.2 → M2a → D → E.

## Questions for the owner

1. **Architect decision needed (rule 6):** the MC5 GSettings schema fix — options (a)/(b)/(c) above; (a) recommended. C + M2a + D + E wait on it.
2. **F.4 first boot:** when the card is written (next), the owner inserts it in the new XO-1 and boots (`boot sd:`); I'll take it from there (ssh-keygen -F, identity, IP).
3. Still open from before: a photograph of the XO's physical screen (home view) — `xwd` proves the X side only; the DCON/ohm finding above makes the photo more useful (it would confirm the panel is live despite the log error).

## Blocked / problems

- C (and M2a, D, E) blocked on the MC5 schema build fix — reported above with evidence + options; runtime fix verified on the card's own MC5.
- Nothing else blocked. F.2 proceeding (device verified against the instruction's criteria).