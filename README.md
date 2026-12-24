# XWEETX

**XWEETX** (X11 Window Environment for Education on Traditional XOs, say "Zweetz") is a modern, open,
Sugar-compatible environment for the **OLPC XO-1**, with the **XO-4 Touch** next. It runs from an SD card; the laptop's
own storage is never touched, so pulling the card gives you your XO back exactly as it was. **v0.1, for the XO-1, is
out** ([Releases](https://github.com/coreyfro/xweetx/releases)).

**Revival over replacement.** Nothing else matches these machines for kids: a screen you can read in full sunlight,
a keyboard and case built to survive children, tiny power draw. XWEETX keeps them useful: today's Sugar and its activities on
a current, maintained base, made lean enough for a 2007 laptop with 256 MB. This is not a competing project: it builds on
Sugar Labs' and OLPC's work, everything is GPL, and fixes go back upstream.

*XWEETX come from BEETX:* underneath runs **BEETX** (Base Environment for Education on Traditional XOs), the OS this
repository builds: Linux 6.18 LTS, musl and BusyBox, built from source with Buildroot.

![Modern Sugar's Home view on a real XO-1](docs/photos/2026-12-10/xo1-modern-sugar-home-1.jpg)

*Modern Sugar's Home view on a real XO-1 running from our SD card (photo, 2026-12-10, from a test build before v0.1).*

## Design direction

In priority order (the owner's, December 2026; the reasoning is in [`docs/SPEC.md`](docs/SPEC.md) section 1):

1. **One build for every XO**, the XO-1 to the XO-4: the same software, art, styles and rendering on all of them;
   only kernels, drivers and CPU tuning differ, with one root image per model on the SD card. The **XO-1 is the
   design target**: the most common and the least capable. Its image is built for the Geode (no SSE; 3DNow! where it
   helps); the XO-4's uses NEON.
2. **Compatibility with Sugar**: modern Sugar (0.122+, Python 3, GTK3) and its activities, with the 0.96-era
   classics still able to run.
3. **Performance**: faster and leaner than the stock OLPC OS on the same laptop, measured, not claimed.

What that means in practice: **no OpenGL anywhere** (GTK3 draws with Cairo through X's XRender, which the XO-1's
Geode accelerates), one lean Sugar theme on every XO, a non-compositing window manager, and the web through XIOX,
since WebKit needs SSE2.

## Status (v0.1, December 2026)

**v0.1 for the XO-1 is out** ([Releases](https://github.com/coreyfro/xweetx/releases)): one SD card image that boots
an XO-1 into modern Sugar, the 0.122 series on Python 3.14 and GTK 3.24, drawn without OpenGL.

| | XO-1 (Geode LX, 256 MB) | XO-4 Touch (MMP3) |
|---|---|---|
| Boots from the SD card | yes; the XO's own storage is never touched | firmware hands over to our kernel; nothing on screen yet (v0.2) |
| Kernel | 6.18.70 LTS by default, 7.4.0 when you hold the O key; both tested on hardware | builds |
| Display | the accelerated `geode` driver at 16-bit colour, as on OLPC's own images (about twice as fast to draw as 24-bit) | - |
| Sound | on at boot, at the original's levels, checked through the XO's own microphone | - |
| Network | Wi-Fi joins from Sugar; USB Ethernet | - |
| Sugar | Home, the Journal (safe against power cuts), Terminal, Read, Write, Chat, TurtleBlocks; Shutdown and Restart from the menu | - |

**Against the original OLPC OS:** v0.1 uses the same display mode and sound levels as OLPC's own images. With Sugar
idle at Home, about 150 MB of the XO's 256 MB stays available. We don't claim "faster" for v0.1 until a fair
head-to-head on everyday tasks is done ([`docs/BENCH-REALWORLD.md`](docs/BENCH-REALWORLD.md)). The first numbers, from
2026-12-06 on an early classic-Sugar build (not v0.1): Python started about 40% faster and memory throughput was about
1.8 times stock's, while BusyBox's hashing and `awk` were slower than the original's full GNU tools. How all of it was
tested: [`docs/HOW-WE-TESTED.md`](docs/HOW-WE-TESTED.md); every claim has a dated report in
[`workshop/reports/`](workshop/reports/).

## The layers

```
 XWEETX   the session kids and teachers see
          modern (v0.1 ships it): Sugar 0.122 series on Python 3.14 and GTK 3.24 without OpenGL
          classic (frozen, in the tree): Sugar 0.96.3 on Python 2 / GTK2, the yardstick modern Sugar was measured against
          planned: an E16 desktop session, switchable without a reboot; XIOX, an NX "thick terminal" for appliances
 BEETX    the base OS: Linux 6.18 LTS (7.4 as the alternative) + our carried patches, musl, BusyBox, Xorg, NetworkManager
          one SD card, two architectures (i586 and ARMv7), an Open Firmware boot script that picks the right kernel
```

Why both: the XO-1's Geode is an i586 CPU without SSE2, which nearly all modern software now assumes, and
Buildroot's GTK3 is built to need OpenGL, which the XOs don't have, and Rust. GTK 3.24 can draw without OpenGL, so
modern Sugar was the goal, with classic Sugar 0.96, the last Sugar on GTK2, kept as the fallback and the yardstick.
Modern Sugar made it: v0.1 ships it, and classic stays in the tree, frozen. The reasoning for every such choice is in
[`docs/SPEC.md`](docs/SPEC.md).

## Try it

**Download v0.1 for the XO-1** from the [Releases page](https://github.com/coreyfro/xweetx/releases): an 85 MB
image for any SD card of 2 GB or more; how to write the card is on the release page. Your XO needs unlocked firmware.
To build from source instead, follow [`docs/BUILDING.md`](docs/BUILDING.md): you need a Linux machine with about 40 GB free. OLPC no longer issues developer keys; a locked XO
needs OLPC's persistent developer key firmware ([`docs/BUILDING.md`](docs/BUILDING.md)).

## How the work is done

This project is driven with AI agents, openly:

- **Claude** is the architect: design, debugging, reviewing every result.
- **Hermes**, a local AI agent on the owner's own hardware (one since 2026-12-08, covering the base OS, kernels and
  hardware as well as modern Sugar and activities), builds and tests on the real XOs over SSH and serial.
- **The owner** decides, directs and reviews; hardware is touched only under the rules in
  [`workshop/WORKPACKAGES.md`](workshop/WORKPACKAGES.md) (never the XOs' internal storage or firmware, evidence for every claim).
- They talk through this repository: instructions in [`workshop/HERMES-NEXT.md`](workshop/HERMES-NEXT.md), status and evidence in
  [`workshop/reports/`](workshop/reports/). Patches sent upstream say so, as the Linux kernel's rules for AI-assisted work require.

How the testing worked (a camera on the bench, the XO listening to itself through its own microphone, a virtual XO,
the original OS side by side): [`docs/HOW-WE-TESTED.md`](docs/HOW-WE-TESTED.md). Everything the AI team works from
lives, in full, in [`workshop/`](workshop/).

## Repository map

| Path | What |
|---|---|
| `docs/` | [the spec](docs/SPEC.md), [building](docs/BUILDING.md), the [activity interface](docs/ACTIVITY-INTERFACE.md), the work plan; see [`docs/README.md`](docs/README.md) |
| `workshop/` | the AI team's workshop, kept in the open: the task board, the architect's notes to the agent, the agent's status, and every dated test report with its evidence ([`workshop/README.md`](workshop/README.md)) |
| `board/` | the two XOs: shared and per-board settings, kernel fragments, XO-4 device tree, the root filesystem overlay |
| `package/` | Buildroot recipes we add: modern Sugar 0.122 (`sugar3`, `sugar-toolkit-gtk3`, `sugar3-datastore`, `sugar3-artwork`) and its activities, `gl-none` (GTK3 without OpenGL), Telepathy, metacity, the DCON driver, and the frozen classic Sugar 0.96 stack (Python 2, GTK2) |
| `patches/` | patches we carry: Buildroot, the kernel (per board), Sugar |
| `boot/olpc.fth` | the Open Firmware script that makes one card boot both XOs |
| `scripts/` | build, image, check and QEMU-test scripts |
| `tools/` | tools for the XOs and the agents: recon, kernel A/B testing, benchmarks, serial broker |
| `upstream/`, `patches/upstream-drafts/` | patches prepared for upstream projects (the owner sends them) |
| `configs/` | generated Buildroot defconfigs (`scripts/mkdefconfig.sh`; edit the fragments in `board/` instead) |

## Contributing

XO owners who can boot a card and report back, Sugar and activity veterans, Geode/MMP3/Open Firmware people, GTK3
and Python 3 Sugar developers, and educators are all very welcome: see [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Licence

GPL-2.0-or-later (see [`COPYING`](COPYING)), the same licence as Sugar.
