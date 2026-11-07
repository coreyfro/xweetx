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
| Build system | **Buildroot 2026.02.3 LTS** + this BR2_EXTERNAL tree | No binary distro supports a no-SSE Geode (Alpine needs SSE2). Builds are deterministic and the logs are easy for an agent to read. |
| libc | **musl** | RAM. Re-check the Python/GTK speed impact at M6 using the benchmarks. |
| Init / devices | **BusyBox init + eudev** | Not mdev: NetworkManager and UPower need udev. |
| Kernel | **6.18 LTS (6.18.60)**; XO-1 built from allnoconfig + fragments (10 MB resident vs 23.6 MB from i386_defconfig); in production, **7.x tracked** in CI (WP-11) | See section 6. |
| XO-4 boot | zImage **with appended DTB**, bootargs in the DTB, no initrd | The firmware's own device tree uses vendor bindings that mainline won't bind. |
| XO-1 boot | bzImage, bootargs from `olpc.fth`, no initrd | Mainline supports the XO-1 directly. |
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

## 4. SD card layout (`board/common/genimage-sd.cfg`)

MBR with disk signature `0x4f4c5043`.

| # | Label | FS | Size | Contents |
|---|---|---|---|---|
| 1 | XOBOOT | FAT32 | 128 MB | `\boot\olpc.fth`, `bzImage-xo1`, `zImage-xo4` |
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
  only, **PMF disabled**, no WPA3. The XO-1's firmware can't do WPA3 or PMF.
  The `nmcli` recipe is in the chat log; it will be copied into WP-08.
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
| XO-4 framebuffer address | still a guess (0x7f800000) | recon v2 `smem_start` |
| XO-4 lid/ebook GPIOs, touchscreen range, EC ready GPIO | marked VERIFY in the DTS | recon v2 |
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

## 11. Remote-display transport (decided 2026-11-07; owner deferred to architect)

NX 3 (nx-libs) in two modes. xiox and the robot client use the same code:

| Mode | Transport | Default for | Notes |
|---|---|---|---|
| **Secure** | NX tunnelled over SSH (dropbear client), cipher **chacha20-poly1305** (fastest software cipher without AES hardware), forced-command key | **Every new host** | Setup wizard, one-time password, key restricted to `xweetx-render` |
| **Xoom mode!** ("open") | `nxproxy` → `nxagent` **directly over TCP** (NX port, session-cookie auth only), **unencrypted, no SSH** | Only the **CoderBot preset**; available for **any** host at the user's choice | Most performant: no SSH process, no per-packet crypto on the 433 MHz XO-1. Hackable on purpose ("kids hacking each other's robots is a better CS lesson", owner). |

**Choice per bookmark (owner, 2026-11-07):** each saved host (bookmark) has its own mode, chosen by the user.
* Connecting in **xoom mode!** shows the plain-language warning with a checkbox
  **"Default to xoom mode for this bookmark"**.
  * Ticked: the bookmark connects in xoom mode from then on without asking. The on-screen marker
    still shows, and bookmark settings can switch it back.
  * Not ticked: xoom mode for this connection only; the warning appears again next time.
* The CoderBot preset ships with that box already ticked.
Default is **secure** for everything except the CoderBot preset, because the audience is not
necessarily technical.

**Xoom-mode guard rails (any host):**
* **Plain-language warning** when xoom mode is chosen, and a visible marker on xoom-mode connections:
  "Not private: anyone on this network can see and control this session. Fine for robots and
  classroom play; don't use it for accounts or personal things."
* The renderer, Chromium and its DevTools port run as a dedicated **unprivileged account with no sudo**
  on the host (`robot` on the Pi, `xweetx-render` elsewhere). Others can take over the browser session,
  but can't damage the host's OS.
* The install script opens the NX port only when xoom mode is chosen for that host, and says so.
