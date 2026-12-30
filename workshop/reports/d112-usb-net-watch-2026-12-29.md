# D112 — the bench XO-1's USB Ethernet hangs; watcher written, logic tested

**Date:** 2026-12-29 (PST) · **Task:** D112 (P1, DESK, ~1.5 h) · **Machine:** .152 (bench XO-1)
**Deliverable this run:** `tools/d112/usb-net-watch.sh` + logic test + install helper. **Not yet installed** (VM hardware test is the task's stated gate before .152).

## The question D112 asks, and the answer

D112 asks: when the bench XO-1's USB Ethernet dies, does the adapter's **register** time out first, or the **USB port**, or **power**?

**Answer: the register (MDIO/control-transfer) path times out first, while the device is still enumerated.** The asix driver's register read/write returns `-110` (ETIMEDOUT); the PHY link check then fails and the interface goes `Link Down` — but the USB device stays attached, so nothing re-probes it and the machine sits offline until a hand replugs it. It is **not** a USB-port disconnect and **not** power. Evidence (k44 capture `~/k44/152-dmesg.txt`, adapter at `1-2`):

```
[23197.801832] asix 1-2:1.0 enp0s15f5u2: Failed to read reg index 0x0001: -110
[23197.971782] asix 1-2:1.0 enp0s15f5u2: Link is Down
[80145.886750] usb 1-2: USB disconnect, device number 3      <- owner's manual replug
[80152.453422] asix 1-2:1.0 enp0s15f5u2: Link is Up - 100Mbps/Full
```

The disconnect only appears at the **replug**, ~57 000 s after the failure. Same signature on the current boot (adapter re-enumerated at `2-2`): `Failed to write reg index 0x0000: -110` → `Failed to enable software MII access` → `Link is Down` at t=37006, recovered only by a replug at t=80986.

## Is it known upstream?

Partially, and **no fix is merged as of 6.18.68/6.18.70**:
- syzbot UBSAN report in `ax88772_bind` (`drivers/net/usb/asix_devices.c:679`, `ax88772_init_mdio`) with `-71` (EPROTO) register errors.
- A separate thread proposes `__must_check` on `asix_read_cmd`/`asix_write_cmd` plus a short-read sanity check in `asix_common.c`.
- Neither confirmed merged. (Search backend was degraded this run — firecrawl refused, keyless tier served thinner results — so this is partial.)

## The cure

**unbind + bind the USB device's interface from its driver** (A-347, proven twice by the owner's replug; `nmcli` alone does **not** fix it). The watcher does this automatically.

## What was built — `tools/d112/usb-net-watch.sh`

POSIX `/bin/sh`, BusyBox-safe (no bash/timeout/stat on the card). Design:

| | |
|---|---|
| **trigger** | the wired NIC **had carrier** and has now had **none for 60 s** (`DOWN_SECS`). A `-110` in the kernel log is logged as evidence, not required. |
| **action** | `echo <usbif> > …/drivers/<drv>/unbind ; sleep 1 ; …/bind` — driver + interface **resolved at runtime** (the USB bus/port changes between boots: `1-2` in k44, `2-2` now). |
| **limit** | at most `MAX_PER_HOUR=3` attempts/hour, spaced `ATTEMPT_COOLDOWN=180 s` apart. |
| **logging** | one line per decision to `/var/log/usb-net-watch.log` + syslog (tag `usb-net-watch`). |
| **scope** | **NOT for Wi-Fi** (`wlp0s15f5u1`) — only the asix-handled wired NIC is touched. |
| **no false trigger** | if the NIC never had carrier (no cable at boot), it does nothing. |

`SYSROOT`/`LOG`/`STATE` are overridable by env so the logic can be tested against a fake tree without touching hardware.

## Verification done this run

1. **Logic test — `tools/d112/test-usb-net-watch.sh`, 18/18 PASS.** Fake sysfs tree under `/tmp`, no hardware, no root. Covers: interface discovery; healthy→no-action + `LAST_UP` recorded; had-carrier-then-down-120 s→**would act**; cable-never-up→**no false trigger**; down-30 s→**debounce**; 3 attempts in last hour→**rate-limited**; condition met under limit→**acts**, writes the right usbif (`2-2:1.0`) to unbind/bind; immediately after→**cooldown suppresses** the second attempt (one TRIGGER logged).
2. **Real-machine read-only check on .152 (BusyBox).** Piped via stdin, nothing written to the card:
   - `--show` → `iface=enp0s15f5u2 driver=asix usbif=2-2:1.0 carrier=1`
   - `--dry-run` → `healthy/no-action` (state untouched). Confirms BusyBox compatibility (`readlink -f`, `awk`, `date`, `printf`) and correct discovery on the live target.

## What is NOT done (the remaining steps)

- **VM hardware test** (the task's gate): "test on a VM with a USB NIC taken away and given back." Not done this run — QEMU has no asix device model, so this needs either USB passthrough of a real adapter on smarty or a generic-USB-device stand-in. The watcher's *logic* is tested (above) and the *mechanism* (unbind/bind recovers) is A-347's proven finding; the VM test would confirm the mechanism on a real (virtual) USB device.
- **Install on .152**: helper is staged (`tools/d112/install-d112.sh`) — owner-check gate, `.orig` backups, `/usr/local/sbin/usb-net-watch` + `/etc/init.d/S91usb-net-watch`, starts the daemon, verifies with `--show`. **Not run** (VM test first). Take the lock + run owner-check before installing.
- After install: it is **dormant** until the NIC had carrier and loses it for 60 s; then it self-heals and logs one line. "Wait for the next failure" is the real-hardware proof.

## Hardware note (corrected mid-run)

`lsusb` on .152 prints the adapter as `05ac:1402 "Apple USB Ethernet Adapter"`, which first read as a hardware swap away from the ASIX. **That was wrong**: the bound driver is `asix`, dmesg names it **AX88772A**, and the MAC (`10:9a:dd:42:c6:4d`) matches the k44 capture. The `05ac:1402` label is branding on an asix-handled adapter — **D112 applies unchanged.** The interface is `enp0s15f5u2`, on **usb 2-2** this boot (`1-2` in the k44 capture) — which is why the watcher resolves the path at runtime instead of hardcoding it.

## Evidence / paths

- Watcher: `tools/d112/usb-net-watch.sh` · Test: `tools/d112/test-usb-net-watch.sh` · Install helper: `tools/d112/install-d112.sh`
- Failure history + timeline: `workshop/reports/a376-s4-dot152-xolog-2026-12-29.md` §4 (third occurrence 12-28 21:39 PST, ~12 h offline, 8-hour log gap; "D112's cure … would have kept the bench up through the night")
- Primary dmesg/log evidence: `~/k44/152-dmesg.txt`, `~/k44/152-xo-log-messages.txt` (on .152; 13 MB total)
- .152 identity: hostname `xo`, i586, kernel `6.18.70-olpcmodern` (serial deliberately not committed — pre-push guard); NICs `enp0s15f5u2` (asix, wired) + `wlp0s15f5u1` (Marvell usb8xxx, Wi-Fi — out of scope)