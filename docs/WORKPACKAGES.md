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
   After changing package options mid-build, `make <pkg>-dirclean` every package whose options changed
   (and its dependents), because Buildroot doesn't rebuild finished packages on option changes.
   Example: adding util-linux `mount` enabled libmount, so GLib then failed with
   `Dependency "mount" not found` until `util-linux-dirclean libglib2-dirclean`.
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
* **Step 1 done (recipe), build test pending:** `package/python2` is Buildroot 2021.02.12's Python 2.7.18
  recipe, renamed (2026.02 still defines `BR2_PACKAGE_PYTHON` as a legacy marker) and changed so that:
  * the build host's `python` is never pointed at Python 2 (Buildroot's host tools expect Python 3);
  * no staging `python-config` symlink (Python 3 packages must not see Python 2);
  * on the XO, `/usr/bin/python` points to python2, set at the finalize stage so it wins over python3;
  * byte-compiling uses Python 2's own `compileall` (Buildroot's `pycompile.py` is Python 3-only).
  * SSL stays off (Python 2.7 can't use OpenSSL 3). `hashlib` still works through the built-in
    md5/sha modules, because `--disable-hashlib` only drops the OpenSSL backend.
  * Sugar needs these on in the shared fragment: `BR2_PACKAGE_PYTHON2_ZLIB` (bundles are zip files),
    `BR2_PACKAGE_PYTHON2_PYEXPAT`, `BR2_PACKAGE_PYTHON2_READLINE` (Pippy/Terminal).
* **Still to write from scratch** (absent even in Buildroot 2021.02, which only had the Python 3 PyGObject):
  PyGObject 2.28, PyGTK 2.24, gnome-python GConf bindings, dbus-python for py2, hippo-canvas,
  python-wnck, and xapian Python 2 bindings.
* Can be revived from 2021.02.12: `libgtk2` (2.24.33) and `gconf` (3.2.6). Current Buildroot
  has their dependencies (dbus-glib, libxml2, intltool, pango, atk, gdk-pixbuf).
* Accept: the Sugar home view comes up on both XOs. Report `ps` PSS of the sugar shell.

* **Step 3 done (2026-11-08, architect): recipes for the whole Sugar 0.96.3 stack**, 20 packages that resolve in
  Buildroot 2026.02.3 (`BR2_PACKAGE_SUGAR=y` pulls in everything; no legacy flags). Shared cross settings live in
  `package/olpc-python2.mk`: XO-side Python headers forced into generated Makefiles (`OLPC_PY2_FIX_INCLUDES`),
  `am_cv_python_*` site-packages, and GCC 14 leniency (`OLPC_LEGACY_CFLAGS`) for 2009-2012 C code.
  Every tarball URL was fetched and its SHA-256 recorded.
* **Step 4 (Hermes): first target build of the Sugar stack.**
  * Do: on top of the current configs, `make O=output/xo1 sugar` then the same for xo4. Expect to iterate; fix one
    package at a time, smallest change first, and report each fix with its log tail.
  * Likely trouble spots (architect's guesses, in order): `pkg-config --variable=defsdir/codegendir` returning
    paths without the staging prefix (pygtk, hippo-canvas, sugar-toolkit); `xapian-bindings` locating Python 2;
    GCC 14 errors not covered by `OLPC_LEGACY_CFLAGS`; gnome-python's waf/autotools choice (use autotools).
  * Accept: `sugar` builds for both boards; `scripts/check-elf.sh` passes; under qemu-user,
    `python2 -c "import gtk, gobject, dbus, gconf, rsvg, wnck, hippo, xapian, sugar"` succeeds on both targets.
  * Follow-up (architect): GConf schema registration at first boot (installed unregistered at build time).

 Wi-Fi bake-off + Pi 5 hotspot
* Do: wpa_supplicant vs iwd as NetworkManager backends, on both XOs, against a
  Pi 5 hotspot (2.4 GHz channel 6, WPA2-CCMP, PMF off).
* Accept: a table per XO and backend: connect time, RSS, 30-minute stability with
  `ping` (loss %, max latency), and reconnect after an AP reboot.

### WP-HW1: first contact with the real XOs (Hermes, 2026-11-09)
The XOs are on the owner's LAN. **The password comes from the owner; never write it into the repo, logs or reports.**
* XO-4: `olpc@192.168.3.32`, OLPC OS 13.2.11, kernel 3.5.7. Normal SSH.
* XO-1: `olpc@192.168.3.118`, **OLPC OS 11.3.0** (Fedora 14), kernel 2.6.35. Old SSH server (RSA/DSA host keys only):
  `ssh -o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa olpc@192.168.3.118`
  If key exchange also fails, add `-o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1`
  and, if needed, `-o Ciphers=+aes128-cbc`. Never ssh-dss.
* **Read-only.** No installs, no config changes, nothing written to internal storage except `/tmp`.
  No firmware or security commands (WP-04 rules apply).

Steps (start the WP-07 step 2 rebuild first, in tmux; these don't need the build machine):
1. **Recon, both XOs:** `scp tools/xo-recon.sh` to `/tmp` on each XO, then run it as root:
   `ssh -t <xo> "su -c 'sh /tmp/xo-recon.sh /tmp'"` (OLPC root has no password; `-t` because su may want a tty).
   Copy back `/tmp/xo-recon2-*.tar.gz` and commit them under `recon/2026-11-09/` (already redacted by default).
   Report: board, firmware version (`Q2xxx` / `Q7xxx`), errors.log line count.
2. **Serial link to the XO-1** (USB null-modem between the agent machine and the **XO-1**; the XO-1 already shows
   `FTDI USB Serial Device converter now attached to ttyUSB0`, so its kernel has the driver):
   * XO-1 side, as root: confirm `/dev/ttyUSB0` exists; then `setsid /sbin/agetty -L 115200 ttyUSB0 vt100 &`
     (temporary; gone at reboot. OLPC 11.3 is Fedora 14; if `agetty` takes its arguments in the old order, use
     `/sbin/agetty -L ttyUSB0 115200 vt100`).
   * Agent side: find the agent's end of the cable (`dmesg | grep ttyUSB`, usually `/dev/ttyUSB0`), then
     `tools/xo_serial_broker.py --port /dev/ttyUSBx --log-dir serial-logs` and
     `tools/xo_serial_client.py run '' --until 'login:'`.
   * Accept: the XO-1's `login:` prompt comes back through the broker. **Do not log in over serial:** the broker
     logs every keystroke, so a password typed there would land in the log. Stop the agetty afterwards.
   * Later (M3, the XO-4 kernel bring-up) the cable moves to the XO-4; the XO-1 runs mainline Linux already.
3. Report: a short `docs/HW-REPORT-2026-11-09.md` with the commands run and their output tails.

 robot client (absorbed into WP-15; kept as its first preset)
* Do: `nx-libs` (nxproxy only) + pyhoca-cli or a shell launcher, plus a Sugar activity "Robot".
* Accept: Blockly drag-and-drop from a Pi 5 Chromium kiosk is usable on both XOs over the hotspot.

### WP-10: sessions + switching (SPEC section 9): "Switch to XWEETX" / "Switch to Desktop"
* Do: E16 recipe and an XO keymap, plus a Sugar control-panel "Switch desktop"
  section and a "Back to Sugar" menu entry.
* Accept: a round trip Sugar → E16 → Sugar on both XOs with no reboot.

### WP-11: 7.x tracking build (CI)
* Do: build the latest 7.x stable with the same fragments, plus `hgpk` carried
  from 6.18 for the XO-1.
* Accept: weekly report: does it build, does `check-kconfig.sh` pass, and the
  boot-time, memory and benchmark differences against 6.18 on real hardware.

### WP-12: activity interface spec + conformance tests (the XWEETX spec)
* Collaboration (Telepathy) interfaces: documented, but **not implemented until v0.2/v0.3** (SPEC section 10).
* Do: write `docs/ACTIVITY-INTERFACE.md` from the Sugar 0.94 and 0.12x toolkit sources.
  Cover the D-Bus services (Shell, Activity, DataStore, Journal object chooser), the X11 window
  properties (`_SUGAR_ACTIVITY_ID`, `_SUGAR_BUNDLE_ID`), the bundle format (`activity.info`,
  `.xo`), the `~/.sugar` layout and the datastore on-disk format.
* Then: a conformance suite (Python or shell + `dbus-send`) that exercises each D-Bus
  call and launches about 10 reference activities (Write, Paint, Calculate, Turtle Art, Terminal,
  Read, Memorize, Maze, Etoys, Chat). Each one is saved to the Journal and resumed.
* Accept: the suite passes against stock Sugar on the stock OLPC OS, which proves the
  suite itself is correct, and then against our Sugar 0.94 build.

### WP-13: activity runtimes + zygote launcher
* Do: package the legacy runtime (Py2/GTK2/sugar-toolkit 0.94) and the modern runtime
  (Py3/GTK3/sugar-toolkit-gtk3) as self-contained, side-by-side runtimes.
  Add a zygote per runtime: one preloaded interpreter plus toolkit, forked for each activity launch.
* Accept: WP-12 passes with both runtimes. Activity launch time and memory with and without
  the zygote are measured on the XO-1 and the XO-4.

### WP-14: XWEETX prototype (gated: starts after M6)
* Do: build Enlightenment 0.25 + EFL 1.28 with plain Lua (not LuaJIT) for both XOs.
  Then make a minimal XWEETX profile: home view ring of activity icons, frame,
  Journal list from the real datastore, and launching a legacy activity through the WP-12 interface.
* Measure on both XOs against Sugar 0.94: idle PSS, shell startup time, home view
  frame time, and the cost of compositing a window move on the XO-1 (animations off).
* Check: Arabic and Devanagari labels shape correctly; one input method works in an Elementary entry.
* Accept: a report with numbers. The architect decides whether to go ahead.

### WP-15: xiox, remote-rendered web browser (moved 2026-11-08)
* Lives in **https://github.com/coreyfro/xiox**: renderer, front ends, protocol, spec and its work items.
* Here, only the XO-image side: package the pinned xiox release's `xweetx-sugar` front end plus XO-side
  nx-libs, and run xiox's v1 acceptance (one host, one tab, wizard, CoderBot preset) from both XOs.
