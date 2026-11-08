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

### WP-08: Wi-Fi bake-off + Pi 5 hotspot
* Do: wpa_supplicant vs iwd as NetworkManager backends, on both XOs, against a
  Pi 5 hotspot (2.4 GHz channel 6, WPA2-CCMP, PMF off).
* Accept: a table per XO and backend: connect time, RSS, 30-minute stability with
  `ping` (loss %, max latency), and reconnect after an AP reboot.

### WP-09: robot client (absorbed into WP-15; kept as its first preset)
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

### WP-15: xiox ("zee-ox", from kiosk): remote-rendered web browser; absorbs WP-09
* **Idea (owner, 2026-11-07):** the browser frame (tabs, URL bar, bookmarks, host list) runs locally on the XO;
  only page rendering runs on a remote host, over legacy NX (nx-libs) inside SSH. Several render
  hosts can be saved as local bookmarks.
* **Host side:** `xweetx-render` launcher (starts nxagent in rootless mode plus Chromium with no browser UI,
  DevTools protocol on localhost only) and an install script (detects apt/dnf/pacman; installs nx-libs and
  Chromium; creates a dedicated renderer account).
* **Setup wizard on the XO:** host + admin user + one-time password → generate a key → log in once with
  the password (never stored) → run the install script → install the XO key with a
  forced command: `restrict,port-forwarding,command="xweetx-render"`, so the key can't open a shell.
* **Local frame:** the DevTools protocol over the SSH tunnel drives navigation, tabs, titles and loading
  state. Downloads can be saved to the Journal over the same tunnel.
* **Presets:** CoderBot (the robot's Pi, CoderBot UI, kiosk on) is the first one.
* **Transport modes (SPEC section 11):** *secure* = NX over SSH (chacha20-poly1305, forced-command key);
  *xoom mode!* (open) = nxproxy → nxagent directly over TCP with the NX session cookie, no SSH.
  **Per-host choice by the user; default secure, except the CoderBot preset (default xoom mode).**
  Xoom mode shows a plain-language "not private" warning with a per-bookmark "Default to xoom mode"
  checkbox (pre-ticked for CoderBot) and an on-screen marker, and runs as an
  unprivileged account with no sudo on the host.
* **Downloads (owner idea + architect adjustments, 2026-11-07):**
  * The DevTools protocol reports each download as it starts (`Browser.downloadWillBegin`: URL, filename).
    xiox cancels Chromium's remote save and offers **Remote / Local**.
  * **Local, direct:** fetch that site's cookies from Chromium over the DevTools protocol
    (`Network.getCookies` for the URL; never parse Chromium's encrypted cookie database). Write them
    to a cookies.txt file in RAM (tmpfs), run curl with the same User-Agent and Referer, then delete the file.
    **Never keep a full cookie jar on the XO** (a lost XO would carry every logged-in session).
  * **Local, relayed:** the host downloads, then streams to the XO over the SSH tunnel. This is the
    automatic fallback when the XO has no internet (Pi hotspot) or direct fails (IP-bound logins, signed URLs).
  * **Remote:** Chromium saves on the render host.
  * **Scope:** ordinary file downloads only, the ones the page itself offers. No video ripping or
    stream-grabbing tools are part of the OS (owner decision, 2026-11-07).
  * **Destinations:** the Journal in XWEETX (with source URL and title as metadata), `~/Downloads` on the desktop.
* **Render-host tuning (less work for the XO; architect, 2026-11-08).** Goal: fewer screen changes, fewer
  bytes per change, cheaper decode on the XO.
  1. *Stop needless changes:* DevTools `Emulation.setEmulatedMedia` prefers-reduced-motion=reduce; inject
     `*{animation:none!important;transition:none!important;scroll-behavior:auto!important}` via
     `Page.addScriptToEvaluateOnNewDocument`; `--disable-smooth-scrolling` + page-sized scroll jumps from xiox;
     `--autoplay-policy=user-gesture-required`; GTK cursor blink off in the renderer account; ad/tracker blocking.
  2. *Match the XO's pixel format:* nxagent `-depth 16`; Chromium window exactly the area under the xiox
     toolbar, scale factor 1; `--disable-gpu`.
  3. *Cheap-to-compress pixels:* fontconfig grayscale antialiasing, no subpixel (rgba=none) in the renderer
     account; grayscale rendering (`Emulation.setEmulatedVisionDeficiency: achromatopsia`) when the XO's DCON
     is in mono/sunlight mode; a "Reader view" button (DOM Distiller).
  4. *Shape updates:* nxagent deferred updates; NX image cache sized per board (generous on XO-4, modest on XO-1);
     XO-side nx-libs built against libjpeg-turbo (MMX on the Geode, NEON on the XO-4).
  5. *Measure:* a fixed page set (text article, image gallery, CoderBot Blockly UI), each knob on/off;
     record link bytes per second and XO CPU %. Expected order: motion-off > grayscale fonts/mode >
     16-bit/exact-size > batching.
* **Renderer distribution (owner idea + architect plan, 2026-11-08):** pre-built renderer packages per host
  platform, installed by the setup wizard; git build as a fallback. Target matrix and rules: `renderer/PLATFORMS.md`.
  * Our code is architecture-independent, so it ships as one package per format, depending on the distro's
    Chromium and nxagent. We compile only nx-libs, and only where a distro lacks it.
  * macOS / Windows / NAS: an OCI container image (amd64 + arm64). NX needs X11, so there is no native macOS path in v1.
  * Wizard order: distro package -> Snap (Ubuntu, later) -> container -> git fallback with a static musl nxagent.
    No Flatpak; Chromium is never built or linked statically. Signed releases; the XO pins renderer checksums;
    a protocol-version check.
  * **Decided (owner, 2026-11-08): a separate repository for the renderer AND the front ends**, so xiox can
    branch out beyond XWEETX. Proposed name `coreyfro/xiox` (the owner creates it on GitHub). Layout: renderer/
    (launcher, install, packaging, static nxagent), frontends/ (xweetx-sugar first; xweetx-efl and linux-gtk later),
    protocol/ (versioned), PLATFORMS.md, docs/SPEC.md. GitHub Releases + ghcr.io; CI architecture matrix (Pi 5 for ARM).
    xweetx keeps a pointer and pins an xiox release (version + checksums) in each image.
* **v1 accept:** one host, one tab, wizard and CoderBot preset working from the XO-4 and the XO-1 to a Pi 5 or
  a Linux test host. Then multiple tabs, multiple hosts, Journal downloads.
* **Start with:** the host-side launcher and install script, testable in a container against a local test host.
