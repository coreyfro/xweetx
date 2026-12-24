# XWEETX

**XWEETX** (X11 Window Environment for Education on Traditional XOs, say "Zweetz") is a modern, open,
Sugar-compatible environment for the **OLPC XO-1** and **XO-4 Touch**. One SD card boots both laptops; their own
storage is never touched, so pulling the card gives you your XO back exactly as it was.

**Revival over replacement.** Nothing else matches these machines for kids: a screen you can read in full sunlight,
a keyboard and case built to survive children, tiny power draw. XWEETX keeps them useful: today's Sugar and its activities on
a current, maintained base, made lean enough for a 2007 laptop with 256 MB. This is not a competing project: it builds on
Sugar Labs' and OLPC's work, everything is GPL, and fixes go back upstream.

*XWEETX come from BEETX:* underneath runs **BEETX** (Base Environment for Education on Traditional XOs), the OS this
repository builds: Linux 6.18 LTS, musl and BusyBox, built from source with Buildroot. That's the part that works
today, and the part developers will want to look at first.

![Sugar 0.96 on a real XO-1](workshop/reports/sugar-first-run-xo1-photo-2026-12-06.jpg)

*Sugar 0.96 on a real XO-1 running BEETX (photo, 2026-12-06): the first-run "choose your colours" screen, from a test
build.*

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

## Status (December 2026)

| | XO-1 (Geode LX, 256 MB) | XO-4 Touch (MMP3) |
|---|---|---|
| Boots from the SD card | yes (`ok boot sd:\boot\olpc.fth`) | firmware finds the card; Linux not up yet |
| Kernel | 6.18.66 LTS (7.3 also runs) | builds; bring-up in progress |
| Network | USB Ethernet; Wi-Fi interface comes up | - |
| SSH, display controller (DCON), time sync, reboot | yes | - |
| X | yes, unaccelerated (`fbdev`); the accelerated `geode` driver is next | - |
| Modern Sugar (the focus) | GTK3 runs without OpenGL (tested on a PC, not yet on an XO); the Python 3 / GTK3 stack is cross-building for the XO-1 | - |
| Classic Sugar 0.96 (frozen) | starts and draws on the XO-1's screen; first-run screen (not yet the home view) | - |

Early numbers against the stock OLPC OS (11.3, Sugar 0.94) on the same XO-1: Python starts ~40% faster, memory throughput is
~1.8x; BusyBox's hashing and `awk` are slower than stock's full tools. Memory with Sugar idle is not yet a
fair comparison (ours: the first-run screen minutes after boot; stock: Sugar idle after two days up), and gets
measured properly once Sugar reaches its home view. Every claim above has a dated report with
its evidence in [`workshop/reports/`](workshop/reports/).

## The layers

```
 XWEETX   the session kids and teachers see
          modern (the focus): Sugar 0.122+ on Python 3 and GTK3 without OpenGL. Not built yet.
          classic (runs today, frozen): Sugar 0.96.3 on Python 2 / GTK2, the yardstick and the fallback
          also: an E16 desktop session, switchable without a reboot; XIOX, an NX "thick terminal" for appliances
 BEETX    the base OS: Linux 6.18 LTS + our carried patches, musl, BusyBox, Xorg, NetworkManager
          one SD card, two architectures (i586 and ARMv7), an Open Firmware boot script that picks the right kernel
```

Why both: the XO-1's Geode is an i586 CPU without SSE2, which nearly all modern software now assumes, and
Buildroot's GTK3 is built to need OpenGL and Rust, which the XO-1 lacks. GTK 3.24 can draw without OpenGL, so
modern Sugar is the goal; whether it is fast enough on 256 MB is measured against classic Sugar 0.96, the last Sugar
on GTK2, with failure criteria written down in advance. The reasoning for every such choice is in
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
| `package/` | Buildroot recipes we add: `gl-none` (GTK3 without OpenGL), Telepathy, metacity, the DCON driver, the classic Sugar 0.96 stack (Python 2, GTK2, ...) |
| `patches/` | patches we carry: Buildroot, the kernel (per board), Sugar |
| `boot/olpc.fth` | the Open Firmware script that makes one card boot both XOs |
| `scripts/` | build, image, check and QEMU-test scripts |
| `tools/` | tools for the XOs and the agents: recon, kernel A/B testing, benchmarks, serial broker |
| `upstream/` | patches prepared for upstream projects |
| `configs/` | generated Buildroot defconfigs (`scripts/mkdefconfig.sh`; edit the fragments in `board/` instead) |

## Contributing

XO owners who can boot a card and report back, Sugar and activity veterans, Geode/MMP3/Open Firmware people, GTK3
and Python 3 Sugar developers, and educators are all very welcome: see [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Licence

GPL-2.0-or-later (see [`COPYING`](COPYING)), the same licence as Sugar.
