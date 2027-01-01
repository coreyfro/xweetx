# BEETX: architecture spec (v0.1, 2026-11-06; named BEETX 2026-12-06)

**Names (owner, 2026-12-06):** **XWEETX is the project and its public face**; BEETX is the developer-facing layer
under it and is not promoted on its own. The OS is **BEETX**, "Base Environment for Education on Traditional XOs" (it was
"OLPC Modern" until then: a working name, and "OLPC" is the OLPC Association's). Its education interface is
**XWEETX**, "X11 Window Environment for Education on Traditional XOs" (section 8). Tagline: *XWEETX come from BEETX*
(sweets come from beets: it also tells you how to say them). Internal identifiers keep the old name
(`BR2_EXTERNAL_OLPC_MODERN_PATH`, the `olpc-modern` patch authors): renaming them would touch every recipe for no
visible gain.

Architect: Claude. Agent: one Hermes agent (two until 2026-12-08) on the owner's Raspberry Pi 5, running a local
model, for the base OS, kernels, hardware, modern Sugar and activities. Big builds run on smarty, the owner's
workstation, in a memory-capped scope (`workshop/SMARTY.md`). The owner decides.
This document records decisions. Anything marked **OPEN** still needs a decision or data.
**This is the project's one spec** (owner, 2026-11-11): sections 1 to 11 are build and design decisions, section 12 the
lifecycle plan. The Claude Docs page "OLPC Modern: As-Built Specification" is a readable copy, not a source.

**As shipped in v0.1 (frozen 2026-12-24).** The decisions below are the record of how we got here; this is where
they landed in the first release:

- **XO-1 only**; the XO-4 is v0.2 (owner, 2026-12-16). Image `c3031f8f`, built from commit `b6c2c18`, Buildroot
  2026.02.3, 188 target packages.
- **Two kernels:** 6.18.70 LTS by default, 7.4.0 on the O key; both hardware-tested (section 6).
- **Modern Sugar 0.122** (shell, toolkit, datastore, artwork) on Python 3.14 and GTK 3.24, no OpenGL; nine
  activities: Calculate, Chat, Maze, Memorize, Paint, Read, Terminal, TurtleBlocks, Write. Classic Sugar 0.96 stays
  in the tree, frozen, as the yardstick; it isn't in the release.
- **Display:** the accelerated `geode` driver at 16-bit colour, OLPC's own setting, about twice as fast to draw as
  24-bit (K31).
- **Sound** set to the original's mixer levels at every boot (`S40xo-mixer`, N57).
- **Root** ext4 (a compressed root was studied and turned down, A-229); `/home` grows to fill the card on first boot.
- **Not in v0.1:** the E16 desktop session (section 9), XIOX (section 11), updates on the device, sleep and power
  saving, activity sharing between XOs (v0.2's headline).

## 1. Goals, in priority order

**Reordered by the owner, 2026-12-06** (previously: performance first, then identical software on both XOs).

1. **One build for every XO: the XO-1, XO-1.5, XO-1.75 and XO-4.** One configuration and the same software,
   versions, **art, styles and rendering** on all of them; only the kernel, drivers and CPU tuning differ
   (`scripts/check-parity.sh`). One SD card boots them all and leaves the internal OS untouched: **one root image
   per model, each on its own partition** (owner, 2026-12-09), so each image is compiled for its own CPU.
2. **Compatibility with Sugar:** Sugar is the primary interface, and Sugar's activities run, today's (Python 3 /
   GTK3) and the 0.96-era classics.
3. **Performance:** faster and leaner than the stock OLPC OS on the same machine (OLPC OS 11.3 on our XO-1,
   13.2.11 on our XO-4; the recon v2 benchmarks and `docs/BASELINE.md` are the yardstick), within 1 and 2.

Also: the outdoor robot client (sunlight-readable thin client for Raspberry Pi 5 CoderBot robots), and E16 as an
optional second desktop.

### What the priorities mean (architect, 2026-12-06)

* **The XO-1 is the design target** (owner, 2026-12-06): there are more of them in the wild than any other model, and
  it is the lowest common denominator. **It is the king of our x86 platform** (owner, 2026-12-09): because it is so
  anemic, it gets every first-class attempt to boost its performance: an in-depth XO-1 performance pass (M2c,
  WP-19) follows v0.1 and comes long before any work on the other x86 models. Anything that works well on the XO-1 is allowed into the one build;
  nothing is designed for a bigger XO first.
* **One configuration, one image per model** (owner, 2026-12-09; replaces "each architecture targets the weakest
  CPU of its pair"). Every model's image comes from the same configuration and must match package for package;
  only the CPU flags differ, so each model gets everything its own CPU can do:
  - **XO-1: `-march=geode`, no SSE, 3DNow! allowed.** The owner: the XO-1 is the primary target, so if 3DNow! gives
    real performance gains on it, it gets them. GCC 14 itself emits almost none (2 instructions in 498 files, attempt
    18, both in OpenSSL's hand-written assembler), so the gains can only come from packages with their own 3DNow!
    code paths (mostly audio and video decoders); each one is enabled where a measurement shows a gain.
  - **XO-4 (secondary target): NEON**, as today.
  - **Stretch goals only: the XO-1.5 and XO-1.75** (owner, 2026-12-09: "any platform other than the XO-1 and the XO-4
    is a stretch goal"). If they come: an XO-1.5 image (VIA C7: SSE2, no 3DNow!) and an XO-1.75 image (ARMv7-A,
    VFPv3-D16, no NEON). No work on them comes before the XO-1 performance pass (M2c).
  - `check-elf.sh` checks each image against its own CPU (today: XO-1 no SSE, XO-4 ARMv7).
* **Kernels per machine** (hardware forces it); `boot/olpc.fth` picks by the firmware's model, not just the
  architecture. We own no XO-1.5 or XO-1.75 yet (the owner's two beta units may teach us something).
* **One look and one drawing path on all.** Sugar's theme is designed for the XO-1 and used unchanged everywhere: a
  lean variant (flat colours, no shadows, blur or transparency, animations off). Everything draws with Cairo
  through X's XRender (accelerated by the Geode's 2D engine with the `geode` driver); **no OpenGL anywhere**, on the
  XO-4 too (`GDK_GL=disable` for the session; GTK3 links an OpenGL stand-in only to satisfy its build). Window
  manager: non-compositing (metacity). Video: Xv overlays, never GL sinks.
* **The web is XIOX on every XO.** WebKit needs SSE2, so it can't be in the one build; Browse is replaced by XIOX.
* **Sugar: modern Sugar (0.122+, Python 3 / GTK3) is the target,** because compatibility now outranks performance.
  0.96.3 is the running baseline until modern Sugar works on the XO-1 (M2b), and stays as a classic activity
  runtime for 0.96-era activities that weren't ported (WP-13). The native EFL shell is parked (section 8): it would cost compatibility.

### Two tracks, modern first (owner, 2026-12-06)

* **One repository, one base, two Sugar layers** (not a fork: the base, about 80% of the work, is shared, and two
  forks would drift, against goal 1):
  - **modern** (Python 3, GTK3 without OpenGL, Sugar 0.122+): **where new work goes.**
  - **classic** (Python 2.7, GTK2, Sugar 0.96.3): **frozen**: kept building, no new features. It is M2a's
    yardstick and the fallback.
  The package list splits into `base`, `sugar-modern` and `sugar-classic` fragments when the modern layer gets its
  first packages (WP-18 step 1); switching tracks is then a one-line config change.
* **Deprecated until modern is proven a dead end:** new work on the classic layer (Python 2 / GTK2 / Sugar 0.96
  recipes), and the native EFL shell (WP-14). Not deprecated: the shared base, the `geode` driver (GTK3 draws
  through the same XRender), Telepathy (carried forward with introspection), C librsvg (GTK3 without Rust likely
  needs it), Rust for new components.
* **Backtracking is decided by M2b's failure criteria** (section 12, milestones), written before any result: first trim the
  modern track (lean theme, no animations, precompiled bytecode, fewer idle services), then fall back to classic.
* **Order of work (owner, 2026-12-09):** first the full system with **Sugar's activities working** (compatibility
  first), released as **v0.1, a proof of concept to share with the greater OLPC community** (section 10); **then** the
  XO-1 performance pass (M2c). Performance work before v0.1 only where it blocks a usable POC (an activity too slow
  to use, memory that runs out).
* **No public announcement** (the OLPC-SF post or elsewhere) **before v0.1**; the owner decides when and shares it
  (agents never post).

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
| Kernel | **6.18 LTS** (6.18.70 in v0.1), with our carried patches in `patches/linux-xo1` (and `patches/linux-xo1-6`, `-7` per major) and `patches/linux-xo4`; **7.4.0 ships as the second kernel** on the O key (section 6). XO-1 built from allnoconfig + fragments (10 MB resident vs 23.6 MB from i386_defconfig) | Section 6. |
| XO-4 boot | zImage **with appended DTB**, bootargs in the DTB, no initrd | The firmware's own device tree uses vendor bindings that mainline won't bind. |
| XO-1 boot | bzImage, bootargs from `olpc.fth`, no initrd; started by hand with `ok boot sd:\boot\olpc.fth` (fallback: a USB boot stick, `ok boot u:\boot\olpc.fth`, root still from the SD card) | Mainline supports the XO-1 directly. Open Firmware opens only 8.3 file names and miscounts FAT clusters near the FAT16/32 boundary (M0, 2026-11-10; confirmed in its source). Whether the corrected card boots from the slot is tested in WP-HW3. |
| Root lookup | `root=PARTUUID=4f4c5043-0N` | Device numbering changes between kernels. |
| CFLAGS XO-1 | `-march=geode` (Buildroot `BR2_x86_geode`), -O2 | **To change (WP-17):** plain i586, no 3DNow!, so the same binaries run on the XO-1.5 (section 1). Compare -Os at M6. |
| CFLAGS XO-4 | `-mcpu=marvell-pj4 -mfpu=neon -mfloat-abi=hard -mthumb` | Needs our Buildroot patch (`patches/buildroot/0001`). **To change (WP-17):** ARMv7-A, VFPv3-D16, no NEON, for the XO-1.75 (section 1). |
| Memory | zram swap as large as the RAM, lz4, swappiness 100; `earlyoom` closes one activity when both are full | `S02zram`, `/etc/default/earlyoom`; measured in `docs/PERFORMANCE.md` (K79, K87) |
| XO-4 lowmem | `VMSPLIT_2G` + HIGHMEM | Puts nearly all 2 GB in lowmem; HIGHMEM is being deprecated upstream. |
| Network | NetworkManager + wpa_supplicant (iwd also shipped) | Sugar talks to NM over D-Bus. Power save off. The wpa_supplicant/iwd choice is made at M4. |
| SSH | dropbear | Small. |
| Python | **Python 3 is BEETX's system Python and modern Sugar's** (owner, 2026-12-06); **Python 2.7 is quarantined** to the classic layer (the Sugar 0.96 shell and 0.96-era activities): never system tools, never network services | 2.7 is out of security support. Python 3 needs no SSE on i586 (PyPy's JIT and CPython's experimental JIT don't help: SSE2 / 64-bit only). Measured on the XO-1 before any speed claim (startup, loop, idle RSS, import cost). |
| Languages | **Python 3** for Sugar and activities (as Sugar is written); **C** for libraries, drivers and the classic stack; **Rust** for new non-UI components (decided 2026-12-06, section 8); shell for boot-path tools | Rust: memory safety where code faces the network or outside files, at C's speed. Its cost on the XO-1 is per-process memory, so few Rust processes. |
| Graphics | Xorg; `geode` driver on the XO-1 at **16-bit** (v0.1, as OLPC's own images; K31), `fbdev` on simpledrm on the XO-4; Cairo through XRender, **no OpenGL** (section 1) | Sugar and E16 are X11-only. The Geode's 2D engine accelerates XRender. |
| Interfaces | Two sessions: **XWEETX** (education, the default: Sugar) and **Desktop** (E16). See section 9. | Decided 2026-11-07. |
| XWEETX v1 | **Modern Sugar (0.122, Python 3 / GTK3)**: shipped in v0.1 (owner's priorities, 2026-12-06; section 1). **Sugar 0.96.3** was the baseline and fallback until modern Sugar proved itself, and stays in the tree, frozen | 0.96 was chosen 2026-11-07 for its footprint; modern Sugar won on compatibility with today's activities. |
| Desktop | **E16** | XO-1 budget. Modern Enlightenment is parked with WP-14 (section 8). |
| Robot client | **nx-libs `nxproxy`** + pyhoca-cli or a shell launcher, Pi 5 runs x2goserver + Chromium kiosk | The browser runs on the Pi; the XO only displays it. |
| Debug channels | USB null-modem (`console=ttyUSB0`), USB-Ethernet + SSH, netconsole, pstore | Nothing requires opening a laptop. |

**Decided:** boot always starts XWEETX unless the boot default was changed in settings (section 9).

| Licence | **GPL-2.0-or-later** for all project code | Same as Sugar, so Sugar code and artwork can be reused directly. EFL (BSD/LGPL) and Enlightenment (BSD) are GPL-compatible. No clean-room process needed. |
| Long-term shell | **XWEETX ("Zweetz")**: *X11 Window Environment for Education on Traditional XOs* = **modern Sugar on BEETX, made lean for the XO-1** (revised 2026-12-06) | The spec-first reimplementation on EFL + Enlightenment (WP-14) is parked: it would cost compatibility, which now outranks performance. See section 8. |

### Decisions 2026-11-08 (architect, Sugar 0.96 stack)
| Area | Decision | Why |
|---|---|---|
| SVG rendering | **C librsvg 2.40.21 + libcroco 0.6.13** (`librsvg-legacy`), not Buildroot's Rust librsvg | Sugar 0.96 draws every icon through `rsvg`. The C version is far lighter and faster on the Geode and needs no Rust for i586. **Risk:** unmaintained, with known bugs on malicious SVGs; acceptable because the icons come from trusted bundles on offline laptops. Reversible. It also removes the XO-1 EFL SVG blocker for XWEETX (section 8). |
| GTK3 | **GTK 3.24 without OpenGL, our recipe** (modern track, WP-18) | Buildroot 2026's GTK3 requires Rust and EGL/GL; the XOs have no GL driver. GTK 3.24 draws with Cairo/XRender; an OpenGL stand-in satisfies the build and `GDK_GL=disable` the run time. |
| sugar-artwork | Patched: cursor theme, GTK3 theme and legacy icon-name aliases are optional | Their build tools (icon-slicer with host popt, icon-naming-utils with Perl XML::Simple) aren't in Buildroot. X default cursors are used; aliases can be generated later from the mapping data if old activities miss icons. |

### Decisions 2026-12-06/07 (architect, the modern track)
| Area | Decision | Why |
|---|---|---|
| OpenGL | **`gl-none`**, an empty package that provides `libgl` to Buildroot, and `GDK_GL=disable` at run time | GTK 3.24 and libepoxy build and run with no GL library at all (tested natively 2026-12-06: a GTK3 window with libGL absent). With `GDK_GL=disable`: no GL mappings, 40 MB vs 92 MB resident. |
| PyGObject | **built with its cairo integration** (`patches/buildroot/0002`; pycairo also installed to staging) | Sugar's GTK3 widgets draw in "draw" handlers that receive a `cairo.Context`; without it they fail ("Couldn't find foreign struct converter"). Buildroot disables it. |
| GnuTLS on x86 | `--disable-hardware-acceleration` | GnuTLS's own x86 code uses SSE; `check-elf.sh` found it. |
| Mission Control | 5.12.3 with `--disable-conn-setting` | Its connectivity code needs a GSettings schema from Empathy that we don't ship; without the flag it crashes at start. |
| Package lists | `board/common/sugar-modern.fragment` (modern) beside the classic packages | Switching tracks is a config change (section 1). |
| Build host | smarty for big builds, memory-capped (`workshop/SMARTY.md`); `BR2_JLEVEL` set in `.config`, not the environment | The Pi 5 is too slow for two agents' full builds. Buildroot ignores `BR2_JLEVEL` from the environment. |

## 4. SD card layout (`board/common/genimage-sd.cfg`)

MBR with disk signature `0x4f4c5043`.

| # | Label | FS | Size | Contents |
|---|---|---|---|---|
| 1 | XOBOOT | FAT32 (forced: Open Firmware misparses FAT16 near the 65525-cluster boundary) | 128 MB | `\boot\olpc.fth`, `bzimage.xo1`, `zimage.xo4` (8.3 names only) |
| 2 | xo1-root | ext4 | 1.5 GB | XO-1 root |
| 3 | xo4-root | ext4 | 1.5 GB | XO-4 root |
| | (later) xo15-root, xo175-root | ext4 | 1.5 GB each | one root per model (owner, 2026-12-09), added when we have the hardware; needs an extended partition, since MBR holds four primaries |
| 4 | xo-home | ext4 | rest | shared `/home` |

The image ships partition 4 at 256 MB. After writing it to the card, grow it from a Linux host:
`parted /dev/sdX resizepart 4 100%` then `e2fsck -f /dev/sdX4 && resize2fs /dev/sdX4`.
(A first-boot auto-grow is deferred; it edits partition tables, so it comes later and tested.)

**The v0.1 card (XO-1 only, `board/common/genimage-v02chat.cfg`)** has three partitions, not four: 1 XOBOOT (FAT32,
128 MB: `olpc.fth`, both kernels, `sshkeys.pub` when you add one), 2 xo1-root (ext4, 1.5 GB), 3 xo-home (ext4,
256 MB in the image). The image is 2,017,460,224 bytes, which is slightly more than some "2 GB" cards hold, so use
4 GB or more. `/home` now grows by itself on first boot to fill the card
(`S01growhome`, proven in a virtual XO), so the manual grow above is only for older cards. The XO-4 partition
returns with v0.2.

## 5. Robot client over Wi-Fi

* **Pairing (owner, 2026-11-07): one robot and one XO per kid.** Each robot's Pi runs its own hotspot;
  each kid's XIOX has a CoderBot bookmark (xoom mode by default).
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

## 6. Kernel: newest longterm by default (6.18 now), current stable tracked

Checked against real kernel source with `scripts/check-kconfig.sh`:

* **6.18:** every option in our fragments resolves on both XOs.
* **7.3:** the XO-4 resolves fully. The XO-1 loses only `MOUSE_PS2_OLPC` (the HGPK
  touchpad driver was removed in 7.x); we would carry it as a patch.
  `PREEMPT_VOLUNTARY` is not available on x86 in 7.3 (lazy preemption instead).
* **Both:** the **OLPC DCON driver is gone** (removed in 6.13 after being marked
  BROKEN in 2022). Upstream never supported the XO-4's DCON at all. Without it there is no backlight control, no
  sunlight mono mode and no display freeze. → **WP-05 (required).**
* `mmp3.dtsi` is identical in 6.18 and 7.3, so our XO-4 board file carries forward unchanged.
* **Side-by-side testing (WP-11, unattended since 2026-11-14):** each card carries several kernels
  (`\boot\k<tag>.xo1/.xo4`). `xo-kernel try <tag>` boots one of them **once**, through Open Firmware's own one-shot
  alternate-boot flag (byte `0x82` = `A`; the firmware clears it), so the boot after any trial is the active kernel
  again. XO-1 trials reboot themselves 10 s after a panic; a trial nobody confirms is rebooted after 15 minutes.
  `tools/kernel-ab.sh` runs a list of kernels this way and writes a comparison report. The O game key boots the
  alternate slot, which outside a trial holds the release kernel (manual rescue).
* i486 removal (7.1) doesn't affect the Geode LX, which is 586-class with TSC and CX8.

### Kernel policy (owner, 2026-12-19; replaces the 2026-12-11 version)

The owner: "Adopt a future-proof but LTS kernel strategy. We want to always test the latest kernel and adopt and
update the latest LTS as our primary kernel. After 6.18, we will maintain two LTS kernels and the latest kernel.
But 6.18 is oldest for now."

* **Primary kernel = the newest longterm (LTS) kernel**, and the image boots it by default. Today that is **6.18**.
  A newly declared LTS becomes primary in the first image after it passes our three-boot benchmark on a real XO
  (Instruction 38's method: start to home view, Calculate and Paint launch, idle memory and swap, reboot to SSH;
  medians of 3 boots, under the image's display driver). Until it passes, the previous LTS stays primary.
* **Always the newest point release.** Every release build takes the newest `.y` of each kernel it carries that is
  out at build time, so the LTS kernels keep getting their fixes; the pin moves in `scripts/mkdefconfig.sh`.
* **Latest stable, always tested and shipped.** Every image also carries the current mainline stable kernel
  (from v0.1: 7.x), built from the same config recipe and our carried patches, and measured with the same
  benchmark, so the platform is never more than one step behind mainline and a regression shows up early.
* **How many:** v0.1 carries two (6.18 primary + the latest stable). From the next LTS on, images carry three: the
  newest LTS (primary), the previous LTS, and the latest stable. 6.18 is the oldest kernel we support for now.
  When the same release is both the newest LTS and the latest stable, it counts once.
* **Sunset:** an LTS kernel leaves the images once two newer LTS kernels have both passed the benchmark and been
  carried. The owner (2026-12-19): "6.18 will sunset once there are two newer LTS kernels." So 6.18 stays through
  the next LTS (likely 7.3: Greg KH suggested it, per Phoronix 2026-12-20; kernel.org had not marked it longterm on
  2026-12-21) and drops when the one after that is adopted; every later LTS follows the same rule.
* **v0.1 (owner, 2026-12-23: "16 bit and tested kernels only"):** 6.18.70 primary and 7.4.0 as the latest stable,
  both hardware-tested. Adding 7.3 as the second LTS is a v0.2 question, once kernel.org lists it as longterm and it
  passes the benchmark.
* **Choosing on the XO:** the primary boots by default; holding the O game key at power-on boots the alternate
  slot; `xo-kernel use <tag>` makes any carried kernel the default. The primary always stays reachable (the
  rescue path).
* **Why not ship a non-longterm kernel:** it stops getting fixes a few weeks after the next release, so an image on
  it goes unmaintained within months. The first measurement (2026-12-11) found 6.18 and 7.3 equal for Sugar (start
  to home 31 s, launches ~13 / ~19 s, ~3 MB more free on 7.3) with 7.3 ~8 s slower to reach SSH.
* **A modern kernel is central to the project (owner, 2026-12-29):** the goal is to keep the XO relevant in the Linux kernel for as long as
  possible, "in the nicest way possible": run current kernels on real XOs, and give the fixes back. Each new LTS becomes the primary kernel as soon as it passes
  the tests on both XOs; it isn't put off because it brings no speed.
* **Use is the argument for support (owner):** upstream removes what nobody uses: the OLPC DCON driver went in
  6.13, the HGPK touchpad driver in 7.x, i486 in 7.1. Running current kernels on real XOs, reporting regressions
  early and getting our carried patches (Pegasus, HGPK, DCON in WP-05) accepted upstream is how this platform puts
  its thumb on the scale. Upstream sends are the owner's (agents never post to lists or add Signed-off-by).

## 7. Known gaps / risks

| Gap | Impact | Plan |
|---|---|---|
| DCON driver missing upstream | backlight, mono mode, power | WP-05: we carry `olpc_dcon` ourselves; in v0.1 the backlight and brightness keys work, mono mode has no menu switch yet, DCON power saving isn't used |
| XO-4 audio: `mmp3.dtsi` has no SSPA/ADMA/audio-clock nodes | no sound on the XO-4 | WP-06 |
| XO-4 display driver | simplefb only at first: no mode changes, no DCON power saving | armada DRM later |
| XO-4 framebuffer address | **resolved 2026-11-09:** 0x7fc00000, RGB565, stride 2400 (OFW source: top of DRAM minus 4 MiB) | done |
| XO-4 lid/ebook GPIOs, touchscreen range, EC ready GPIO | **resolved 2026-11-09** from the real XO-4 (lid 129, ebook 130, touch 1200x900, EC ack 113; added DCON irq 126, USB port power 148) | done |
| Cameras (CaFe on XO-1, SIV120D on XO-4) | no camera | deferred; SIV120D has no mainline driver |
| Suspend on the XO-4 | battery life below OLPC stock | measured at M5 |
| Earliest XO-4 boot is blind (no internal serial) | debugging | small DTS steps, pstore, on-screen console |

## 8. Long-term direction: XWEETX ("Zweetz") (revised 2026-12-06)

*X11 Window Environment for Education on Traditional XOs.* **XWEETX is modern Sugar (0.122+, Python 3 / GTK3) on
BEETX, made lean enough for the XO-1** (owner's priorities, section 1). It isn't a fork of Sugar: fixes go back to
Sugar Labs. What makes it ours:

* **No OpenGL anywhere:** GTK3 draws with Cairo through XRender (`gl-none`, `GDK_GL=disable`; section 3).
* **A lean theme** used on every XO: flat colours, no shadows, blur or transparency, animations off.
* **Fewer idle processes:** services start when they're first used; Telepathy and Avahi only when the Neighborhood
  or sharing needs them (measured against M2b's 150 MB limit).
* **Precompiled bytecode** in the image, so nothing compiles on the XO at first start.
* **One build for every XO** (section 1): plain i586 and ARMv7 without NEON.
* **Rust for new non-UI components** (below), where a crash or a parsing bug would hurt.
* **Classic Sugar 0.96.3 stays frozen** beside it: M2a's yardstick, the fallback if M2b fails, and a runtime for
  0.96-era activities that were never ported (WP-13).

### Parked: a native shell on EFL + Enlightenment (WP-14, deprecated 2026-12-06)

The earlier plan: Sugar's design rebuilt from its spec on EFL + Enlightenment, with all existing activities kept
working through the activity interface. Parked because it trades compatibility for speed, the wrong way round for
the new priorities; it returns only if modern Sugar fails M2b and trimming doesn't fix it. Kept for reference:

```
 Enlightenment (window manager + compositor)
   |- profile "XWEETX":  home view, frame, Journal, control panel (E modules/gadgets)
   |- profile "Desktop": stock Enlightenment (would replace E16 if WP-14 passes)
   |- native activities: C, Rust or plain Lua 5.4 on EFL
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

### Rust (not parked)

**Rust (owner's decision, 2026-12-06): part of XWEETX's future, alongside C.** A hybrid, like Linux itself.
* *Where:* network-facing code (collaboration, the XIOX appliance side, updaters), parsers for anything from
  outside (Journal metadata, activity bundles, downloads), long-running services of the native shell (one service
  process on D-Bus, e.g. with `zbus`), new BEETX tools where a crash would hurt. *Not:* UI code (Sugar's is Python
  and GTK3), the classic stack, tiny boot-path tools.
* *Speed:* the same as C (same LLVM back end). *Memory:* Rust's standard library and crates are linked into each
  program, not shared like musl or GLib (a small test binary: ~490 KB stripped), so on the XO-1 prefer one larger
  Rust process or a multi-call binary over many small ones. The XO-4's 2 GB doesn't care.
* *Rules on the XO-1:* target `i586-unknown-linux-musl` (Buildroot picks it for `BR2_x86_geode`; checked
  2026-12-06: a test binary had no SSE or CMOV), `opt-level = "s"`, LTO, `panic = "abort"`, few crates and none
  that assume SSE2 (some crypto crates do; `check-elf.sh` enforces it), Buildroot's prebuilt host Rust.
* *Kernel:* Linux 6.18's Rust supports 32-bit ARMv7 (the XO-4) but x86 only as 64-bit, so no Rust drivers on the
  XO-1 kernel for now.
* *Proof first:* WP-16, a measured Rust pilot on the XO-1, before Rust spreads.

### Gate

**Gate:** modern Sugar becomes the XWEETX shell when it passes **M2b** on the XO-1 (section 12: home view, idle
memory, no swap, activity launch time, against stock and beside 0.96), with correct Arabic/Devanagari text and one
working input method. Until then classic Sugar 0.96.3 is what runs; if M2b fails, the modern track is trimmed
first, then classic becomes the shell (section 1).

## 9. Sessions and switching (decided 2026-11-07)

Two interfaces, switchable **while in use**, never at build time:

| Session | v1 | Later |
|---|---|---|
| **XWEETX** (education, default) | modern Sugar (0.122+) + activities; classic 0.96.3 until M2b passes | |
| **Desktop** | E16 | stock Enlightenment only if WP-14 is ever revived |

* **In the desktop:** a menu entry **"Switch to XWEETX"**.
* **In XWEETX:** a control-panel section **"Switch to Desktop"**.
* Either one writes the choice to `~/.config/xweetx/session` and swaps the interface: a session restart
  (seconds), never a hardware reboot (owner, 2026-11-07).
* **Boot default:** XWEETX. A setting in both interfaces ("Start in: XWEETX / Desktop") changes it, so a
  kid can't be stranded in the desktop by accident, but a teacher or owner can choose otherwise.
* **Session launcher** (`/usr/bin/xweetx-session`, started by the display init script): reads the choice,
  starts that session, and falls back to the other if it fails to start within 30 seconds.
* The XIOX browser (WP-15) and the shared apps appear in both sessions.

## 10. Releases (decided 2026-11-07)

| Release | Scope |
|---|---|
| **v0.1, proof of concept** (to share with the greater OLPC community; owner, 2026-12-09; narrowed the same day) | **Owner, 2026-12-14: no Etoys in v0.1** (the other nine reference activities; Etoys follows later). **The XO-4 gets a couple of days** (time box to 2026-12-16): if it doesn't boot Sugar by then, the owner decides whether v0.1 ships XO-1-only with the XO-4 moved to v0.2. The XO-1 and the XO-4 boot one SD card; base system; **modern Sugar** with **WP-12's reference activities**: each launches, saves to the Journal and resumes (Chat without sharing); Wi-Fi. Performance work only where it blocks a usable POC; the full pass (M2c) follows. **No app sharing / collaboration.** **Frozen 2026-12-24 (image `c3031f8f`): XO-1 only (owner, 2026-12-16), modern Sugar with the nine reference activities, Wi-Fi, two kernels; see "As shipped in v0.1" at the top.** |
| **v0.1.1** | Sugar in its own languages and settings pages that open (owner, 2026-12-25 and 12-26). Nothing else changes. |
| **v0.2** | **Stock Sugar and Linux as fast as they can go, before any new compatibility software in new languages (owner, 2027-01-01).** Released only with the full report of gains, losses and dead ends ([`PERFORMANCE.md`](PERFORMANCE.md)). **And everything the original XO counts as a core feature, unless it truly stops all other progress (owner, 2027-01-01):** sleep, the start picture, the folded screen, the camera, the mesh, the original's activities. The list, with what is tested and what isn't: [`SUGAR-COVERAGE.md`](SUGAR-COVERAGE.md). An optimization pass for the XO-1, a big step toward parity with the last OLPC OS, and, if all goes well, the XO-4 on the same card (owner, 2026-12-24). In it: the zygote (activities open about 40% faster on the real XO-1, K43), activity sharing between XOs (section 12), the XO-1's own keys, low-battery warning, 7.3 as the second LTS kernel once kernel.org lists it (section 6). |
| **After v0.2** | XIOX v1 (one host, CoderBot preset). |
| **v0.3 (target)** | **Butiá** (owner, 2026-12-26): the Uruguayan classroom robot that carries an XO as its brain, programmed from TurtleBlocks. Starts as an option in the v0.2 test image; promised only once it has driven a real robot. More activities (D11). An **Apple II emulator** for the old school software, if one fits and may be shipped (owner, 2026-12-11; D108). After that **DOS games**, with a shelf to pick both from (owner, 2026-12-30; D126). |
| **Not placed yet** | The desktop session and switching (section 9), DCON outdoor mono mode, a read-only system updated as a whole image (owner, 2026-12-25 and 12-26; D99, D106). |
| **BEETX with Enlightenment** (owner, 2027-01-01; after the Sugar releases, no version or date yet) | An image **without Sugar**: BEETX, X11 and E16, for the smallest XO there is. **The target is the owner's B2** (test build of early 2007: Geode GX, 128 MB; first taken for a B1, which has the same processor and memory). It should run on the later models too, but success is measured on the B2: it starts from the SD card, the desktop appears, terminal, files, a text editor and Wi-Fi work, and memory is left for a program. First on a virtual XO-1 with 128 MB. Nothing is written to the B2, its firmware least of all (newer versions brick early boards). |
| **v1** | Collaboration included; everything in v0.x hardened; measured performance targets met on both XOs. |

## 11. Remote-display transport and the XIOX browser (moved 2026-11-08)

XIOX has its own repository: **https://github.com/coreyfro/xiox** (`docs/SPEC.md` there: transport modes
"secure" and "xoom mode!", downloads, render-host tuning, renderer distribution). Decisions keep their dates.

What this repository still owns:
* The XO images ship the XIOX front end for XWEETX (`frontends/xweetx-sugar`), XO-side `nx-libs`
  (nxproxy, built against libjpeg-turbo: MMX on the Geode, NEON on the XO-4) and the dropbear SSH client.
* Each image **pins one XIOX release** (version + checksums).
* The CoderBot preset is XIOX's first preset and replaces the separate robot client (WP-09).

## 12. Lifecycle plan (draft, 2026-11-09)

The goal of this part: a project that nearly runs itself, with a patch drop every 3 months, a feature drop every 12 and a new base release every 24, where a person spends about 30 minutes per drop and about two weeks per release. Everything here is a proposal unless it says *decided*. (Moved here from the Claude Docs page on 2026-11-11, so the repository holds the one spec.)

### Release model: the train

A new base release every 24 months, about three months after each Buildroot LTS; a patch drop every 3 months on fixed dates; an optional feature drop at month 12 (owner decision, 2026-11-09). Nobody decides *when*: only *whether* a drop passes its gates.

**Facts it rests on (checked 2026-11-09):** Buildroot makes an LTS release every two years (the `YYYY.02` of odd years), each supported for three years; 2025.02 is supported until March 2028 and the next is 2027.02 ([Buildroot LTS](https://buildroot.org/lts.html), [downloads](https://buildroot.org/download.html)). Linux 6.18 is a longterm kernel projected to end in December 2028; a new longterm kernel usually arrives each December ([kernel.org](https://www.kernel.org/category/releases.html)).

**Correction found while writing this:** our builds use Buildroot 2026.02.3, which is *not* LTS and is already out of support. That's fine for development, but the first release must be rebased onto 2027.02 LTS.

**Rules:**

1. **Versions are dates.** A release is `YYYY.MM` (for example `2027.05`); its drops are `.1`, `.2`, `.3` and so on. The v0.1 / v0.2 / v1 names stay as feature milestones. **v1 has no date** (owner, 2026-11-11): it ships with whichever release or feature drop is ready for it.
2. **Patch drops on fixed dates:** the first Tuesday of February, May, August and November. A drop takes the newest Buildroot LTS point release, the newest kernel stable for our longterm series, and our own fixes. No new features, no new packages, no Buildroot version jump.
3. **A feature drop at month 12, optional:** the May drop in even years may also add activities, apps or XIOX features, on the same Buildroot and kernel base. Same gates as a patch drop, plus a feature review. If nothing is ready, it's an ordinary patch drop.
4. **One kernel hop allowed inside a release.** If the release's longterm kernel ends before the release does, a patch drop moves to the next longterm kernel. That kernel has already been running in the WP-11 tracking build for a year, so the hop is tested before it's needed.
5. **A new base every 24 months,** shipped in May of odd years and branched in February, right after Buildroot's LTS comes out. A release moves to the newest Buildroot LTS and the newest longterm kernel (the one from the December before), and may change anything, including the card layout.
6. **Support:** each release gets drops until 3 months after the next release ships, 27 months in all, ending well inside its Buildroot's 36 months. At most two releases are supported at once, and every user gets one full patch cycle to move.
7. **A drop that fails its gates is skipped,** not delayed. The next drop is 3 months later; a security problem that can't wait gets an out-of-band drop.

**The first three releases (proposal):**

| Release | Ships | Buildroot | Kernel | Feature drop | Drops until |
| --- | --- | --- | --- | --- | --- |
| 2027.05 | May 2027 | 2027.02 LTS (to about March 2030) | the December 2026 longterm (likely 7.3 or 7.4, so the XO-1 touchpad driver is carried as a patch); fallback: 6.18 with a hop in 2028 | May 2028 | August 2029 |
| 2029.05 | May 2029 | 2029.02 LTS (to about March 2032) | the December 2028 longterm | May 2030 | August 2031 |
| 2031.05 | May 2031 | 2031.02 LTS | the December 2030 longterm | May 2032 | August 2033 |

Every release ends at least seven months before its Buildroot LTS does (drawn as a timeline on the Docs page).

**Why 24 months (decided 2026-11-09, replacing an 18-month proposal):** every release starts on a fresh Buildroot LTS and ends inside its support, so no release outlives its base. A release costs about two weeks of human time and a patch drop about 30 minutes, so fewer releases means less upkeep. The feature drop keeps a yearly rhythm of new things for kids. What we give up is base freshness, which matters little on 2007-era laptops.

**v1's date is TBD (decided 2026-11-11):** a one-person project with no outside deadline. The train runs regardless; each release and feature drop ships what is ready.

### Requirements and performance targets

"Faster than stock" becomes numbers: every release must meet or beat the stock OLPC OS on the same laptop, measured by one script that runs on both. Baselines are from the 2026-11-09 recon (XO-1: OLPC OS 11.3, Sugar idle, ~48 h uptime); targets are proposals.

| Measure | XO-1 stock | XO-1 target | XO-4 stock | XO-4 target |
| --- | --- | --- | --- | --- |
| RAM in use, Sugar home view idle (MemTotal − free − cache) | about 123 MB of 231 MB | ≤ 100 MB | about 460 MB of 2 GB | ≤ 300 MB |
| Python startup, one run (stock: Python 2.7; ours: the session's Python 3) | 0.37 s | ≤ 0.30 s | 0.17 s | ≤ 0.15 s |
| Python loop, 1 million iterations | 10.8 s | ≤ 10.8 s (musl must not cost us) | 3.3 s | ≤ 3.3 s |
| sha256 of 64 MB | 12.8 s | ≤ 12.8 s | 2.0 s | ≤ 2.0 s |
| Power button to Sugar home view | not measured yet | stock − 25% | not measured yet | stock − 25% |
| Write activity: tap to typing | not measured yet | stock − 20% | not measured yet | stock − 20% |
| Battery, XIOX session in sunlight mono mode | not measured yet | ≥ stock | not measured yet | ≥ stock |

How the stock side is re-measured, and an honest account of what the recon numbers can and can't support: `docs/BASELINE.md`. Open: the three "not measured yet" baselines are taken on the stock OS at M1 (video of the screen plus serial timestamps) before our numbers are allowed to count.

**Functional requirements for the first release:** Sugar home view, Journal and the 10 WP-12 reference activities; switching to E16 and back; Wi-Fi with WPA2 (WPA3 if WP-HW2 passes); DCON backlight and sunlight mono mode; XIOX with the CoderBot preset; an update installed from a USB stick; recovery by pulling the card.

**How it's enforced:** `tools/xo-bench.sh` (to be written, from the recon's benchmark section) runs at every patch drop on the test bench. A drop that misses a target by more than 10% fails its gate.

### Users and use cases

Three kinds of people use a card, and the design rule is that each can do their job without being able to break the layer above them.

| Who | Does | Must never be able to |
| --- | --- | --- |
| Kid (6 to 14) | Sugar activities, the Journal, drives their robot through XIOX, reads offline content | lose their Journal by accident, get stuck in the desktop session, brick the laptop |
| Teacher or parent | hands out cards, pairs XOs with robots, installs updates from a USB stick or the classroom Pi, restores a broken card | need a terminal for any of that |
| Owner / maintainer | builds, signs and publishes releases, decides at gates | need more than about a day per patch drop |

**Use cases, in priority order:**

1. **Robot coding outdoors:** one XO per robot, the Pi's hotspot, CoderBot's Blockly editor through XIOX in xoom mode, sunlight mono mode on.
2. **Learning offline:** Sugar activities, Kiwix (offline Wikipedia) and RAGDOLL answers served by a classroom Pi, saved to the Journal.
3. **Everyday laptop:** the E16 desktop, a terminal, the web through XIOX.
4. **Collaboration (v0.2 and later):** two kids sharing an activity over the local network.

Open: is there a classroom-wide Pi (Kiwix, RAGDOLL, updates) in addition to each robot's Pi, or does each robot's Pi do everything? The update and data sections below assume an optional classroom Pi.

### Milestones to the first release

Seven milestones, each with a hardware exit test, move as fast as the hardware allows; the first release branch they make becomes the first train release.

**Where they stand at v0.1 (2026-12-24):** M0, M1 and M2 are done; M2b passed on memory, with
launch times against stock still to measure; M2a has its first numbers (December 6) and
waits on the everyday-tasks benchmark (`docs/BENCH-REALWORLD.md`); M2c, M3, M5 and M6 come after v0.1; M4 runs
NetworkManager with wpa_supplicant today (Wi-Fi joins from Sugar, K4).

1. **M0 Boot script:** `olpc.fth` picks the right kernel on both XOs. *Done on the XO-1, 2026-11-10.*
2. **M1 XO-1 boots:** our card to a shell, network and SSH (WP-HW3). *Done.*
3. **M2 Sugar on the XO-1:** home view and Journal; the WP-07 stack built. *Done.*
   **M2b Modern Sugar on the XO-1:** Sugar 0.122+ (Python 3 / GTK3, no OpenGL, the lean theme) reaches its home view
   on the XO-1 and is measured with the M2a protocol, on `fbdev` and on `geode`, beside 0.96.
   **Failure criteria** (fixed before results; thresholds set by the architect under the owner's delegation of 2026-12-07 (WORKPACKAGES rule 12), fixed now that the first modern numbers are coming):
   *hard failure*: no home view on the XO-1 after two serious attempts at each blocker (GObject introspection,
   GTK3 without OpenGL); *poor performance*, any of: idle used memory (with Telepathy) above **150 MB**, any swap
   used at idle, an activity like Write launching in more than **1.5x** stock's time. Failing means trimming
   first, then falling back to classic (section 1).
   *Result: memory passed, launch times not yet judged.* Modern Sugar reaches Home on the XO-1 with about 64 MB used
   at idle and no swap (2026-12-10, two clean boots of an early build). Launch times were never compared with
   stock's, so that criterion is open until the everyday-tasks benchmark. Modern Sugar ships in v0.1 on that basis.
   **M2a Recon parity:** our home view measured against the stock OS on the same XO-1, same protocol, medians of 3
   (`docs/BASELINE.md`). Memory and speed claims wait for it.
   **M2c XO-1 performance pass** (owner, 2026-12-09; WP-19): after v0.1 (both XOs, modern Sugar and its
   reference activities, Wi-Fi), an in-depth optimisation of the whole XO-1
   image, every change measured on the XO-1 with the M2a protocol and kept only if it wins.
4. **M3 XO-4 boots:** kernel bring-up, then Sugar on the XO-4.
5. **M4 Wi-Fi decided:** NetworkManager backend chosen, WP-HW2 verdict.
6. **M5 Robot outdoors:** XIOX CoderBot preset, range and battery measured.
7. **M6 Targets met:** bench numbers beat stock on both XOs.

The release branch in February 2027 also rebases onto Buildroot 2027.02 LTS and switches the card to the A/B layout, so both land well before shipping. Anything not done by the branch rides the next release.

### Scope

Two laptop models, one card, and the XO side of everything; anything that runs on a Pi belongs to its own project with a pinned interface.

| In | Out (for now) | Why out |
| --- | --- | --- |
| XO-1 and XO-4 Touch, tested | testing on the XO-1.5, XO-1.75 and XO-4 non-touch | no hardware to test on. The binaries are built for them from the start (section 1); only their kernels and card partitions are missing. The XO-1.75 is the cheapest to add (mainline board file exists). |
| Booting from the SD card | installing to internal NAND or eMMC | never write internal storage during development. Owner, 2026-12-20: "If we have a solid OS which meets or exceeds the quality of the original OS, we will experiment with using the onboard storage." Until then, and for each experiment after, only the owner says go |
| Modern Sugar (0.122+) and its GTK3 activities, classic Sugar 0.96.3 (frozen), 0.96-era activities, E16 | Browse and other WebKit activities | WebKit needs SSE2; the web is XIOX on every XO |
| XIOX front end and XO-side NX | the render host, CoderBot, Kiwix, RAGDOLL | their own projects; we pin one XIOX release per release |
| Pi hotspot recipe for testing | a full Pi image | belongs with the robot project |
| Wi-Fi client | Wi-Fi access point, mesh networking | mesh compiled out; AP not needed |
| Cameras | (deferred) | the XO-4's SIV120D has no mainline driver |

Adding a laptop model later is a release-level change (new board files, new partition pair), never a patch drop.

### Release engineering

Anyone with a Linux machine and the release's source archive can rebuild the exact image, without our build host and without an agent; every artifact is signed and every licence obligation is met by publishing source next to the image.

**Pinned inputs:** a Buildroot tag plus our patches, the kernel version, every package tarball by SHA-256 (already true), the XIOX release by version and checksum, and the build environment itself as a container image (`builder/Containerfile`, pinned base image by digest). One command builds everything: `./release.sh 2027.05.2`.

**Reproducibility check:** each patch drop is built twice, on the Pi 5 build host and on a cloud runner, with Buildroot's reproducible-build option on. The root filesystems must hash the same; a difference blocks the drop until it's explained.

**Artifacts of every release and patch drop:**

| Artifact | What | Signed |
| --- | --- | --- |
| `olpc-modern-<ver>-sd.img.xz` | full card image for new cards | yes |
| `olpc-modern-<ver>-xo1.bundle`, `-xo4.bundle` | update bundles for cards in use (see Updates) | yes |
| `olpc-modern-<ver>-source.tar` | complete corresponding source: Buildroot `legal-info`, the download cache, our trees, the builder container | checksum only |
| `SHA256SUMS` + signature | checksums of all of the above | yes |
| `sbom.json` | every package, version and licence | inside the signed checksums |
| `release-notes.md`, `test-report.md` | what changed, CVEs fixed (Buildroot `pkg-stats`), gate results |  |

**v0.1 exception (owner, 2026-12-22):** v0.1 ships with unsigned `SHA256SUMS` on the GitHub release (the owner has no signing key yet); signing starts with the first release after the owner has a key. **Keys:** one release signing key, held by the owner on a hardware token, with a second token in a safe place as backup. Agents never hold it: the pipeline prepares everything and the owner signs, which is the one human step per drop.

**Licences:** every image is published together with its full source (GPLv2 section 3(a)), so no written offer is needed. Each card's boot partition carries `LICENSES.txt` and a link to the source. The Marvell Wi-Fi firmware ships under its own redistribution licence (`LICENCE.Marvell` from linux-firmware), included on the card. Our own code is GPL-2.0-or-later with SPDX headers, checked in CI.

**Where releases live:** GitHub Releases for the files, plus a second mirror (archive.org or a university mirror) so a release outlives any one host.

### Development-only pieces (not in release images)

These exist for building and testing with agents, and a release image must not ship them. The release build
drops them (a `BR2_OLPC_DEVELOPMENT`-style switch, to be added with the A/B layout); until then this list is the
checklist (added 2026-12-06).

| Piece | Why it must go |
| --- | --- |
| Root shell on the USB serial cable (`xo-serial-console`, `xo-serial-shell`, its inittab line) | no password: anyone with a cable gets root |
| Root SSH by key from `\sshkeys.pub` on the boot partition (`S49sshkeys`) | anyone who can write the card gets root (release: off, or a teacher-controlled key) |
| `xo-lock`, `xo-sugar-chroot` | agent tooling (shared XO, USB-drive chroot) |
| `xo-kernel` trial machinery, extra `k<tag>` kernels, `S03xo-kernel` guard | kernel A/B testing; the release keeps only the release kernel and the O-key rescue |
| Kept system log on the card (`/etc/default/syslogd`) | keep, but review size and what it records (privacy: no Journal content, no Wi-Fi secrets) |
| Debug tools in test builds (`xwd`, `BR2_TARGET_ROOTFS_TAR`) | local build config only today; must never reach the release defconfig |

### Updates on the device

Each XO keeps two copies of its system (A and B) and installs a signed update into the one it isn't running. Holding the O game key at power-on boots the previous version, which is the stock OLPC firmware's own recovery gesture (the recon found `button-o game-key?` in the stock `olpc.fth`).

**Card layout v2 (first release; a release-level change):**

| # | Label | Size | Contents |
| --- | --- | --- | --- |
| 1 | XOBOOT, FAT32 | 256 MB | `olpc.fth`, `olpc-prev.fth`, kernels for both slots of both machines |
| 2 | xo1-a | 1.5 GB | XO-1 system, slot A (PARTUUID `-02`, as today) |
| 3 | xo4-a | 1.5 GB | XO-4 system, slot A (`-03`, as today) |
| 4 | extended |  | holds 5 to 7 |
| 5 | xo1-b | 1.5 GB | XO-1 system, slot B |
| 6 | xo4-b | 1.5 GB | XO-4 system, slot B |
| 7 | xo-home | rest, about 9.5 GB on 16 GB | shared `/home`, never touched by updates |

**How an update installs:**

1. An update bundle arrives (below). RAUC, Buildroot's update agent, checks its signature against the key on the card and refuses anything unsigned.
2. It writes the new system into the inactive slot and the matching kernel into `\boot\<slot>\`. The XO-4 gets a kernel whose appended device tree names the slot's root partition.
3. It renames `olpc.fth` to `olpc-prev.fth` and writes a new `olpc.fth` that boots the new slot. This is RAUC's custom boot backend: a short script of ours.
4. On the first boot of the new slot, a health check (Sugar or E16 reaches its home screen, Wi-Fi driver loaded) marks the slot good. If it fails, the XO puts `olpc-prev.fth` back and reboots into the old version by itself.
5. If the new kernel fails before Linux starts, the kid or teacher holds O at power-on. Every bundle has passed the hardware bench first, so this should be rare.

**Delivery, offline first (the same signed bundle every way):**

- **USB stick:** a teacher copies bundles to any stick; inserting it shows "An update is available: install now?" in Sugar.
- **Classroom or robot Pi:** serves a folder of bundles over HTTP; XOs check it when on AC power and idle.
- **Internet:** the same from GitHub Releases, for XOs that have it.

Installs run only on AC power and take a few minutes (about 1.5 GB written to the card). RAUC's adaptive mode can fetch only changed blocks over HTTP, which matters on a slow hotspot; it's an option to test, not a requirement.

Open: does the XO-4 firmware pass a command line that the kernel can merge with the appended device tree? If yes, one XO-4 kernel serves both slots.

### Provisioning and first boot

Every card leaves the writer identical; everything personal is created on the laptop at first boot, so one image serves a whole classroom.

**Card station:** a Pi 5 with a powered USB hub and four card readers runs `tools/card-station`: it writes the image to every card inserted, reads it back to verify the checksum, and lights an LED or prints a line per slot. A classroom set of 30 cards is about an hour of swapping.

**First boot, automatic:**

1. Grow `/home` to fill the card (today a manual `parted` step; it moves here once tested).
2. Create SSH host keys and a hostname `xo-<4 hex digits>` from the laptop's serial number.
3. Register the GConf schemas that were installed unregistered at build time.
4. Pick language and keyboard from the laptop's own manufacturing data (OLPC laptops carry keyboard and language tags in firmware), so a Spanish-keyboard XO comes up in Spanish without asking. Open: confirm which tags our two XOs carry.
5. Start Sugar's own intro: the kid picks a name and the XO colours.

**Pairing an XO with its robot (teacher, about a minute):** in Sugar's control panel, a "My robot" section lists the robot hotspots in range; pick one and type the code printed on the robot's sticker (its Wi-Fi passphrase). That saves the Wi-Fi connection and creates the XIOX CoderBot bookmark in one step. Secure-mode XIOX keys come from XIOX's own setup wizard.

**XO-1 only:** a sticker on each XO-1 reads "Esc, then `boot sd:\boot\olpc.fth`". A permanent firmware setting (SD card first, internal NAND as fallback) would remove the typing and is fully reversible from the `ok` prompt; that's the owner's decision. If WP-HW3 shows the slot can't be used after all, each XO-1 also gets a boot stick and the sticker says `boot u:`.

### Security, privacy and child safety

The XO is built to be boring to attack: nothing listens on the network by default, untrusted web code never runs on it (Chromium runs on the Pi), and it collects no personal data at all.

**v0.1 is different on purpose:** it's for enthusiasts, so SSH is on and root's password is the public `olpc`. What
follows is the design for cards that children use.

**Stance:** no accounts, no cloud, no telemetry, no analytics. Nothing leaves the XO unless a kid shares it on purpose. There's no default password anywhere: root is locked, and maintainer access is by key only.

| Threat | Exposure | Mitigation |
| --- | --- | --- |
| Someone on the hotspot watches or drives a kid's robot session | xoom mode is unencrypted on purpose | per-robot hotspot behind its passphrase; on-screen "not private" marker; secure mode one tap away |
| Network attack on the XO | none by default | SSH (Dropbear) is off on kids' cards; a `devmode` file on the boot partition turns it on, key-only |
| Malicious content in unmaintained libraries (Python 2, GTK2, C librsvg) | only trusted inputs: activity bundles and local files | the web is rendered on the Pi; no network service on the XO parses untrusted data; collaboration (v0.2) gets a security review before it ships, since it would be the first |
| Tampered update | bundles from sticks and Pis | every bundle signed; unsigned refused |
| Spectre-class CPU attacks | XO kernels run with mitigations off, for speed | acceptable because no untrusted code runs locally; revisit if that ever changes |
| Lost card | Journal readable on any computer | accepted: kids' schoolwork, no secrets, no credentials stored on the card |
| Anyone can boot their own system on the laptop | firmware security is off on both XOs | accepted; it's what lets us boot our card |

**Child safety on the web:** filtering belongs on the Pi, because that's where browsing happens. The hotspot recipe gets an optional family-safe DNS blocklist, and robot presets are allowlist-only (the CoderBot UI and nothing else).

**Every patch drop:** Buildroot's `pkg-stats` lists known CVEs per package; each one gets fixed, triaged as not reachable on an XO, or noted in the release notes.

### Data: /home, the Journal and backups

A kid's work lives only in the shared `/home` partition, which updates never touch, so the Journal follows the card: move a card from an XO-1 to an XO-4 and the same Journal opens.

**What's in `/home`:** the Sugar profile and Journal (`~/.sugar`: datastore files plus a Xapian index, which is portable between architectures and rebuilt from the files if damaged), GConf settings, XIOX bookmarks, the session choice.

**Migrations:** `/home` carries a format version. A new release migrates it on its first boot, and every migration must still be readable by the previous release (add first, remove one release later), so rolling back with the O key never strands a Journal.

**Backups, three levels:**

1. **Kid:** Sugar's Journal already copies entries to a USB stick.
2. **Teacher, opt-in per class:** each XO pushes its Journal to the classroom Pi when on AC power at night. The XO pushes, so nothing on it has to listen. One click on the Pi restores a Journal onto a fresh card.
3. **Card image:** a teacher can image a whole card on the card station before risky work.

**Keeping cards alive:** swap is zram (RAM), not the card; filesystems are mounted `noatime`; logs stay in RAM. Use industrial-grade cards like the owner's 16 GB ones. The XO warns in Sugar when `/home` is 90% full, and the bench log records card read errors so wear shows up before failure.

### Languages and accessibility

The first release ships Sugar's existing translations and the keyboards the XOs were built with; anything Sugar 0.96 already supports, we must not lose.

- **Languages:** all of Sugar 0.96's translation catalogues ship (they're small). Locale from the laptop's manufacturing data at first boot, changeable in the control panel. musl's locale support is limited (no full `LC_COLLATE`); test sorting and dates in Spanish, Arabic and Hindi at M6 before promising them.
- **Keyboards:** XKB layouts for every OLPC keyboard model, chosen from the firmware tag. Open: list which OLPC keyboard models exist in the owner's fleet.
- **Scripts:** fonts for Latin, Arabic, Devanagari and Cyrillic in the image (DejaVu plus Noto subsets, about 20 MB budget); right-to-left layout checked in Sugar's home view and the Journal.
- **Input methods:** one working input method for a non-Latin script in Sugar (the same bar as the XWEETX gate).
- **Accessibility:** Sugar's built-in options (contrast, zoom, keyboard-only use, sticky keys) must work; sunlight mono mode doubles as a high-contrast mode. Screen reading is out of scope for the first release; Sugar 0.96's support is minimal.

**Gate:** a release can't drop a language or keyboard that the previous release had.

### Support and recovery

Every failure has a fix a teacher can do without a computer, in this order, and every step down the ladder keeps the kid's Journal.

1. **Restart** the XO.
2. **Hold O at power-on:** the previous version boots.
3. **Pull the card:** the stock OLPC OS boots from internal storage, untouched.
4. **Rewrite the card** at the card station, then restore the Journal from the classroom Pi backup.

**Problem reports:** a "Save a problem report" button in Sugar's control panel writes one file (versions, kernel log, crash logs kept by pstore, recent bench health) to a USB stick or the Journal. It is never uploaded by itself. The teacher attaches it to a GitHub issue from a template.

**Documentation, three audiences:**

| Guide | For | Form |
| --- | --- | --- |
| Kid's card | kids | one picture page: power, the O key, where the Journal is |
| Teacher guide | teachers and parents | two printed pages plus a Help activity on the XO: cards, pairing, updates, the recovery ladder |
| Maintainer runbooks | the owner, or whoever inherits the project | `docs/runbooks/`: patch drop, release, key rotation, hardware bench, adding a laptop model; each is a checklist that the automation follows too |

**Issue triage:** GitHub issues with templates and labels per area. Every issue lands on a patch-drop milestone or is closed with a reason; nothing waits more than one cycle without an answer.

### Running itself

A patch drop is a scheduled pipeline that ends in a one-page report and a signature: when every gate is green, the owner's whole job is about 30 minutes of reading and one touch of the signing token.

**The patch-drop pipeline** (starts by itself on the first Tuesday of February, May, August and November):

1. **Bump:** the newest Buildroot LTS point release, the newest kernel stable in our series, our carried patches rebased. A bot opens the change as a pull request.
2. **Build twice** (Pi 5 build host and a cloud runner) and compare hashes.
   *(Since 2026-12-30 the gates of steps 3 to 5 run through one door, the release battery: [`tools/battery/`](../tools/battery/README.md).)*
3. **Static gates:** parity, Buildroot and kernel config checks (current kernel and the next longterm), CPU-feature check on every binary, CVE diff, licence headers.
4. **QEMU gates:** both boards boot, all services start, the Journal conformance suite passes.
5. **Hardware bench:** both real XOs boot the new card, run `xo-bench.sh` against the targets, join the bench hotspot, install the drop as an update from the previous drop, and roll back once (by failing the health check on purpose).
6. **Report:** release notes and a test report, posted as an issue: "2027.05.2 is ready to sign".
7. **Owner signs,** or says no. Signing publishes to GitHub Releases and the mirror; classroom Pis pick it up from there.

If a gate fails, the agent tries to fix it within the work-package rules for up to a week. If it can't, the drop is skipped and the report says why.

**Standing jobs between drops:**

| Job | How often | Watches for |
| --- | --- | --- |
| Tracking build (WP-11) | weekly | the next longterm kernel and Buildroot's next release still build and boot in QEMU |
| Upstream watch | weekly | removals that hit us (drivers, Buildroot packages), libertas-dev traffic, new CVEs in our packages |
| Download-cache mirror | monthly | every source tarball we use is mirrored, so a vanished upstream can't break a rebuild |
| Bench health | weekly | the bench XOs still boot, the cards still read cleanly |

**What wakes a human:** a gate the agent couldn't fix, a critical CVE in something reachable on an XO, an upstream removal that affects us, anything touching the signing keys, the feature review every 12 months, and the release branch every 24 months.

**The hardware bench:** the owner's two XOs, a Pi 5 running the serial broker and the bench hotspot, an SD multiplexer per XO (for example SDWire) so the Pi can write a card and hand it to the laptop with no hands, and switchable power for the chargers. Open: does an XO power on by itself when AC is applied with no battery? If not, a person presses two power buttons at each drop.

**Agents are optional:** the pipeline follows the runbooks in `docs/runbooks/`, which are written for people. Scheduled tasks hand them to whichever agent is set up (Hermes, Claude or another); with none, a person runs the same checklist.

### Upstream watch and carried patches

Everything we carry that upstream doesn't is a recurring cost per patch drop, so the list is kept short, each item has an owner and an exit plan, and upstreaming is preferred over carrying.

| We carry | Why | Exit plan |
| --- | --- | --- |
| OLPC DCON driver (`package/olpc-dcon`) | removed upstream in 6.13; never supported the XO-4 | offer it back upstream as a maintained driver once it runs on both XOs |
| HGPK touchpad driver (from 7.x on) | removed upstream in 7.3 | carry as a patch; small and stable |
| Python 2.7 and the GTK2 stack (20 recipes) | Buildroot dropped them | frozen: carried only as the classic fallback and for unported 0.96-era activities; dropped when M2b passes and those activities have a home. The biggest single cost |
| C librsvg 2.40 and libcroco | Buildroot's librsvg needs Rust | carried; small |
| Buildroot patch for the PJ4 (Thumb-2 + NEON) | Buildroot doesn't know the MMP3's CPU features | send upstream; likely accepted |
| XO-4 board device tree | no mainline XO-4 board file | send upstream once it boots |
| libertas / libertas\_tf | upstream but orphaned | owner reports real use to libertas-dev; consider volunteering as maintainer |

**Rule for new carries:** anything added to this table needs a reason and an exit plan, reviewed at the release branch.

**Red flags the weekly watch looks for:** a MAINTAINERS change to Orphan or removal for any driver we use; Buildroot removing a package we depend on; a deprecation of i586 or of ARMv7 high memory in the kernel. Any of these opens an issue at once.

### Collaboration (v0.2)

**Owner, 2026-12-22: "I would love to get activity sharing built. It's a selling point."** Target: **v0.2's headline**, proven between two real XO-1s first (A-190: D85 design, N46 two-VM proof, K30 two XOs). Before that, this section only fixed the questions the design has to answer.

- **Transport:** Sugar (0.96 and modern alike) shares through Telepathy (Salut for the local network, Gabble with a Jabber server). Revive that as-is, or replace it with something smaller that speaks the same activity interface (WP-12)?
- **Discovery:** mDNS on the robot or classroom hotspot. Does every XO see every other on a classroom Pi, while each robot hotspot stays private?
- **Security:** this is the first network-facing code on the XO; on modern Sugar it runs on Python 3 (on classic, Python 2). It needs a threat review and probably a sandboxed helper process before it ships.
- **Cost:** packaged since 2026-12-06: telepathy-glib 0.18.2, Mission Control 5.12.3, Salut 0.8.1 and Avahi, plus the Python 2 bindings for classic; modern Sugar reaches Telepathy through GObject introspection. Gabble (Jabber) was packaged on 2026-12-13 (B6, the v02chat flavour), so the whole stack already ships in the v0.1 image, untested between two XOs.

Decision needed before the release that carries it branches, so the design lands in a release rather than a patch drop.

### End of life and the archive

The project ends on purpose, not by neglect: retirement of a laptop model has written triggers, a final release with a long tail, and an archive that can rebuild every release for at least ten years.

**Triggers for retiring a laptop model** (any one, confirmed at a release branch):

- No longterm kernel or Buildroot LTS still supports its CPU (for the XO-1: if i586 follows i486 out of the kernel; for the XO-4: if ARMv7 high-memory support goes).
- A carried patch grows past what one person can maintain in a patch drop.
- No working test hardware left on the bench.

**Retiring a model:**

1. Announce at a release branch: the release after next is the last for that model.
2. That last release gets patch drops for its normal life plus one extra year, kernel permitting.
3. The final drop includes a "Save my Journal" step that copies every Journal to a USB stick in a format any computer can open (files plus an index page).
4. The model's cards keep working forever; they just stop getting updates.

**The archive (start now, not at the end):** every release's source archive, the download cache, the builder container image, the signing public key and the runbooks, stored in two places that don't depend on GitHub (for example archive.org and a university mirror). A yearly test rebuilds the oldest supported release from the archive alone, with the network cut off.

**Handing the project on:** the runbooks, the bench and the keys are the whole project. Transfer means: hand over the hardware token (or rotate to a new key, announced in a signed release), add a GitHub owner, and give the new maintainer one patch drop run side by side.

**Hardware at end of life:** XO batteries go to battery recycling, never household waste; laptops go to a refurbisher or e-waste recycler, with the cards wiped or given to the kids.
