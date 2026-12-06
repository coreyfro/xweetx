# XO-1: Apple USB-Ethernet adapter `-110` hangs + a crash — power instability when the USB drive is plugged in

**Date:** 2026-12-06 (UTC times derived from `dmesg` timestamps + `uptime`)
**Agent:** Hermes (systems role). **Device:** XO-1 at 192.168.3.x, kernel `6.18.60-olpcmodern-k618d`.
**Status:** evidence only — nothing fixed, nothing rebooted by me. Owner clarifications folded in.

## Summary

The Apple USB-Ethernet adapter (Apple A1277, ASIX AX88772A, `05ac:1402`, driver `asix`,
interface `enp0s15f5u3`, address .152) stopped answering USB transactions with `-110`
(ETIMEDOUT) **twice on two consecutive boots** (~02:37 and ~02:53), each time with the same
contained PHY `WARNING` and `Link is Down`.

**Owner clarifications:**

- The ~02:42 downtime was a **manual power-cycle**, not a crash, and `/root/crash.txt` was the
  owner's own unsynced `dmesg > crash.txt` (contents lost in the power cycle). **No kernel
  crash there.**
- The owner then reports the XO **crashed again at ~03:07** — the outage I observed with both
  network paths dead *and* the serial console silent/unresponsive to a wake. No crash record
  survives (no pstore/ramoops). The owner has since **cleanly rebooted** the XO.

The common thread is **power instability around USB-drive plug-in**: the `-110` hangs and the
crash line up with drive plug-in events. The USB drive, which never enumerated on earlier
boots, is **now detected** (Kingston DataTraveler 3.0, 31 GB, `/dev/sda`) after the clean
reboot, and the Apple adapter has recovered.

## Timeline

**Boot A — bootid `d3bc2eca-ebc2-4751-a116-24b132c3ed66`** (up since ~01:21, the final reboot
of the 20261206T0112Z A/B run):

- ~02:37:51 (t=4611 s) — `asix enp0s15f5u3: Failed to write reg index 0x0000: -110`, then
  `Failed to enable hardware MII access`, then the PHY `WARNING` (below), then `Link is Down`.
  .152 stops answering. **The XO keeps running** — I SSH'd it successfully after this. Most
  likely the power dip from the drive being plugged in.
- 02:41 — the owner runs `dmesg > /root/crash.txt` by hand to keep a copy of the kernel log;
  it is unsynced, so the power cycle later drops the contents (the file is 0 bytes now).
- ~02:42 — the XO goes unreachable ("No route to host" from the Pi).
- ~02:43 — the owner **power-cycles the XO by hand** (confirmed; not a crash).

**Boot B — bootid `5aaaae7a-9ff4-4fb0-8565-1173f15ce6f8`** (up since ~02:43):

- boot — `asix enp0s15f5u3` comes up clean, `Link is Up - 100Mbps/Full` (t≈22 s). .152 works.
- ~02:53 (t=625 s) — **the same hang recurs**: `asix enp0s15f5u3: Failed to read reg index
  0x0000: -110`, the identical PHY `WARNING`, then `Link is Down`. .152 dead again.
- 03:06 — XO healthy via Pegasus (.118), uptime 22 min, load ~0. Drive still not detected.
- ~03:07 — **the XO crashes** (owner-confirmed). From the Pi I see both network paths dead and
  **no ARP for either adapter MAC**; the serial console (WP-04 broker on the FTDI DCSD UART) is
  silent and does not answer a carriage-return wake. No crash record survives.

**Boot C — bootid `14aba05c-8360-48c8-b7b6-def2c60f416f`** (clean reboot, up since ~03:27):

- asix/Apple **recovers** — `Link is Up - 100Mbps/Full`, .152 working (it is the access path now).
- **USB drive detected** (see below). Pegasus adapter is unplugged, so .118 is dark.
- `xo-lock show`: free. Kernel k618d. **No Apple `-110` since this boot.**

## dmesg evidence

Both `-110` hangs produce the same trace. Boot A (t=4611) and Boot B (t=625):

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

## The USB drive — now detected (was the blocker)

On Boots A and B the drive never enumerated (no `/dev/sd?`, no storage in `lsusb`, no USB
enumeration events). After the clean reboot (Boot C) it comes up cleanly:

```
[    3.476054] usb-storage 1-4:1.0: USB Mass Storage device detected
[    4.503767] scsi 0:0:0:0: Direct-Access     Kingston DataTraveler 3.0 0000 PQ: 0 ANSI: 4
[    4.547100] sd 0:0:0:0: [sda] 60538881 512-byte logical blocks: (31.0 GB/28.9 GiB)
[    4.568428] sd 0:0:0:0: [sda] Write Protect is off
[    5.209599]  sda: sda1
[    5.216681] sd 0:0:0:0: [sda] Attached SCSI removable disk
```

- Device **`/dev/sda`** (one partition `/dev/sda1`), **Kingston DataTraveler 3.0** (`0951:1666`),
  **31.0 GB / 28.9 GiB** (60,538,881 × 512 B), write-protect off.
- On EHCI port **`1-4`**, negotiated **480 Mbps** (USB 2.0 high-speed — the XO-1 has no USB 3).
- **No Apple `-110` since this boot** — asix is stable with the drive plugged in. The only
  `-110` in dmesg is a benign `usb8xxx` Marvell-*wifi* `PREP_CMD` timeout at t=29 s (a different
  device, seen at boot before too), not the Apple-adapter power signal.

## crash.txt — explained by the owner

- The owner created `/root/crash.txt` by hand with `dmesg > /root/crash.txt`, to keep a copy of
  the kernel log across the power cycle.
- It was **not synced**, so the power cycle lost the contents — the file is 0 bytes.
- The ~02:42 downtime was the owner's **manual power-cycle**, not a crash.
- My earlier "no mechanism in the tree writes it" finding was correct: it was the owner's manual
  command, not anything shipped in xweetx. (The separate ~03:07 crash left no record either —
  no pstore/ramoops.)

## Assessment — power instability around drive plug-in

The owner's read, consistent with the evidence: the instability is **a power problem when the
USB drive is plugged in**. The XO-1's USB power appears too weak to run two USB-Ethernet
dongles plus a flash drive at once. Supporting it: the Apple adapter's USB interface times out
(`-110`) on two consecutive boots and the drive failed to enumerate on those boots; the ~03:07
crash also coincides with drive activity. The hangs are contained (the XO survives), but the
~03:07 event took the whole machine — a deeper dip than an adapter alone. No over-current
messages appear in `dmesg` and there is no instrumented power measurement, so this stays a
reading rather than a proven fact. **A powered USB hub is the clean test and the likely
workaround.** Currently (Boot C) the system is stable with the drive in — no `-110`, drive
enumerated — but the history says a dip can recur.

## Resolved / open

- ~~Was the ~02:42 downtime a crash?~~ **Resolved:** a manual power-cycle by the owner; no crash.
- ~~What is `/root/crash.txt`?~~ **Resolved:** the owner's manual `dmesg > crash.txt`, unsynced,
  contents lost.
- ~~Is the USB drive detectable?~~ **Resolved (Boot C):** `/dev/sda`, Kingston DataTraveler 3.0,
  31 GB, enumerated cleanly at 480 Mbps.
- **Open:** the ~03:07 crash left no kernel record; if it recurs, capturing it (e.g. a
  ramoops/pstore region, or serial console capture across the event) would tell us whether it is
  a power brownout or a kernel issue. And the standing question: powered hub vs. a different
  dongle (per the WP-11 decision rule) before the first real Sugar session.
