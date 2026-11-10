# OLPC Modern: architecture spec (v0.1, 2026-11-06)

Owner/architect: Claude. Build agent: Hermes (local Qwen). Hardware owner: the user.
This document records decisions. Anything marked **OPEN** still needs a decision or data.

## 1. Goals, in priority order

1. **Performance first, modernity second.** The system must feel faster than
   stock OLPC 13.2 on the same machine. The recon v2 benchmarks are the baseline.
2. **Identical software on the XO-1 and the XO-4**, except where the hardware
   forces a difference (enforced by `scripts/check-parity.sh`).
3. **One SD card boots both machines** and leaves the internal OS untouched.
4. **Sugar is the primary interface.** E16 is an optional second desktop.
5. **Outdoor robot client:** a sunlight-readable thin client for Raspberry Pi 5
   CoderBot robots over Wi-Fi.

## 2. Hardware summary

| | XO-1 | XO-4 Touch |
|---|---|---|
| CPU | AMD Geode LX 433 MHz, i586-class, MMX/3DNow!, **no SSE** | Marvell MMP3, 2x PJ4B ~1.2 GHz, ARMv7, NEON |
| RAM | 256 MB | 2 GB (0x7f800000 usable) |
| Wi-Fi | Marvell 88W8388, USB, libertas, 2.4 GHz b/g | Marvell SD8787, SDIO, mwifiex, 2.4/5 GHz n |
| Display | 1200x900 DCON, reflective mono mode | same + zForce IR touchscreen |
| Firmware | Open Firmware Q2xxx | Open Firmware Q7C07 |
| Security | unlocked (persistent devkey firmware) | unlocked |

## 3. Decisions

| Area | Decision | Why / status |
|---|---|---|
| Build system | **Buildroot 2026.02.3** (a regular release, **not** LTS; out of support) + this BR2_EXTERNAL tree; the first release rebases onto **2027.02 LTS** (supported 3 years) | No binary distro supports a no-SSE Geode (Alpine needs SSE2). Builds are deterministic and the logs are easy for an agent to read. |
| libc | **musl** | RAM. Re-check the Python/GTK speed impact at M6 using the benchmarks. |
| Init / devices | **BusyBox init + eudev** | Not mdev: NetworkManager and UPower need udev. |
| Kernel | **6.18 LTS (6.18.60)**; XO-1 built from allnoconfig + fragments (10 MB resident vs 23.6 MB from i386_defconfig); in production, **7.x tracked** in CI (WP-11) | See section 6. |
| XO-4 boot | zImage **with appended DTB**, bootargs in the DTB, no initrd | The firmware's own device tree uses vendor bindings that mainline won't bind. |
| XO-1 boot | bzImage, bootargs from `olpc.fth`, no initrd; started by hand with `ok boot sd:\boot\olpc.fth` (fallback: a USB boot stick, `ok boot u:\boot\olpc.fth`, root still from the SD card) | Mainline supports the XO-1 directly. Open Firmware opens only 8.3 file names and miscounts FAT clusters near the FAT16/32 boundary (M0, 2026-11-10; confirmed in its source). Whether the corrected card boots from the slot is tested in WP-HW3. |
| Root lookup | `root=PARTUUID=4f4c5043-0N` | Device numbering changes between kernels. |
| CFLAGS XO-1 | `-march=geode` (Buildroot `BR2_x86_geode`), -O2 | Compare -Os at M6. |
| CFLAGS XO-4 | `-mcpu=marvell-pj4 -mfpu=neon -mfloat-abi=hard -mthumb` | Needs our Buildroot patch (`patches/buildroot/0001`). |
| Memory | zram swap at 50% of RAM, lz4, swappiness 100 | `S02zram` |
| XO-4 lowmem | `VMSPLIT_2G` + HIGHMEM | Puts nearly all 2 GB in lowmem; HIGHMEM is being deprecated upstream. |
| Network | NetworkManager + wpa_supplicant (iwd also shipped) | Sugar talks to NM over D-Bus. Power save off. The wpa_supplicant/iwd choice is made at M4. |
| SSH | dropbear | Small. |
| Graphics | Xorg; `geode` driver on the XO-1, `fbdev` on simpledrm on the XO-4 | Sugar 0.96 and E16 are X11-only. |
| Interfaces | Two sessions: **XWEETX** (education, the default) and **Enlightenment** (desktop). See section 9. | Decided 2026-11-07. |
| XWEETX v1 | **Sugar 0.96.3** (`sugar`/`sugar-toolkit` 0.96.3, `sugar-datastore` 0.96.0) plus activities | Same Python 2/GTK2 footprint as 0.94, but already speaks the NetworkManager 0.9+ API (0.94 targets the API removed in 2011). Decided 2026-11-07. |
| Desktop | **E16** until WP-14 proves modern Enlightenment on the XO-1; then Enlightenment 0.25+ | XO-1 budget. |
| Robot client | **nx-libs `nxproxy`** + pyhoca-cli or a shell launcher, Pi 5 runs x2goserver + Chromium kiosk | The browser runs on the Pi; the XO only displays it. |
| Debug channels | USB null-modem (`console=ttyUSB0`), USB-Ethernet + SSH, netconsole, pstore | Nothing requires opening a laptop. |

**Decided:** boot always starts XWEETX unless the boot default was changed in settings (section 9).

| Licence | **GPL-2.0-or-later** for all project code | Same as Sugar, so Sugar code and artwork can be reused directly. EFL (BSD/LGPL) and Enlightenment (BSD) are GPL-compatible. No clean-room process needed. |
| Long-term shell | **XWEETX ("Zweetz")**: *X11 Window Environment for Education on Traditional XOs* | A spec-first reimplementation of the Sugar experience on EFL + Enlightenment. Gated by the WP-14 prototype; see section 8. |

### Decisions 2026-11-08 (architect, Sugar 0.96 stack)
| Area | Decision | Why |
|---|---|---|
| SVG rendering | **C librsvg 2.40.21 + libcroco 0.6.13** (`librsvg-legacy`), not Buildroot's Rust librsvg | Sugar 0.96 draws every icon through `rsvg`. The C version is far lighter and faster on the Geode and needs no Rust for i586. **Risk:** unmaintained, with known bugs on malicious SVGs; acceptable because the icons come from trusted bundles on offline laptops. Reversible. It also removes the XO-1 EFL SVG blocker for XWEETX (section 8). |
| GTK3 | **Not in the image for now** | Buildroot 2026's GTK3 requires Rust and EGL/GL; the XOs have no GL driver. Sugar 0.96 is GTK2. GTK3 activities (WP-13) need a GL-free GTK 3.24 recipe later. |
| sugar-artwork | Patched: cursor theme, GTK3 theme and legacy icon-name aliases are optional | Their build tools (icon-slicer with host popt, icon-naming-utils with Perl XML::Simple) aren't in Buildroot. X default cursors are used; aliases can be generated later from the mapping data if old activities miss icons. |

## 4. SD card layout (`board/common/genimage-sd.cfg`)

MBR with disk signature `0x4f4c5043`.

| # | Label | FS | Size | Contents |
|---|---|---|---|---|
| 1 | XOBOOT | FAT32 (forced: Open Firmware misparses FAT16 near the 65525-cluster boundary) | 128 MB | `\boot\olpc.fth`, `bzimage.xo1`, `zimage.xo4` (8.3 names only) |
| 2 | xo1-root | ext4 | 1.5 GB | XO-1 root |
| 3 | xo4-root | ext4 | 1.5 GB | XO-4 root |
| 4 | xo-home | ext4 | rest | shared `/home` |

The image ships partition 4 at 256 MB. After writing it to the card, grow it from a Linux host:
`parted /dev/sdX resizepart 4 100%` then `e2fsck -f /dev/sdX4 && resize2fs /dev/sdX4`.
(A first-boot auto-grow is deferred; it edits partition tables, so it comes later and tested.)

## 5. Robot client over Wi-Fi

* **Pairing (owner, 2026-11-07): one robot and one XO per kid.** Each robot's Pi runs its own hotspot;
  each kid's xiox has a CoderBot bookmark (xoom mode by default).
* **Pi 5 hotspot:** 2.4 GHz, a fixed channel (1, 6 or 11), WPA2-PSK with CCMP
  only, **PMF disabled**, no WPA3. The XO-1's full-MAC firmware can't do WPA3 or PMF.
  The recipe is `tools/pi5/setup-hotspot.sh`.
  **Under test (WP-HW2):** the same chip's soft-MAC firmware (`libertas_tf_usb` + mac80211) moves the
  handshake and crypto into Linux, which would allow WPA3-SAE and PMF on the XO-1 too. If it passes, this
  section changes to WPA3. Firmware reverse engineering is parked as PARKED-01 (WORKPACKAGES.md).
* **XO side:** Wi-Fi power save off, libertas mesh compiled out, no suspend
  while a session is open, and NX sessions are resumed after a drop.
* **NX settings to start from:** link `adsl`, pack `16m-jpeg-7`, rootless, 16 bpp, no sound.
* **Measure at M5:** outdoor range, battery runtime in client mode, Blockly responsiveness, camera frame rate.

## 6. Kernel: 6.18 LTS now, 7.x tracked

Checked against real kernel source with `scripts/check-kconfig.sh`:

* **6.18:** every option in our fragments resolves on both XOs.
* **7.3:** the XO-4 resolves fully. The XO-1 loses only `MOUSE_PS2_OLPC` (the HGPK
  touchpad driver was removed in 7.x); we would carry it as a patch.
  `PREEMPT_VOLUNTARY` is not available on x86 in 7.3 (lazy preemption instead).
* **Both:** the **OLPC DCON driver is gone** (removed in 6.13 after being marked
  BROKEN in 2022). Upstream never supported the XO-4's DCON at all. Without it there is no backlight control, no
  sunlight mono mode and no display freeze. → **WP-05 (required).**
* `mmp3.dtsi` is identical in 6.18 and 7.3, so our XO-4 board file carries forward unchanged.
* i486 removal (7.1) doesn't affect the Geode LX, which is 586-class with TSC and CX8.

## 7. Known gaps / risks

| Gap | Impact | Plan |
|---|---|---|
| DCON driver missing | backlight, mono mode, power | WP-05 port |
| XO-4 audio: `mmp3.dtsi` has no SSPA/ADMA/audio-clock nodes | no sound on the XO-4 | WP-06 |
| XO-4 display driver | simplefb only at first: no mode changes, no DCON power saving | armada DRM later |
| XO-4 framebuffer address | **resolved 2026-11-09:** 0x7fc00000, RGB565, stride 2400 (OFW source: top of DRAM minus 4 MiB) | done |
| XO-4 lid/ebook GPIOs, touchscreen range, EC ready GPIO | **resolved 2026-11-09** from the real XO-4 (lid 129, ebook 130, touch 1200x900, EC ack 113; added DCON irq 126, USB port power 148) | done |
| Cameras (CaFe on XO-1, SIV120D on XO-4) | no camera | deferred; SIV120D has no mainline driver |
| Suspend on the XO-4 | battery life below OLPC stock | measured at M5 |
| Earliest XO-4 boot is blind (no internal serial) | debugging | small DTS steps, pstore, on-screen console |

## 8. Long-term direction: XWEETX ("Zweetz")

*X11 Window Environment for Education on Traditional XOs.* Sugar's design rebuilt from its
spec on EFL + Enlightenment, with all existing activities kept working through the
activity interface.

```
 Enlightenment (window manager + compositor)
   |- profile "XWEETX":  home view, frame, Journal, control panel (E modules/gadgets)
   |- profile "Desktop": stock Enlightenment (would replace E16 if WP-14 passes)
   |- native activities: C or plain Lua 5.4 on EFL
   `- legacy activities: Sugar 0.96 (Py2/GTK2) and 0.12x (Py3/GTK3) runtimes, unchanged
 EFL: Evas canvas, Edje themes (Sugar look), Elementary widgets, Ecore_IMF input
      methods, HarfBuzz/FriBidi text, Eet storage
 X11 . base system (section 3)
```

**Method:** spec first, not port. The spec is the activity interface (WP-12), the Sugar
Human Interface Guidelines and the Journal format. Because the project is GPL, we may
read and reuse Sugar code wherever that's faster.

**Known constraints (checked against Buildroot 2026.02.3):**
* Buildroot packages EFL 1.28.1 and Enlightenment 0.25.4, but its EFL recipe hard-requires
  **LuaJIT, which needs SSE2 on 32-bit x86 and so cannot run on the Geode**. We override the
  recipe and build EFL with plain Lua (an upstream option). Native activities use Lua 5.4, not LuaJIT.
* EFL's SVG loader pulls in librsvg, which needs Rust. Plan: pre-render the recoloured Sugar
  icons to a cache at first boot. Check whether EFL's built-in vector engine avoids librsvg.
* Modern Enlightenment always composites, in software on the XO-1. This is the main
  performance risk, and WP-14 measures it. Animations are off on the XO-1.

**Gate:** Sugar 0.96 remains the XWEETX v1 shell, and E16 the desktop, until WP-14 shows the native XWEETX
beating 0.96 on the XO-1 (memory, startup time, responsiveness) with correct
Arabic/Devanagari text and one working input method.

## 9. Sessions and switching (decided 2026-11-07)

Two interfaces, switchable **while in use**, never at build time:

| Session | v1 | Later |
|---|---|---|
| **XWEETX** (education, default) | Sugar 0.96.3 shell + activities | native XWEETX on EFL/Enlightenment (WP-14 gate) |
| **Enlightenment** (desktop) | E16 | stock Enlightenment 0.25+ (WP-14 gate) |

* **In Enlightenment:** a menu entry **"Switch to XWEETX"**.
* **In XWEETX:** a control-panel entry **"Switch to Desktop"** (Sugar 0.96: a "Switch desktop" section).
* Either one writes the choice to `~/.config/xweetx/session` and swaps the interface: a session restart
  (seconds), never a hardware reboot (owner, 2026-11-07).
* **Boot default:** XWEETX. A setting in both interfaces ("Start in: XWEETX / Desktop") changes it, so a
  kid can't be stranded in the desktop by accident, but a teacher or owner can choose otherwise.
* **Session launcher** (`/usr/bin/xweetx-session`, started by the display init script): reads the choice,
  starts that session, and falls back to the other if it fails to start within 30 seconds.
* The xiox browser (WP-15) and the shared apps appear in both sessions.

## 10. Releases (decided 2026-11-07)

| Release | Scope |
|---|---|
| **v0.1, proof of concept** | Both XOs boot one SD card; base system; XWEETX v1 (Sugar 0.96.3) and the desktop with switching; Wi-Fi; DCON (backlight/mono); xiox v1 (one host, CoderBot preset). **No app sharing / collaboration.** |
| **v0.2 or v0.3** | Collaboration (activity sharing between XOs), placed by which direction XWEETX takes (Sugar 0.96 core vs native EFL core). |
| **v1** | Collaboration included; everything in v0.x hardened; measured performance targets met on both XOs. |

## 11. Remote-display transport and the xiox browser (moved 2026-11-08)

xiox has its own repository: **https://github.com/coreyfro/xiox** (`docs/SPEC.md` there: transport modes
"secure" and "xoom mode!", downloads, render-host tuning, renderer distribution). Decisions keep their dates.

What this repository still owns:
* The XO images ship the xiox front end for XWEETX (`frontends/xweetx-sugar`), XO-side `nx-libs`
  (nxproxy, built against libjpeg-turbo: MMX on the Geode, NEON on the XO-4) and the dropbear SSH client.
* Each image **pins one xiox release** (version + checksums).
* The CoderBot preset is xiox's first preset and replaces the separate robot client (WP-09).
