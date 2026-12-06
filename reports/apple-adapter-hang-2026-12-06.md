# XO-1: Apple USB-Ethernet adapter recurring `-110` hangs + one unexplained downtime

**Date:** 2026-12-06 (UTC times below are derived from `dmesg` timestamps + `uptime`)
**Agent:** Hermes (systems role). **Device:** XO-1 at 192.168.3.x, kernel `6.18.60-olpcmodern-k618d`.
**Status:** evidence only — nothing fixed, nothing rebooted by me.

## Summary

The Apple USB-Ethernet adapter (Apple A1277, ASIX AX88772A, `05ac:1402`, driver `asix`,
interface `enp0s15f5u3`, address .152) stopped answering USB transactions with `-110`
(ETIMEDOUT) **twice on two consecutive boots**, ~15 min apart in wall-clock. Each time the
kernel logged the same contained `WARNING` in the PHY state machine and the interface went
`Link is Down`, killing .152. Between the first hang and the reboot the XO went unreachable;
`/root/crash.txt` exists but is **empty**, there is **no pstore/ramoops**, and **no mechanism
in the tree writes that file** — so whether that downtime was a crash or a manual power-cycle
is **unresolved**. The XO itself stayed healthy and reachable via the Pegasus adapter (.118)
throughout. Separately, the USB drive the owner is inserting **never enumerates** (no
`/dev/sd?`, no storage device in `lsusb`, no USB enumeration events in `dmesg`).

The repeated `-110` on the Apple adapter is the **power-problem signal** the owner asked me to
watch for. Two occurrences on two boots is a pattern, not a one-off.

## Hardware

| role | chip / id | driver | iface | addr |
|---|---|---|---|---|
| access eth | Apple A1277, ASIX AX88772A, `05ac:1402` | `asix` | `enp0s15f5u3` (EHCI bus 1-3) | .152 |
| eth under test | SMC2208 / ADM8513, `07a6:8513` | `pegasus` | `enp0s15f4u4` (OHCI bus 2-3) | .118 |
| wifi | Marvell, `1286:2001` | `usb8xxx` | `wlp0s15f5u1` | — |
| debug UART | FTDI, `0403:6001` | `ftdi_sio` | — | — |

## Timeline

**Boot A — bootid `d3bc2eca-ebc2-4751-a116-24b132c3ed66`** (up since ~01:21, the final
reboot of the 20261206T0112Z A/B run):

- ~02:37:51 (t=4611 s) — `asix enp0s15f5u3: Failed to write reg index 0x0000: -110`, then
  `Failed to enable hardware MII access`, then the PHY `WARNING` (below), then `Link is Down`.
  .152 stops answering. **The XO keeps running** — I SSH'd it successfully after this.
- 02:41 — `/root/crash.txt` appears (0 bytes). My SSH still worked.
- 02:42:48 — "No route to host" from the Pi; the XO is gone.
- ~02:43 — the XO comes back (owner reports it "rebooted"; manual power-cycle vs. crash is
  **not determinable** from the evidence — see below).

**Boot B — bootid `5aaaae7a-9ff4-4fb0-8565-1173f15ce6f8`** (up since ~02:43):

- boot — `asix enp0s15f5u3` comes up clean, `Link is Up - 100Mbps/Full` (t≈22 s). .152 works.
- ~02:53 (t=625 s) — **the same hang recurs**: `asix enp0s15f5u3: Failed to read reg index
  0x0000: -110`, the identical PHY `WARNING`, then `Link is Down`. .152 dead again.
- 03:06 — XO healthy via Pegasus (.118), uptime 22 min, load ~0. The Apple adapter is still
  present in `lsusb` but its link is down. **The USB drive is still not detected.**

## dmesg evidence

Both hangs produce the same trace. Boot A (t=4611) and Boot B (t=625):

```
[  625.287073] asix 1-3:1.0 enp0s15f5u3: Failed to read reg index 0x0000: -110
[  625.305964] ------------[ cut here ]------------
[  625.322620] phy_check_link_status+0x0/0xd4: returned: -110
[  625.340768] WARNING: CPU: 0 PID: 354 at drivers/net/phy/phy.c:1346 _phy_state_machine+0x82/0x40c
[  625.362802] Modules linked in: olpc_dcon(O) usb8xxx libertas
[  625.381702] CPU: 0 UID: 0 PID: 354 Comm: kworker/0:0 Tainted: G           O        6.18.60-olpcmodern-k618d #1 NONE
[  625.434338] Hardware name: OLPC XO/XO, BIOS OLPC Ver 1.00.01 06/11/2014
[  625.454060] Workqueue: events_power_efficient phy_state_machine
...
[  625.845386] asix 1-3:1.0 enp0s15f5u3: Link is Down
```

Boot A's first hang was `Failed to write reg index 0x0000: -110` (vs. Boot B's *read*), then
the same `phy.c:1346 _phy_state_machine` WARNING and `Link is Down`. `-110` is ETIMEDOUT: the
adapter stopped completing USB transactions. A pulled Ethernet cable would **not** cause USB
register timeouts (USB and the RJ45 link are separate), so this is a USB-device/power fault,
not a cable pull.

## crash.txt / no crash record

- `/root/crash.txt` is **0 bytes**, mtime 02:41 (Boot A, minutes before it went unreachable).
- **No mechanism writes it:** nothing in the xweetx tree, `/etc/init.d`, `/etc/profile.d`, or
  `/root/*.sh` references `crash.txt`; `/root/.ash_history` is stale (Nov 13, 5 bytes).
- **No pstore/ramoops:** `/sys/fs/pstore/` is empty and the kernel has no ramoops backend, so
  no post-mortem of Boot A survives regardless.
- Therefore Boot A's downtime cannot be classified as crash vs. manual power-cycle from the
  device side. (The owner reported "rebooted"; if that was a manual power-cycle, there may be
  no crash to explain. If the XO died on its own, a kernel that vanishes with no trace —
  coinciding with a USB plug-in and an Apple-adapter `-110` — is worth the architect's look.)

## USB drive not detected (blocker for the Sugar session)

Across Boot A and Boot B, and through the owner's reseating into the Pegasus port: **no
`/dev/sd?`**, **no storage device in `lsusb`** (only the four devices in the table), and **no
USB enumeration events in `dmesg`** since boot. The drive never registers at all. That is
hardware-level (drive, port, contact, or power), not reachable from software.

## Assessment (hypothesis — not confirmed)

The XO-1's USB power may be too weak or too noisy to stably run two USB-Ethernet dongles plus
a flash drive. Supporting it: the Apple adapter's USB interface times out (`-110`) on two
consecutive boots while the drive also fails to enumerate; both hangs are contained (the XO
survives), which is typical of a device losing power rather than a kernel bug. **Not proven** —
no over-current messages appear in `dmesg`, and there is no instrumented power measurement.
If the `-110` recurs while the drive is plugged in (as the owner suspects), that strengthens the
power reading; a powered USB hub would be the clean test.

## Open questions for the architect

1. Was Boot A's downtime a manual power-cycle or an unexplained death? (Determines whether a
   kernel-stability item exists.)
2. What is `/root/crash.txt` for, if anything? (Empty; no writer in the tree.)
3. Is the recurring Apple `-110` + non-enumerating drive acceptable to keep debugging on this
   hardware, or should the session move to a powered hub / a different dongle (per the WP-11
   decision rule) before the first real Sugar session?
