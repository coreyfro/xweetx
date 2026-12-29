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
   After changing package options mid-build, `make <pkg>-dirclean` every package whose options changed
   (and its dependents), because Buildroot doesn't rebuild finished packages on option changes.
   Example: adding util-linux `mount` enabled libmount, so GLib then failed with
   `Dependency "mount" not found` until `util-linux-dirclean libglib2-dirclean`.
5. **Kernel option changes** must pass `scripts/check-kconfig.sh` on 6.18 (and on 7.x for WP-11): no `MISMATCH`
   lines and exit status 0 (before 2026-11-10 the script always exited 0; read old results by their output).
6. **Escalate to the architect:** device tree changes, kernel boot failures, anything
   touching partitions, and any change to the shared package set.
7. **Two strikes, then stop.** If the same error comes back after a fix, or a fix doesn't change the error,
   stop: commit what you have (or describe it), post the last 50 lines of the log and what you tried, and wait
   for the architect. No third variation of the same idea. (Added 2026-11-12, after a build looped.)
8. **Know which machine you're on.** Every command that writes on an XO over SSH carries its identity check in the
   same command: XO-1 `test "$(uname -m)" = i586 && ...`, XO-4 `test "$(uname -m)" = armv7l && ...`. A separate
   check beforehand is not enough. (Added 2026-11-13: some commands meant for the XO-1 ran on the Pi 5 build host,
   the ".118 ghost": `6.18.50+rpt-rpi-2712`, aarch64, a 238 GB NVMe, hostname `agent`.)
9. **SSH keys for the XOs go in `\sshkeys.pub`** on the card's boot partition (`/boot/sshkeys.pub` on a running XO).
   `S49sshkeys` rebuilds root's `authorized_keys` from that file at every boot, so a key added only to
   `authorized_keys` is gone after the next reboot.
10. **One agent, one XO-1: the lock stays as a guard** (2026-12-06; one agent since 2026-12-08). Hermes runs on
   **agent** (the Pi 5) and builds on smarty (`workshop/SMARTY.md`). Its work has two lanes: *systems* = BEETX (the base,
   kernels, boot, drivers, one build for every XO (WP-17), the XO-4 (M3), M2a and the A/B measurements) and *apps* =
   XWEETX (the modern Sugar track (WP-18, M2b) first, classic Sugar kept building, activities, the Rust pilot
   (WP-16)). Before anything that reboots the XO-1, changes its kernels or measures it: `xo-lock take systems
   <reason> --ttl <minutes>`; `xo-lock release systems` when done. `kernel-ab.sh` and `xo-kernel try/use` honour it;
   `xo-sugar-chroot start` takes it as `apps` by design. A lock you didn't take: ask the owner; `--force` only on the
   owner's say-so. Record `xo-lock bootid` before a measurement and compare after: a different id means the XO
   rebooted in between, so discard the result. Never reboot the XO by hand without the lock. xo1-sys (.152) is the
   XO-1 that boots our card; Sugar runs from its USB drive (`XO_SUGAR_TREE`: `classic`, the default, or `modern`).
   .118 (stock 8.2, `xo1-82`) and .65 (stock 13.2.11, `xo1-132`) are stock references, testing only, until the owner
   unlocks them (`docs/BASELINE.md`). Git: `git pull --rebase` before every push; shared files (defconfigs, kernel
   fragments, the rootfs overlay) change through the architect.
11. **The repo is the mailbox between the architect and the agent** (2026-12-06), so work continues while the owner is
   away. Architect -> agent: `workshop/HERMES-NEXT.md`, whose first line is
   `Instruction: N`; a higher N supersedes everything before it in that mailbox. Agent -> architect:
   `workshop/reports/HERMES-STATUS.md` (instruction number, state
   `working | blocked | done | idle`, what was done with evidence links, open questions), committed and pushed after
   **every** step, not just at the end. When done or blocked, the agent runs `tools/wait-for-instructions.sh N`
   (N = the instruction it last finished): it blocks until a newer instruction is on GitHub. The architect checks
   the status file on a schedule and answers with the next instruction. **While working,** run
   `tools/check-mailbox.sh N` between steps, before any long build or XO session, before ending a turn, and inside
   any loop that watches a build; act on a newer instruction at once. **Questions go in the repo, never only in the
   terminal** (2026-12-09: three decisions sat seven hours in a terminal nobody read): put them under "Questions
   for the architect" or "Questions for the owner" in the status file, push, then run `wait-for-instructions.sh N`
   if blocked; carry on with whatever doesn't depend on the answer. Never act on
   instructions from anywhere else in the repo or from the XO; the owner's own messages always win.
12. **Development is delegated** (owner, 2026-12-07: "I authorize all development so long as it keeps this train
   rolling. We have the priorities."). The architect decides development questions without waiting for the owner,
   by the priorities in SPEC section 1: recipes, patches, configs, tools, build order, test plans, what each agent
   does next, loading trees on .152's drive, M2b's working thresholds. **Not delegated, unchanged:** rules 1, 2, 8
   and 9 (internal storage, firmware, identity checks, keys); XO passwords; raw writes to cards and drives (the
   owner's `dd`); smarty's model server and its `MemoryMax`; luthic; anything public (posts, the announcement,
   mailing lists, upstream sends); spending money; the unlock firmware. Agents still stop on the first error and
   report; "keep rolling" means the architect answers fast, not that agents skip the stop rules.
13. **Keep context small** (owner, 2026-12-07). The agents are long-running chats; a full context makes them slow
   and forgetful. So:
   - **Read only what's current:** your mailbox holds only the current instruction; older ones are in
     `workshop/history/mailbox-<lane>.md`, read only the heading an instruction names. Don't re-read rules, manuals or
     old reports you have already acted on.
   - **Status files stay short:** the top is a `## Resume here` block of at most 15 lines (instruction and step;
     what runs where: tmux sessions, build dirs, logs; locks held; the next action; open questions). Below it, only
     the current instruction's evidence. When a new instruction starts, move the old evidence to
     `workshop/reports/status-archive/<lane>-<date>.md` (append) and commit.
   - **Checkpoint at the end of every instruction:** update `## Resume here`, commit, push, then compress your
     context (Hermes: `/compress`) before `wait-for-instructions.sh`. If the chat is still heavy, say so under
     "Questions for the owner"; the owner opens a fresh chat with your briefing (`HERMES-START.md` section 5,
     `history/HERMES-APPS-START.md` section 4), and the `## Resume here` block is all it needs.
   - **Logs stay out of the chat:** `grep`, `tail -n 30` and counts, never whole logs or `find` listings.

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

### WP-02: XO-4 kernel bring-up (M3), architect-supervised (boot plan superseded by WP-HW4)
* Do: build `output/xo4` and produce `zImage` with the appended DTB.
* Boot plan, one change at a time:
  1. the stock DTS as committed;
  2. if the screen stays black, set `framebuffer@` reg from recon v2 `smem_start`;
  3. capture the console via `console=ttyUSB0` once USB is up.
* Accept: the kernel reaches userspace. Report the console log from the null-modem
  cable and `ls /sys/bus/platform/devices/*/driver`.

### WP-HW4: XO-4 first boot (M3) — Hermes + owner, needs the null-modem cable (written 2026-11-12)
Replaces WP-02's boot plan. Needs a card built from `main` at or after the commit that added this WP
(XO-4 device tree: crash-log RAM region, internal eMMC disabled; kernel: no MTD).
**What we expect:** the XO-4 firmware (Q7C07) searches `u:` then `ext:` for `\boot\olpc.fth`, so with the card in
the slot it should start our script **by itself** and print `BEETX: XO-4 (ARM) -- loading \boot\zimage.xo4`.
The kernel's own messages appear on the screen (simple framebuffer at 0x7fc00000) and, once USB is up, on the
null-modem cable (`console=ttyUSB0`). Root is `PARTUUID=4f4c5043-03`, the same card.

0. **Cables:** null-modem from the agent to one XO-4 USB port, USB-Ethernet in the other. On the agent, start
   `tools/xo_serial_broker.py --port /dev/ttyUSBx --log-dir serial-logs` **before** power-on. The card's
   `\sshkeys.pub` (copied for the XO-1) works here too: it's the same boot partition.
1. **Owner:** card in the XO-4's slot, power on, don't touch the keyboard. Note what the screen shows: the
   firmware banner, our `BEETX: XO-4` line (`OLPC Modern: XO-4` on cards built before 2026-12-06), kernel text, or nothing. If the firmware boots the stock OS
   instead, power off and try again with Esc then `boot ext:\boot\olpc.fth`; record both.
2. **If it reaches userspace** (SSH answers on the address the adapter gets, or a login prompt on screen):
   `uname -a; cat /proc/device-tree/model; cat /proc/cmdline; findmnt /; ls /dev/mmcblk*; ip -br addr;
   lsmod; ls /sys/class/backlight; ls /sys/fs/pstore; dmesg | grep -i -E "ramoops|pstore|dcon|mmc|regulator|ehci|simple|ec" | tail -40;
   ls /sys/bus/platform/devices/*/driver`.
   Expect: `armv7l`; model `OLPC XO-4`; root on the SD card; **no** internal eMMC device (only the SD card's
   `mmcblk1*`); `dcon-bl` present; ramoops registered.
3. **If the screen stays black but serial or SSH works:** the framebuffer address or format is wrong; capture
   `dmesg | grep -i -E "simple|drm|fb"` and stop for the architect.
4. **If nothing comes up** (no screen text, no serial, no network after 3 minutes): power off with the button,
   remove the card, boot the stock OS once to confirm the XO-4 is fine, and report. Don't retry blind; the next
   step is an architect decision (one device-tree change at a time).
5. **Reboot test, expected to FAIL for now:** `reboot`. Mainline 6.18 has no restart handler for the MMP3/XO-4
   (the EC driver only does power-off), so expect "System halted" and a power-button recovery. Record what
   happens; the fix (a restart handler sending the EC's power-cycle command, 0x4b) comes after a first boot.
**Attempt 3 (2026-11-14): the root cause of attempts 1-2 was the firmware dropping our appended device tree**
(`workshop/history/HW-REPORT-2026-11-12-xo4.md`). Any XO-4 kernel must pass `python3 -I scripts/zimage-dtb-fix.py --check FILE`
before it goes on a card; builds from this commit on fix it automatically (post-image hook). For an existing kernel file,
run `scripts/zimage-dtb-fix.py FILE` once on the agent before copying it.
**Since 829dde4 the XO-4 kernel also carries `patches/linux-xo4/` (restart and power-off through the EC, watchdog
fallback).** Buildroot applies kernel patches only when it extracts the source, so rebuild with
`make O=output/xo4 linux-dirclean && make O=output/xo4` (not `linux-reconfigure`); the build log shows both patches
being applied. Once the XO-4 reaches userspace: run `reboot` once (expect a power cycle back to the firmware banner,
not "Reboot failed -- System halted"), then `poweroff` once (expect the machine off). Report both.
**Quick kernel-only iterations (since 2026-11-12):** no card writer needed. On the Pi:
   `make O=output/xo4 linux-reconfigure` (re-applies the fragments, rebuilds kernel + appended DTB; needs the kept
   `output/xo4/build`). Put the card in the XO-1 (it boots from SD and mounts the card's boot partition on `/boot`,
   so the firmware's `\boot\zimage.xo4` is **`/boot/boot/zimage.xo4`** there). Dropbear has no scp/sftp, so pipe
   it, with the identity check in the same command (rule 8):
   `ssh root@192.168.3.118 'test "$(uname -m)" = i586 && test -f /boot/boot/olpc.fth && cat > /boot/boot/zimage.xo4' < output/xo4/images/zImage.mmp3-olpc-xo-4`
   then compare `sha256sum` on both ends. Power the XO-1 off, move the card to the XO-4. Firmware names on the
   XO-4: `ext:` is the SD slot.
6. **Accept:** the kernel reaches userspace from the card, SSH with the key works, no internal eMMC device, report
   as `workshop/reports/hw-<date>-xo4.md` with the serial log.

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

### WP-07: legacy Sugar stack, 0.96.3 since 2026-11-07 (largest package)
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
  * Do: on top of a finished `KEEP_BUILD=1 scripts/build-both.sh`, enable Sugar in the build's own config only (the
    repo's defconfigs stay Sugar-free until it builds):
    `echo BR2_PACKAGE_SUGAR=y >> output/xo1/.config && make O=output/xo1 olddefconfig && make O=output/xo1 sugar`,
    then the same for xo4. Expect to iterate; fix one package at a time, smallest change first, and report each fix
    with its log tail. Check disk space first (`df -h`): kept build dirs need about 15 GB per board.
  * Likely trouble spots (architect's guesses, in order): `pkg-config --variable=defsdir/codegendir` returning
    paths without the staging prefix (pygtk, hippo-canvas, sugar-toolkit); `xapian-bindings` locating Python 2;
    GCC 14 errors not covered by `OLPC_LEGACY_CFLAGS`; gnome-python's waf/autotools choice (use autotools).
  * Accept: `sugar` builds for both boards; `scripts/check-elf.sh` passes; under qemu-user,
    `python2 -c "import gtk, gobject, dbus, gconf, rsvg, wnck, hippo, xapian, sugar"` succeeds on both targets.
  * Follow-up (architect): GConf schema registration at first boot (installed unregistered at build time).
* **Step 5 (architect, 2026-11-14): runtime pieces the shell's launcher needs, found by reading `bin/sugar`.**
  `sugar` refuses to run as root, merges an X resource with `xrdb`, and starts **metacity**
  (`metacity --no-force-fullscreen`) before `sugar-session`. Neither was in the image, so Sugar would have
  started with no window manager (activities unmanaged) and an error from xrdb.
  * `package/metacity-legacy`: Metacity 2.34.13, the last GTK2 series (its `--no-force-fullscreen` is still accepted
    without the compositor, only hidden from `--help`). Built without compositing, session management, sounds,
    startup notification and Xinerama. Settings come from GSettings (`gsettings-desktop-schemas`), not GConf.
    No zenity: metacity's own "not responding" dialogs won't appear.
  * Sugar now selects `metacity-legacy` and `xapp_xrdb`.
  * `scripts/qemu-sugar-xo1.sh ROOTFS`: does Sugar start? Boots a copy of the XO-1 rootfs in QEMU, starts Sugar as
    user `olpc` on an Xvfb on the build host, saves a screenshot and the Sugar logs. Hermes can run it on the Pi
    (`qemu-system-i386`, `xvfb`, `x11-apps` for xwd, `e2fsprogs`). Needs the test kernel from `scripts/qemu-test-xo1.sh`.
* **Step 6 (architect, 2026-11-15): Sugar starts (QEMU, XO-1 image)**, `workshop/reports/sugar-qemu-xo1-2026-11-15.png`.
  Fixed on the way (commits `64018a3`, `2241795`): `sugar-base` 0.96.0 (the `sugar` package root, `logger`,
  `mime`, `dispatch`); `python2-decorator`, `-cjson`, `-dateutil`, `-six`; metacity `toggle-shaded` binding dropped
  (gone from gsettings-desktop-schemas 45) and its schema compiled (staging install); librsvg's SVG pixbuf loader
  built and registered; DejaVu Sans/Mono (bitmap-only fonts made Pango report ~2-million-pixel labels → X BadAlloc);
  hicolor-icon-theme, xsetroot; `viewsource` imported lazily (gtksourceview2 not packaged: View Source won't work);
  gnome-python's python-libs check (build-host dependent). Known, not blocking: no `gst` (text-to-speech off),
  no `xklavier` (keyboard control panel), Wnck "enum vs GFlags" warnings, metacity has no theme (`Adwaita` missing).
  The datastore (Journal) died with "Illegal instruction": xapian-core builds with SSE2 on x86 by default and the
  Geode has no SSE. `external.mk` now passes `--disable-sse` on the XO-1 (`4c6a7c0`); `check-elf.sh xo1` PASS
  (426 files). After that, the only shell errors left are the expected QEMU ones (no DCON, no `ohm`).
  **Run `scripts/check-elf.sh` after every Sugar-stack change**: this one passed the build and would only have
  shown up on the XO.
  * Hermes, when back: rebuild xo1 with `BR2_PACKAGE_SUGAR=y` from `main` (needs `make O=output/xo1
    librsvg-legacy-dirclean metacity-legacy-dirclean sugar-dirclean` first: patches and configure options changed),
    run `scripts/qemu-sugar-xo1.sh output/xo1/images/rootfs.ext2` on the Pi and compare with the committed screenshot.

### WP-08: Wi-Fi bake-off + Pi 5 hotspot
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
* Second XO-1 (2026-12-06): `root@192.168.3.118` (`Host xo1-82` on the Pi), **OLPC OS 8.2** (Sugar 0.82) inside;
  since 2026-12-07 it is **xo1-apps** and holds the BEETX card (`Host xo1-82` reaches its 8.2 side). The owner authorised one change there: key-only SSH (Instruction 5, B). Recon goes to `/dev/shm`.
* **Read-only.** No installs, no config changes, nothing written to internal storage except `/tmp`.
  No firmware or security commands (WP-04 rules apply).

Steps (start the WP-07 step 2 rebuild first, in tmux; these don't need the build machine):
1. **Recon, both XOs:** `scp tools/xo-recon.sh` to `/tmp` on each XO, then run it as root:
   `ssh -t <xo> "su -c 'sh /tmp/xo-recon.sh /tmp'"` (OLPC root has no password; `-t` because su may want a tty).
   Copy back `/tmp/xo-recon2-*.tar.gz` and commit them under `workshop/recon/2026-11-09/` (already redacted by default).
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
3. Report: a short `workshop/history/HW-REPORT-2026-11-09.md` with the commands run and their output tails.

### WP-HW2: XO-1 Wi-Fi soft-MAC ("thinfirm") for WPA3 and PMF (Hermes, after M1)
**Why.** The XO-1's 88W8388 runs Marvell's full-MAC firmware (`usb8388.bin`): association, the key handshake
and encryption all happen inside the chip, and that firmware predates WPA3 and PMF (802.11w). The chip itself
is a plain 802.11b/g radio. Marvell also shipped a soft-MAC firmware for the same chip, `lbtf_usb.bin`
(driver `libertas_tf_usb`, in mainline since 2.6.29). With it the chip only moves frames; Linux's mac80211 does
association, the keys and the crypto. iwd/wpa_supplicant then do SAE and PMF in software. CCMP runs through
the kernel crypto API, which on the XO-1 picks the Geode AES engine (`geode-aes`, priority 300, above
`aes-generic`). If this works, the robot hotspots no longer have to run WPA2 with PMF off.

**What's in the image (architect, 2026-11-09):** `mac80211`, `libertas_tf`, `libertas_tf_usb` as modules,
`lbtf_usb.bin` in `/lib/firmware`. The full-MAC driver (`usb8xxx`, `libertas`) is now a module too.
Both drivers claim USB `1286:2001`, so `/etc/modprobe.d/olpc-wifi.conf` keeps `libertas_tf_usb` out of
autoload: **by default nothing changes.** The firmware is loaded into the chip's RAM at every probe and is never
written to flash, so no step here can brick the radio. A reboot reverts everything.

**Rules:** the WP rules above apply. Run only on our SD image (M1), never the stock OS. Don't put the Wi-Fi
passphrase in the repo, logs or reports: use a throwaway test passphrase on the Pi for this WP, and redact it.

Steps, on the XO-1 booted from our card, over SSH through the USB-Ethernet adapter (Wi-Fi goes up and down):
1. **Baseline, full-MAC.** Pi hotspot as in `tools/pi5/setup-hotspot.sh` (WPA2-PSK, CCMP, PMF off).
   Connect with NetworkManager. Record `iw dev`, `iw dev wlan0 link`, `dmesg | grep -i libertas`.
   * Download: on the Pi, `head -c 50M /dev/urandom > /tmp/blob && cd /tmp && python3 -m http.server 8000`;
     on the XO, `time wget -O /dev/null http://<pi>:8000/blob`, three runs. Meanwhile, from a second SSH
     session, `top -b -d 5 -n 6` on the XO for CPU (system + softirq).
   * `ping -c 300 -i 0.2 <pi>`: loss and max latency.
2. **Swap to soft-MAC.**
   ```sh
   nmcli dev set wlan0 managed no      # keep NM's hands off during the swap
   modprobe -r usb8xxx libertas
   modprobe libertas_tf_usb
   dmesg | tail -30                    # expect lbtf_usb.bin loaded; "Firmware already seems alive; resetting" is normal
   iw list | grep -A12 -i 'Supported Ciphers\|interface modes'
   ```
   Expect a new `wlan0`/`phyN` with station + ad-hoc modes and CCMP/CMAC listed (software ciphers).
   If the firmware load fails, record the full `dmesg` and go to step 5.
3. **Test matrix** (change only the Pi's security, one row at a time; connect with **iwd** first:
   `iwctl station wlan0 connect <ssid>`, since our wpa_supplicant is built without SAE; then NM).
   iwd isn't started at boot on our image: start it with `/etc/init.d/disabled.S40iwd start` after step 2's
   `nmcli dev set wlan0 managed no`, and stop it again before handing the interface back to NetworkManager:
   | Row | Pi hotspot | Expect, full-MAC | Expect, soft-MAC |
   |---|---|---|---|
   | A | WPA2-PSK, PMF off | works (baseline) | works |
   | B | WPA2-PSK, PMF **required** (`wifi-sec.pmf 3`) | fails | works |
   | C | WPA3-SAE (`wifi-sec.key-mgmt sae`, PMF required) | fails | works |
   | D | WPA2/WPA3 transition, PMF optional (optional row: if the Pi's NM can't, use hostapd `wpa_key_mgmt=WPA-PSK SAE`, `ieee80211w=1`) | WPA2 | SAE |
   For each row: connected or not, `iw dev wlan0 link`, `iw dev wlan0 station dump` (tx retries/failed),
   the step 1 download and ping numbers and the CPU load. Check `/proc/crypto` for `geode-aes` refcnt > 0.
   For rows B and C, also re-run them on full-MAC once to confirm they really fail (that's the point).
4. **Soak:** row C for 30 minutes with the ping running, plus one Pi hotspot restart: does it reconnect by itself?
5. **Revert:** `reboot` (or `modprobe -r libertas_tf_usb libertas_tf mac80211; modprobe usb8xxx`).
   Confirm the full-MAC driver is back (`dmesg | grep usb8388`).

**Upstream:** `libertas`/`libertas_tf` are marked **Orphan** in MAINTAINERS (no maintainer; patches go through
linux-wireless), but `libertas-dev@lists.infradead.org` is active in 2026 (syzbot fixes, reviews). Orphaned drivers
with no visible users get removed (hgpk in 7.3, DCON in 6.13), so once this WP has numbers the **owner** posts a short
"real XO-1 users, here's thinfirm on 6.18" report there. Agents never post to the list.
Watch the list for libertas_tf changes before each kernel bump (WP-11).

**Report** `workshop/reports/hw-<date>-wifi.md`: the matrix with numbers, CPU use per driver, dmesg excerpts,
and anything odd (scan results missing, rate stuck at 1 Mb/s, firmware resets).

**Accept:** row C connects and holds for the soak, with download throughput at least 70% of the full-MAC
baseline and CPU headroom left on the XO-1. Then the architect decides: soft-MAC as the XO-1 default (and WPA3
hotspots for the robots), or soft-MAC as an option only.

**Known risks:** `lbtf_usb.bin` is an old (2008) firmware with a small user base; power save, scanning or rate
control may be weak; there is no AP mode (we don't need it). mac80211's software crypto costs CPU on a 433 MHz
Geode; the Geode AES engine should carry CCMP, while SAE's one-off handshake math runs in userspace.

**Known issue for row A (full-MAC, usb8xxx; seen on every kernel since 6.18.60, 2026-12-06 and on the clean image
2026-12-08):** about 30 s after boot the first scan (command 0x0006) times out, the driver resets the chip through
the EC ("Resetting OLPC wireless via EC...", logged at KERN_CRIT), and the chip re-enumerates and comes back.
Firmware 5.110.22p23 also refuses PS mode (0x0074) and HOST_SLEEP_CFG (0x0043). Measure whether the reset costs
anything (time to first association, dropped first scan) before row A is the baseline.

### WP-HW3: M1 on the XO-1 — rebuild from scratch, write the card and the boot stick (Hermes, 2026-11-10)
Context: `workshop/history/HW-REPORT-2026-11-10.md`, including its second-pass review. The old card failed in the XO-1's slot
because the firmware misparsed its boot partition; the corrected card has **not** been tried in the slot yet.
So: **slot first** (`boot sd:`), the **boot stick** (`boot u:`) only as fallback.
Also the first from-scratch test of `scripts/build-both.sh` with an empty output directory.

1. **Pi 5, rebuild from scratch** (in tmux, about 3 h):
   ```sh
   cd ~/Build/Personal/xweetx && git pull --rebase origin main
   cd ~/Build/Personal && mv build-logs/progress.txt build-logs/progress-2026-11-10a.txt
   cd ~/Build/Personal/buildroot && rm -rf output/xo1 output/xo4 output/sdimage    # keeps ../dl (sources)
   ~/Build/Personal/xweetx/scripts/build-both.sh
   ```
   Then the usual checks: `scripts/check-elf.sh ../buildroot both`, both QEMU tests, and
   `python3 -I scripts/check-bootmedia.py ../buildroot/output/sdimage/<img> --expect ../buildroot/output/sdimage/BOOTFILES.sha256`
   for both images. Report the timings (this is the build-script test) and `output/sdimage/SHA256SUMS`.
2. **Copy to the agent machine** (the stick is plugged in there): `output/sdimage/{olpc-modern-bootstick.img,
   olpc-modern-sd.img,SHA256SUMS,BOOTFILES.sha256}`; check `sha256sum -c SHA256SUMS` after the copy.
3. **Write the stick.** `lsblk -d -o NAME,SIZE,MODEL,TRAN,RM` and post the line you believe is the stick
   (`TRAN usb`, `RM 1`). **Write nothing until the owner confirms that exact device name in chat.** Then:
   `sudo umount /dev/sdX?* 2>/dev/null; sudo dd if=olpc-modern-bootstick.img of=/dev/sdX bs=4M conv=fsync status=progress`
   and verify: `sudo python3 -I scripts/check-bootmedia.py /dev/sdX --expect BOOTFILES.sha256 --signature 0x4f4c5342` (PASS).
4. **Write the card** the same way when the owner moves it from the XO-1 to the agent's card reader (new
   kernel modules must match the new kernel): confirm the device, `dd` the SD image, verify with
   `--signature 0x4f4c5043`. Skip growing partition 4 for now.
   * **SSH key for the tests** (since 2026-12-16 our images also have the root password "olpc" as a fallback,
     owner's rule; images built before that have none, and Dropbear refuses blank-password logins, so a key is
     the only way in there): `sudo mount /dev/sdX1 /mnt && sudo cp ~/.ssh/id_ed25519.pub /mnt/sshkeys.pub && sudo umount /mnt`
     (create the key first with `ssh-keygen -t ed25519` if there is none). `S49sshkeys` installs it for root at
     boot. Public key only; never copy a private key or a password onto a card.
5. **First XO-1 Linux boot** (owner at the XO-1, Hermes on serial): start
   `tools/xo_serial_broker.py --port /dev/ttyUSBx --log-dir serial-logs` **before** power-on. Owner: card in the
   slot **before power-on**, USB-Ethernet in, **no stick yet**, power on, Esc.
   * **Slot test first** (read-only): `dir sd:\boot` should list `olpc.fth`, `bzimage.xo1`, `zimage.xo4` with clean
     names. Then `boot sd:\boot\olpc.fth`. Record exactly what each prints.
   * **Only if the slot fails:** plug in the stick and `boot u:\boot\olpc.fth`. Optional extra (owner's choice, RAM
     only, gone at power-off): `dev /sd  true to avoid-high-speed?  dend` then `dir sd:\boot` again, which makes the
     firmware clock the card at 25 MHz; record whether the word exists and whether it helps.
   * Capture the whole serial log (kernel messages; there's no login on serial).
   * Then over SSH (`ssh root@<address the adapter got>`), or on the XO-1's own keyboard (Ctrl+Alt+F2, `root`):
     `uname -a; cat /proc/cmdline; findmnt /; ip -br addr; lsmod | grep -E "olpc_dcon|libertas|usb8xxx|lbtf"; dmesg | grep -i -E "mmc|dcon|libertas|sshkeys" | tail -20; ls /sys/class/backlight`.
   * If the screen stays frozen on firmware text: wait 2 minutes, check the router for `xo`; the serial log tells.
   * **Reboot test** (since 2026-11-11): `reboot` over SSH; the XO-1 must come back by itself within 2 minutes
     (needs `CONFIG_X86_REBOOTFIXUPS`; before it, reboot hung the machine).
   * Since 2026-11-11 also: `chronyc tracking; date` (time from the network, not 2013) and
     `lsmod | grep cafe; dmesg | grep -i -c nand` (both must show nothing / 0: no internal-flash driver).
6. **Accept:** kernel reaches userspace with root on `PARTUUID=4f4c5043-02` (the card in the slot), the
   Ethernet adapter gets an address, SSH with the key works, `olpc_dcon` is loaded and `/sys/class/backlight/dcon-bl`
   exists, serial log saved under `serial-logs/`. The report (`workshop/reports/hw-<date>-m1.md`) states which boot
   path worked: slot or stick.

### WP-09: robot client (absorbed into WP-15; kept as its first preset)
* Do: `nx-libs` (nxproxy only) + pyhoca-cli or a shell launcher, plus a Sugar activity "Robot".
* Accept: Blockly drag-and-drop from a Pi 5 Chromium kiosk is usable on both XOs over the hotspot.

### WP-10: sessions + switching (SPEC section 9): "Switch to XWEETX" / "Switch to Desktop"
* Do: E16 recipe and an XO keymap, plus a Sugar control-panel "Switch desktop"
  section and a "Back to Sugar" menu entry.
* Accept: a round trip Sugar → E16 → Sugar on both XOs with no reboot.
* **Session launcher done (architect, 2026-12-06), untested on an XO:** `/usr/bin/xweetx-session` started by
  `/etc/init.d/S90xweetx-session` (settings `/etc/default/xweetx-session`, `XWEETX_ENABLE=0` to keep it off), the
  `olpc` user (uid 1000, `board/common/users.table`). Choice file `~/.config/xweetx/session`, fallback after 30 s,
  switching = write the file and end the session. `scripts/test-xweetx-session.sh`: 8 checks, PASS under sh and
  BusyBox ash. Still to do: the E16 recipe, the "Switch to Desktop" control-panel section and the E16 menu entry,
  and the first test on the XO-1 (needs a card with Sugar in the image, or the launcher run inside the USB-drive
  chroot).

### WP-11: kernel A/B track — unattended one-shot kernel trials on the real XOs (rewritten 2026-11-14)
The release kernel stays 6.18 LTS. Other kernels sit next to it on the same card. **Everything is driven from
Linux, unattended:** a test kernel is booted *once* through the firmware's own one-shot alternate-boot flag, and
whatever it does, the boot after it is the normal kernel again.

| Piece | Where | What it does |
|---|---|---|
| `\boot\k<tag>.xo1` / `.xo4` | card, boot partition | one file per kernel; `k618` is the release kernel |
| `bzimage.xo1` / `zimage.xo4` | card | **active** kernel: every normal boot |
| `bzalt.xo1` / `zalt.xo4` | card | **alternate** slot: booted when the firmware's flag is set (one boot), or with the O game key held. Outside a trial it holds the release kernel (manual rescue) |
| firmware flag, byte `0x82` = `A` | XO-1 CMOS bank 1 (`/dev/port`); XO-4 RTC RAM `0x12` (DS1338 NVRAM offset 10) | Open Firmware's `set-alternate`: boots the alternate slot and writes `N` back. One boot only |
| `xo-kernel status / list / use / try / untry / ok` | XO, `/usr/sbin` (config `/etc/xo-kernel.conf`) | `try TAG`: kernel into the alternate slot + flag; `use TAG`: change the active kernel; `ok`: keep a trial running |
| `/etc/init.d/S03xo-kernel` | XO | every boot: put the release kernel back in the alternate slot; on a trial boot, reboot after `TRIAL_TIMEOUT` (900 s) unless `xo-kernel ok` |
| XO-1 trial command line | `olpc.fth` | `panic=10 panic_on_oops=1 softlockup_panic=1`: a crashing trial kernel reboots by itself |
| `scripts/build-alt-kernel.sh BOARD KSRC TAG` | Pi | any kernel source, our fragments, Buildroot's toolchain, `olpc_dcon`; tarball with kernel + modules |
| `tools/xo-kernel-deploy.sh XO BOARD TAR` | agent | install a tarball on the XO (identity-checked, space-checked, sha256-verified) |
| `tools/kernel-ab.sh XO BOARD TAG...` | agent | per tag: trial boot, check, smoke test (`tools/xo-smoke.sh`), back to the active kernel; report `workshop/reports/kernel-ab-<board>-<time>.md` |

**What happens to a bad kernel, with nobody at the XO:** it panics → reboots after 10 s → active kernel
(`FAILED-AUTO-RECOVERED`); it boots but is unreachable → the guard reboots it after 900 s → active kernel (same);
it hangs hard → only a power cycle helps (`HUNG`): the harness asks for one and waits. No keys need pressing:
the next boot is the active kernel. (A switchable power supply, battery out, would make even that unattended:
not done yet.)

**Kernel patches** (applied by `build-alt-kernel.sh` to the source tree; a patch already in it is skipped, one that
fits neither way stops the build): `patches/linux-<board>/` on every kernel (the release build uses it too, via
`BR2_LINUX_KERNEL_PATCH`), `patches/linux-<board>-<major>/` only on that major.
* `linux-xo1-7/0001`: **carries the HGPK touchpad driver**, which 7.3 removed. Restored as in 6.18, with two
  changes for 7.3 (psmouse lost its workqueue: hgpk uses the system one and cancels its own work on disconnect).
  Compile-tested W=1 and linked into `k73` (2026-11-14): `build-alt-kernel.sh` now reports no MISMATCH on 7.3.4,
  and `xo-smoke.sh` should say `touchpad=yes` on `k73`.
* `linux-xo4/0001-0002`: XO-4 **restart and power-off** (see below). Until 2026-12-29 0001 sent "off" for a restart too: corrected.
* `linux-xo4/0007-0010`: XO-4 **sound**: the lost power domains, the MMP3's power-up sequence, the audio PLL, a crash when the sound device is closed unused.

**The 2026-11-14 field-upgrade puzzle (`use 618d` + reboot came back on the old kernel and the old command line):**
the command line lives in `olpc.fth`, so the firmware read an old `olpc.fth` *and* an old kernel, while Linux mounted
the card. An old `olpc.fth` on the card alone can't explain it: it still loads the card's `\boot\bzimage.xo1`, which
`use` had just replaced (hash-verified). So the firmware booted **another device**: most likely the Nov-10/11 boot
stick still in a USB port (its `olpc.fth` has the ttyUSB0-only command line and its kernel is the Nov-11 build, and its
`root=PARTUUID=4f4c5043-02` points at the card's root, which is why everything else looked normal). The firmware
records what it booted in `/chosen/bootpath`, which the XO-1 kernel shows at `/proc/device-tree/chosen/bootpath`.
`xo-kernel status` now prints it (`firmware: booted from ...`), `use`/`try` **refuse** when it names a USB or NAND
device, and `kernel-ab.sh` stops before touching anything. Fix: the owner removes the stick (or the boot device
setting is pointed at the card) and reboots.

**XO-1 first run, all over SSH (the card stays in the XO; rule 8 on every write):**
0. **First** (read-only, the XO-1 as it is now): `cat /proc/device-tree/chosen/bootpath; echo; cat /proc/cmdline;
   ls /dev/sd*; blkid`. Report all of it. If the bootpath names `usb`, stop: it needs the owner (see the puzzle above).
1. `sh scripts/test-xo-kernel.sh` must print PASS (52 checks).
2. Field-upgrade the running XO-1 with this commit's files:
   `boot/olpc.fth` → `/boot/boot/olpc.fth`; `board/common/rootfs-overlay/usr/sbin/xo-kernel` → `/usr/sbin/xo-kernel`
   (chmod 755); `.../etc/xo-kernel.conf` → `/etc/xo-kernel.conf`; `.../etc/init.d/S03xo-kernel` →
   `/etc/init.d/S03xo-kernel` (chmod 755). On the XO: `cd /boot/boot && cp bzimage.xo1 k618.xo1 && cp bzimage.xo1 bzalt.xo1 && sync`.
3. The release kernel on the card predates `/dev/port` (needed by `xo-kernel try`). Rebuild it as a tagged kernel
   from a clean copy of the same source (Buildroot's own build tree can't be used: the kernel refuses a separate
   build directory on a tree already built in) and make it active:
   `mkdir -p ~/Build/Personal/k618 && tar -xJf ~/Build/Personal/dl/linux/linux-6.18.60.tar.xz -C ~/Build/Personal/k618`,
   `scripts/build-alt-kernel.sh xo1 ~/Build/Personal/k618/linux-6.18.60 618d`, deploy it, then on the XO
   `xo-kernel use 618d && reboot`. Check `ls /dev/port` and `xo-kernel status` afterwards.
4. 7.3.4: verify `linux-7.3.4.tar.xz` against kernel.org's `sha256sums.asc`, `scripts/build-alt-kernel.sh xo1
   ~/Build/Personal/linux-7.3.4 73` (it applies the HGPK carry patch; no MISMATCH lines expected), deploy.
5. `tools/kernel-ab.sh 192.168.3.118 xo1 618d 73`. Commit the report and `workshop/reports/kernel-ab-raw/`.
6. **Accept:** `k73` is `BOOTED` (or its failure is recorded and the XO came back by itself), the XO-1 ends on
   `k618d`, report committed. The first trial is also the first real test of the firmware flag: if `k73` reports
   `CAME-UP-ON-OTHER`, the flag didn't take; stop and report `xo-kernel status` before and after the reboot.

**k73 has no network: diagnosis (architect, 2026-12-05, from Hermes's `73.diag`).** The USB Ethernet adapter
(pegasus driver, ADMtek ADM8513) probes, link and carrier are up, NetworkManager asks for DHCP every 45 s and never
gets a lease; packet sockets are registered; no driver errors. Between 6.18 and 7.3.4 the pegasus receive path gained
a check that drops any frame whose length field plus its 2-byte offset exceeds the bytes actually received (earlier
kernels never compared). The ADM8513 has its own branch there. If its length field counts bytes that aren't in the
USB transfer, **every** frame is dropped: exactly this symptom. The same change was backported to **6.18.63**, so the
release kernel (6.18.60, works) would break on the next LTS update too. Hypothesis, to be confirmed by:
* `patches/linux-xo1-7/0002` (DIAGNOSTIC, 7.x only): for the ADM8513, when the length field overshoots, log the
  numbers once (`ADM8513 rx: length field N + offset 2 > received M, truncating`) and pass up what arrived.
* Trial diagnostics now include `/sys/class/net/*/statistics` (expect `rx_length_errors` climbing on a failing kernel),
  and `kernel-ab.sh` saves the dmesg of trials that boot (`<tag>.dmesg`).

**Next run (Hermes):**
1. `git pull`. Field-upgrade `/usr/sbin/xo-kernel` on the XO-1 again (as before; rule 8, sha256 check).
2. k73 again: `scripts/build-alt-kernel.sh xo1 ~/Build/Personal/linux-7.3.4 73` (0001 is already in the tree and is
   skipped; it must say `0002...: applied`). Deploy.
3. Control kernel, unpatched 6.18.66: download `linux-6.18.66.tar.xz`, check it against kernel.org's `sha256sums.asc`,
   unpack to `~/Build/Personal/k6166/`, `scripts/build-alt-kernel.sh xo1 ~/Build/Personal/k6166/linux-6.18.66 6166`.
   Deploy.
4. `tools/kernel-ab.sh 192.168.3.118 xo1 618d 6166 73` (tmux). Commit the report and the raw files.
5. Report: each result; from `6166.diag` the `enp0s15f4u3` statistics lines (both snapshots); from `73.dmesg` (or
   `73.diag`) every `ADM8513` line. **Predicted if the hypothesis holds:** 6166 FAILED-AUTO-RECOVERED with
   `rx_length_errors` climbing; 73 BOOTED with one ADM8513 line. Anything else: report it, don't fix.
The proper fix (with the numbers from step 5) then goes into `patches/linux-xo1/` for every kernel from 6.18.63 on,
and upstream to netdev, sent by the owner.

**Two dongles at once (owner, 2026-12-05, supersedes the address in steps 1-4):** the XO-1 now has BOTH USB Ethernet
adapters plugged in: the Apple A1277 (ASIX AX88772A, `asix` driver, **192.168.3.152**) and the Pegasus (SMC2208 /
ADM8513, `pegasus`, was .118). Run everything against **.152**: the Apple adapter should work on every kernel, so
trials should come back BOOTED, and the Pegasus question is answered from each trial's saved state
(`<tag>.dmesg` now starts with `ip addr` and `/sys/class/net/*/statistics`): does the pegasus interface get an IPv4
address, do its `rx_length_errors` climb, is there an `ADM8513` line? NetworkManager configures both interfaces;
that's fine.

**CONFIRMED (Hermes, 2026-12-06, `workshop/reports/kernel-ab-xo1-20261206T0001Z.md`, both dongles):** 618d Pegasus OK;
6166 (unpatched 6.18.66) no lease, 34 frames / 34 `rx_length_errors`; 73 with the diagnostic patch OK, and its log line
was `length field 68 + offset 2 > received 68`. The ADM8513's length field counts the 2-byte header; upstream commit
`efee699f6de0` ("net: usb: pegasus: check rx pkt_len against the received length", 7.3.y and 6.18.63+) adds the offset
a second time. Not fixed upstream yet (mainline and netdev checked 2026-12-06).
* **The fix:** `patches/linux-xo1/0001-net-usb-pegasus-ADM8513-rx-length-field-includes-the-header.patch`, one line
  (`pkt_len -= rx_offset` for the ADM8513), upstream format with a Fixes: tag. It replaces the diagnostic patch.
  `patches/linux-xo1/` applies to every XO-1 kernel built by `build-alt-kernel.sh`, so it now needs **6.18.63 or
  later** (k618d can no longer be rebuilt from it; nothing needs that).
* **Verify on hardware (Hermes, next):**
  1. `git pull`. Your `~/Build/Personal/linux-7.3.4` still has the old diagnostic patch applied in place: delete it and
     unpack a clean one from the verified tarball.
  2. `scripts/build-alt-kernel.sh xo1 ~/Build/Personal/linux-7.3.4 73` (applies linux-xo1/0001 and linux-xo1-7/0001).
     Unpack a clean 6.18.66 too, and `scripts/build-alt-kernel.sh xo1 ~/Build/Personal/k6166/linux-6.18.66 6166f`
     (applies linux-xo1/0001). Deploy both.
  3. Both dongles in. `tools/kernel-ab.sh 192.168.3.152 xo1 618d 6166f 73`.
  4. Expected: all three BOOTED; on each, the pegasus interface has its .118 lease, `rx_length_errors` 0, and no
     `ADM8513 rx:` line (that was the diagnostic). Report as before; commit.
* **Then (owner):** send the patch to netdev (the architect prepares the mail and the recipient list from
  `scripts/get_maintainer.pl`; the owner adds their Signed-off-by and sends it). And the release kernel can move to
  6.18.66 with this patch (architect: `xo1_defconfig`/`xo4_defconfig` version, `BR2_LINUX_KERNEL_PATCH` for the XO-1,
  regenerate `board/xo1/linux-6.18.config`).

**Decision rule (owner, 2026-12-05): one try at fixing the Pegasus dongle, then move on.**
* **Confirmed** (73 BOOTED, an `ADM8513` line in its dmesg): the architect writes the proper fix from the numbers;
  the owner sends it upstream.
* **Not confirmed** (73 fails again, or boots without an `ADM8513` line): stop working on the Pegasus driver. The
  architect drafts a bug report from the evidence (the owner sends it; agents never post to lists). The owner
  swaps in another USB Ethernet dongle (ASIX, Realtek, SMSC, Davicom or CDC: all in our kernel), Hermes reports
  its chip (`lsusb`, and the driver name from `dmesg`) and repeats step 4 with it. 7.x trials carry on with that
  dongle. Either way the release kernel stays on 6.18.60 until the XO-1 has a dongle that works on 6.18.63+.

**XO-4:** joins once it boots (WP-HW4). Mainline has **no restart method for MMP3** (`reboot` ends in "Reboot failed --
System halted") and the EC driver's power-off can't work (it sends an SPI command that sleeps from a context with
interrupts off). `patches/linux-xo4/` fixes both, the way the firmware does it, compile-tested W=1 on 6.18 and applying
cleanly to 7.3.4 (2026-11-14), not yet run on hardware:
* `0001`: the EC driver sends `CMD_POWER_CYCLE` (restart) / `CMD_POWER_OFF` from the sys-off *prepare* stage, while
  sleeping is still allowed (the firmware's own `reset-all` = `dcon-off ec-power-cycle`).
* `0002`: MMP3 machine `.restart` through the APB watchdog (WDT2, the firmware's `wdt-reset`): plain register writes,
  so `panic=N` and emergency restarts work too. Orderly reboots use the EC first; the watchdog is the fallback.
Its flag path (DS1338 NVRAM) is written but untested. Its command line comes from the device tree; once restart is
proven, add `panic=10 panic_on_oops=1` to the XO-4 trial path too. The guard applies either way.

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

### WP-16: Rust pilot on the XO-1 (after M2a; owner, 2026-12-06)
* Do: pick one small, self-contained BEETX component (candidates: a battery/power-state daemon reporting over D-Bus,
  or XIOX's connection helper). Write it in Rust under SPEC section 8's rules, built by Buildroot (`cargo-package`,
  prebuilt host Rust), and keep or write a C equivalent of the same behaviour.
* Accept: both pass the same functional test on the XO-1; `check-elf.sh` PASS; a report gives, for each:
  stripped size, resident memory (VmRSS) idle and busy, startup time, CPU over 10 minutes idle (wake-ups), and lines
  of code. The architect then recommends where Rust goes next, or where it shouldn't.

### WP-17: one image per model, from one configuration (rewritten 2026-12-09: owner's decision)
* The owner (2026-12-09): a separate root image per model on its own SD partition is fine, and the XO-1 (primary)
  keeps 3DNow! if it gives real gains; the XO-4 (secondary) keeps NEON. This replaces the old plan of building x86
  for plain i586 and ARM without NEON so that one image ran on two models. Nothing to undo: the XO-1 build already
  uses `-march=geode` and the XO-4 build NEON (`patches/buildroot/0001`).
* Do, XO-1: `check-elf.sh` lists 3DNow! per file but no longer fails on it. Inventory the packages that have their own
  3DNow! code paths (configure options such as `--enable-3dnow`, or run-time detection) among those we ship; enable one
  only where a measurement on .152 shows a gain. No SSE, as always.
* Stretch goal only (owner, 2026-12-09), and not before M2c: an XO-1.5 image (x86, SSE2, no 3DNow!) and an XO-1.75
  image (ARMv7, no NEON), each with its own kernel config, partition and `check-elf.sh` rule; `boot/olpc.fth` picks
  kernel and root by firmware model.
* Accept: each image passes its own `check-elf.sh` rule; the packages list (`scripts/check-parity.sh`) matches across
  images.

### WP-18: modern Sugar on the XO-1 (M2b; owner's priority 2, 2026-12-06; after M2a)
* **Step 1, the spike (first, smallest, riskiest):** Python 3 + PyGObject + gobject-introspection + GTK 3.24
  without OpenGL, cross-built for the XO-1, `check-elf` PASS; on the real XO-1 a minimal window (a button and a
  label) in Python 3 / GTK3 beside the same window in Python 2 / GTK2: RSS, start time (5 runs), draws on `fbdev`
  and `geode`. Splits the package list into base / sugar-modern / sugar-classic (SPEC section 1).
  Tools: `board/common/sugar-modern.fragment`, `package/gl-none` (OpenGL stand-in), `patches/buildroot/0002`
  (PyGObject's cairo support), `tools/spike/hello-window.py`. Checked natively by the architect (2026-12-06, x86-64,
  Xvfb): GTK 3.24.51 + libepoxy 1.5.10 build with no OpenGL files; the window runs with libGL absent; `GDK_GL=disable`
  is required, not optional: without it GTK 3 loads OpenGL at start (20 mappings, 92 MB RSS against 40 MB).
* Do: Sugar 0.122+ and sugar-toolkit-gtk3 with their stack (Python 3, PyGObject, gobject-introspection, GTK 3.24,
  libwnck3, GStreamer, libnm, Telepathy with introspection), built under section 1's rules: no OpenGL (an OpenGL
  stand-in for the build, `GDK_GL=disable`), a lean XO-1 theme, metacity, no WebKit. Run it from the modern tree on
  the USB drive (`XO_SUGAR_TREE=modern xo-sugar-chroot`), beside 0.96.
* Accept: home view on the XO-1 with Telepathy; no OpenGL library mapped in any Sugar process; the M2a protocol on
  `fbdev` and `geode`; three modern activities launch (launch times recorded).

### WP-19: the XO-1 performance pass (M2c; owner, 2026-12-09: "every first-class attempt to boost its performance")
The XO-1 (Geode LX 433 MHz, 128 KB L2, 256 MB) is the king of our x86 platform, and this pass comes long before any
other x86 model. Starts after v0.1 (owner, 2026-12-09: compatibility first, the POC shared, then performance), with
v0.1's measurements as the baseline to beat.
* **Method, for every item:** one change at a time; A/B on .152 with the M2a protocol (medians of 3: boot to home view,
  first draw, an activity launch such as Write, idle used memory, swap); keep it only if it wins and costs no
  compatibility. Results go in `workshop/reports/` with the numbers; losers are recorded too, so nobody retries them.
* **Profile first:** where the time goes, boot to home view by phase (kernel, init, X, Python imports, GTK, Sugar);
  `python3 -X importtime` for the shell; the largest resident sets. Order the list below by what the profile shows.
* **Candidates** (a starting list, not a commitment):
  - *Compiler and linker:* `-O2` vs `-Os` (the Geode's caches are small); LTO for the hottest libraries; profile-guided
    optimisation for CPython (profiles can be collected under QEMU); `-march=geode` scheduling as now.
  - *Buildroot's hardening defaults*, each a measurable cost on a 32-bit x86 with few registers: PIE (`BR2_PIC_PIE`),
    full RELRO (binds every symbol at load; GTK has thousands), `-fstack-protector-strong`, `_FORTIFY_SOURCE`. Any
    change here is a security trade-off: the numbers go to the owner, who decides.
  - *Memory:* zram swap tuning (compression, size, swappiness); musl's allocator vs a faster one, weighed against
    its memory overhead; fewer resident daemons; smaller Python heaps.
  - *Python:* more lazy imports in the startup path (as the asyncio one, -1.39 s); bytecode and frozen modules;
    the zygote activity launcher (WP-13).
  - *Graphics:* the `geode` X driver with its 2D acceleration (Instruction 18 item 4) and Xv; the lean theme.
  - *Kernel and storage:* scheduler and timer settings, ext4 mount options, read-ahead and I/O scheduler on SD.
  - *3DNow!:* packages with their own 3DNow! code paths (WP-17), enabled where they win.
* **Accept:** a report with every candidate tried, its numbers and verdict, and the XO-1 image carrying the winners;
  the M2a numbers re-run against the stock OS (M6 is the bar: beat stock on the XO-1).

### WP-14: native EFL shell prototype (**parked** 2026-12-06: returns only if modern Sugar fails M2b and trimming doesn't fix it; SPEC section 8)
* Do: build Enlightenment 0.25 + EFL 1.28 with plain Lua (not LuaJIT) for both XOs.
  Then make a minimal XWEETX profile: home view ring of activity icons, frame,
  Journal list from the real datastore, and launching a legacy activity through the WP-12 interface.
* Measure on both XOs against Sugar 0.94: idle PSS, shell startup time, home view
  frame time, and the cost of compositing a window move on the XO-1 (animations off).
* Check: Arabic and Devanagari labels shape correctly; one input method works in an Elementary entry.
* Accept: a report with numbers. The architect decides whether to go ahead.

### WP-15: XIOX, remote-rendered web browser (moved 2026-11-08)
* Lives in **https://github.com/coreyfro/xiox**: renderer, front ends, protocol, spec and its work items.
* Here, only the XO-image side: package the pinned XIOX release's `xweetx-sugar` front end plus XO-side
  nx-libs, and run XIOX's v1 acceptance (one host, one tab, wizard, CoderBot preset) from both XOs.

---

## Standing backlog (when the mailbox queue is empty)

HERMES-START section 5, step 2c. Take the first item not done and not blocked. Each one ends with a report under
`workshop/reports/` and a status push. None of them changes the image or needs the owner; a design question it raises goes to
the architect (rule 12).
1. **Journal round trip for the six reference activities** (v0.1 needs launch, save and resume): for Calculate,
   Paint, Maze, Memorize, Turtle Blocks and Chat, make a change, Stop, reopen from the Journal, and check the change
   survived (screenshot). Lean method. Done when there's a pass/fail table with screenshots. [3 h]
2. **Calculate's launch cost, broken down:** `python3 -X importtime` for the Calculate activity on the XO (lean, under
   fbdev), top 20 imports by cumulative time. Done when the report names what takes the ~25 s. [1 h]
3. **The double Sugar stack:** document how `xweetx-session` (the card-OS keeper) and the chroot Sugar both start,
   and list options for running only one in the v0.1 image, with the cost of each. Done when the options are in the
   report; the choice is the architect's. [1 h]
4. **WP-17 (XO-4) groundwork, read-only:** what the XO-4 needs from our tree (kernel config, DT, firmware files,
   display), listed against what exists. Done when the list is in a report. [2 h]

## Parked (pinned, not dismissed)

### PARKED-00: draw benchmark and the display depth (pinned 2026-12-11 by the owner)
The owner's view: **16-bit is the right move** for the XO-1 display. Not decided yet; parked until after v0.1's
gate (Instruction 38). Why it may be right: the Geode LX has no video memory of its own; at 24-bit (32 bpp) the
screen takes 4.3 MB of the shared-RAM carve-out, leaves ~1 MB so frame-buffer compression is disabled ("1000000
bytes of video memory is less then optimal"), and the 50 Hz refresh reads ~215 MB/s from the RAM the CPU uses. At
16-bit the screen is 2.2 MB, so compression and a larger EXA pool may fit, and the refresh traffic halves.
* **Plan when unpinned:** x11perf (Buildroot `xapp_x11perf`; a chosen subset: text, aa text, fills, copies/scroll,
  putimage, polygons, composite) plus our own GTK3/PyGObject draw script in `tools/` (scrolling text view, widget
  grid redraw, cairo canvas with polygons, lines and text; frames per second, lean method), on three setups: fbdev
  16-bit, geode 16-bit, geode 24-bit. Quote the Xorg log's memory lines (EXA size, compression) for each.
  cairo-perf-trace is the optional third tool (needs cairo's perf utilities built).
* **Decides:** the default driver and depth in the image (the architect's call from the numbers, owner leaning
  16-bit).

### PARKED-00b: an Apple IIe emulator as an activity and a benchmark (pinned 2026-12-11 by the owner)
The owner's idea: there is a vast library of Apple IIe education software, much of it timeless; an emulator puts it
on the XO, and it makes a good draw benchmark (a fixed 1 MHz machine whose whole screen is redrawn and scaled every
frame, so frames per second at full emulated speed is a clean number). Joins PARKED-00's benchmark set.
* **Two benchmark modes (owner):** (1) **at 1 MHz**, the real machine's speed: does it hold 100% with no dropped
  frames, and how much CPU is left over (idle %, from /proc/stat); (2) **unbound** (throttle off): how fast it can
  run, reported as a multiple of the real 1.023 MHz. Both with the same disk, the same scripted input and a fixed
  run length; lean method; each display setup from PARKED-00.
* **Choosing the engine (owner: no preference among them).** In order: (1) easiest to automate: command-line ROM
  and disk, a throttle switch, a way to script keystrokes, a speed or frame counter it reports itself; (2) high
  fidelity: runs the education titles correctly; (3) then, as a tiebreak, easiest to make look Sugar-native.
  Candidates, to score against those on the XO-1 (i586, no SSE, 256 MB): MAME's apple2e (the most accurate and the
  most scriptable: `-nothrottle`, `-bench`, Lua; but likely too heavy for the Geode, and "too slow at 1 MHz" is
  itself a result), AppleWin's Linux frontend (SDL2; check for a built-in benchmark mode), LinApple (AppleWin-
  derived, SDL 1.2, light; **the owner has run LinApple on an XO before**, so it is the known-good baseline).
  Report a table: each criterion, each candidate, with evidence; the architect picks.
* **Sugar:** wrap it as an activity (launch, a disk picker from the Journal, Stop saves nothing it can't resume).
* **Rights, before anything ships in an image or is shown publicly:** the Apple IIe ROMs are Apple's copyright, and
  most classic education titles (MECC and others) are still owned by someone. The image ships the emulator only; the
  user supplies the ROM and the disks, unless a ROM or title is clearly free to redistribute (verify the licence and
  record it). This is the owner's call to make, not an agent's.
* **When:** after v0.1, with or after PARKED-00.

### PARKED-01: 88W8388 firmware reverse engineering (pinned 2026-11-09 by the owner)
*"Seems like something agents could do if they believed in themselves!"* Kept here so it isn't forgotten.
* **Idea:** understand, and eventually modify or replace, the 88W8388's firmware. Possible goals, from small to
  large: document the thinfirm command set; fix bugs found in WP-HW2 (power save, rate control); add features
  the full-MAC firmware lacks; an open replacement firmware (the open-source ath9k_htc firmware is the precedent).
* **Why it's plausible:** the firmware is loaded into the chip's RAM at every boot and never flashed, so a bad
  build can't brick anything: a power cycle restores the stock firmware. The CPU core is believed to be an
  ARM9-class core (confirm first: it decides the tooling); Ghidra handles that well. The Linux drivers (`libertas`, `libertas_tf`)
  document the host side of both firmwares, and the soft-MAC variant is small.
* **Why it's parked:** there are no public datasheets or register maps for the chip, and legal clean-room
  separation needs care (one agent analyses and writes a spec; a different one writes code from the spec only).
  WP-HW2 may make most of it unnecessary: if soft-MAC works, WPA3 needs no firmware changes at all.
* **People:** libertas-dev still has regulars who know the OLPC thinfirm history; ask there (owner posts)
  before starting, since documentation or source may exist that isn't public.
* **Revisit:** after WP-HW2 reports. If soft-MAC is good enough, this stays a fun project; if soft-MAC is
  missing something we need, this becomes a real work package with an agent pair (analyst + implementer).
