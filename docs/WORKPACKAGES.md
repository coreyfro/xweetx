# Work packages for Hermes

## Rules of engagement (every work package)

1. **Never write internal storage.** No writes to the XO-1 NAND or the XO-4 eMMC (`mmcblk0` on stock).
   The SD card and the build host are the only places you write.
2. **Never flash or change firmware.** Over serial, use only the allowlisted
   firmware commands (WP-04). Never run firmware update, NAND/eMMC update or
   security/write-protect commands. If unsure, stop and ask.
3. **Evidence, not claims.** Every report includes the exact commands run, the last 50
   lines of any failing log, and the artifact paths. "It works" without a log
   counts as not done.
4. **Change fragments, not generated files.** Edit `board/*/*.fragment`, then run
   `scripts/mkdefconfig.sh`, `scripts/check-parity.sh` and `scripts/check-brconfig.sh`.
5. **Kernel option changes** must pass `scripts/check-kconfig.sh` on 6.18 (and on 7.x for WP-11).
6. **Escalate to the architect:** device tree changes, kernel boot failures, anything
   touching partitions, and any change to the shared package set.

## Setup (once)

```sh
git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git
cd buildroot && git apply ../olpc-modern/patches/buildroot/*.patch
make BR2_EXTERNAL=../olpc-modern O=output/xo1 xo1_defconfig
make BR2_EXTERNAL=../olpc-modern O=output/xo4 xo4_defconfig
```

---

### WP-00: toolchains (M1 prerequisite)
* Do: `make O=output/xo1 toolchain` and `make O=output/xo4 toolchain`.
* Accept: both finish. Report `output/*/host/bin/*-gcc -v`. For the XO-4, confirm
  that `-mcpu=marvell-pj4 -mfpu=neon` appears in the toolchain wrapper flags
  (compile a hello-world with `-v`).

### WP-01: XO-1 base image (M1)
* Do: `make O=output/xo1` (base system only; the legacy stack isn't wired in yet).
* Accept: build passes. Then `rootfs.ext4` and `bzImage` go onto the SD card (WP-03), and the XO-1
  boots to a login on tty2 and over SSH via USB-Ethernet. Report: full `dmesg`,
  `free -m`, `cat /proc/swaps` (zram active), boot time to login (stopwatch or
  `dmesg` timestamps), and whether libertas loads `usb8388_olpc.bin`.

### WP-02: XO-4 kernel bring-up (M3), architect-supervised
* Do: build `output/xo4` and produce `zImage` with the appended DTB.
* Boot plan, one change at a time:
  1. the stock DTS as committed;
  2. if the screen stays black, set `framebuffer@` reg from recon v2 `smem_start`;
  3. capture the console via `console=ttyUSB0` once USB is up.
* Accept: the kernel reaches userspace. Report the console log from the null-modem
  cable and `ls /sys/bus/platform/devices/*/driver`.

### WP-03: SD image assembly
* Do: `scripts/mk-sdimage.sh <buildroot>`, write the image to the 16 GB card, grow partition 4 (SPEC §4).
* Accept: `fdisk -l` shows the 4 partitions and disk identifier `0x4f4c5043`.
  Both XOs print their branch banner (M0 test, docs/M0-BOOT-TEST.md).

### WP-04: serial broker with firmware allowlist
* Do: a small Python (pyserial) daemon on the build host. It owns `/dev/ttyUSB0`,
  timestamps every line to a log file, and exposes "send line" / "read until
  prompt" to Hermes.
* At the firmware `ok` prompt it only forwards allowlisted words: `boot`, `printenv`,
  `devalias`, `.version`, `.properties`, `dev`, `dend`, `ls`, `dir`, `see`,
  `sifting`, `words`, `reset-all`, `setenv boot-device`, `setenv auto-boot?`.
  Everything else is refused and logged.
* Accept: refuses `flash`, `fs-update`, `enable-security`; logs a full XO boot.

### WP-05: DCON driver port (required for outdoor use)
* Reference: `drivers/staging/olpc_dcon/` from Linux **v6.12** (the last tree that has it).
* Do: out-of-tree module for 6.18. Scope, in order:
  1. backlight class device;
  2. mono/colour mode sysfs (`monochrome`);
  3. sleep / blank.
  Display freeze integration with the fbdev/DRM driver is out of scope for v1.
  * XO-1 glue: CS5536 GPIOs, as in the old `olpc_dcon_xo_1.c`.
  * XO-4 glue: new, from DT `olpc,xo1.75-dcon` with stat0/stat1/load GPIOs.
* Accept: `/sys/class/backlight/*` brightness 0..15 works on both, and
  `monochrome` toggles the panel mode.

### WP-06: XO-4 audio
* Do: add MMP3 SSPA, ADMA and audio-clock nodes (pattern: `mmp2.dtsi` plus the MMP3
  register map from the stock firmware's tree), then enable `audio-codec@1a` with an audio-graph-card as in the XO-1.75 DTS.
* Accept: `aplay -l` lists the card; `speaker-test` is audible. Architect review of the DTS.

### WP-07: legacy Sugar 0.94 stack (largest package)
* Do: recipes in `package/`, in dependency order: python2.7 (host + target),
  gtk2 (+ atk/pango/cairo from Buildroot), pygobject 2.28, pycairo (py2), pygtk 2.24,
  dbus-python (py2), gconf + python bindings, telepathy-glib/-python, avahi
  python bindings, then sugar-toolkit, sugar-artwork, sugar-datastore and sugar 0.94.
* Each recipe is one commit with the build log tail.
* Accept: the Sugar home view comes up on both XOs. Report `ps` PSS of the sugar shell.

### WP-08: Wi-Fi bake-off + Pi 5 hotspot
* Do: wpa_supplicant vs iwd as NetworkManager backends, on both XOs, against a
  Pi 5 hotspot (2.4 GHz channel 6, WPA2-CCMP, PMF off).
* Accept: a table per XO and backend: connect time, RSS, 30-minute stability with
  `ping` (loss %, max latency), and reconnect after an AP reboot.

### WP-09: robot client
* Do: `nx-libs` (nxproxy only) + pyhoca-cli or a shell launcher, plus a Sugar activity "Robot".
* Accept: Blockly drag-and-drop from a Pi 5 Chromium kiosk is usable on both XOs over the hotspot.

### WP-10: E16 + switch-desktop
* Do: E16 recipe and an XO keymap, plus a Sugar control-panel "Switch desktop"
  section and a "Back to Sugar" menu entry.
* Accept: a round trip Sugar → E16 → Sugar on both XOs with no reboot.

### WP-11: 7.x tracking build (CI)
* Do: build the latest 7.x stable with the same fragments, plus `hgpk` carried
  from 6.18 for the XO-1.
* Accept: weekly report: does it build, does `check-kconfig.sh` pass, and the
  boot-time, memory and benchmark differences against 6.18 on real hardware.
